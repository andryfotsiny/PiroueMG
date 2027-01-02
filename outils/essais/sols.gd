extends SceneTree
# Étape 5C de la conduite : six sols. PARTIE=1 : conduite sur une place plate. PARTIE=2 : où sont les sols, RN7 et piste. PARTIE=3 : bruits et poussière. IMAGES=1 : photos.
var b; var m; var partie=OS.get_environment("PARTIE"); var photos=OS.get_environment("IMAGES")=="1"
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; r.ralenti=false; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(nom,kmh,aide=false):
	m.hauteur_du_sol=func(_l): return 900.0
	m.sol_du_lieu=func(_l): return Sol.de(nom)
	m.placer(Vector3(0,900,0),0.0); m.aide=aide; m.avec_abs=false; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=0.0; m.vitesse=kmh/3.6
func part(g): return g*9.81/(maxf(m.vitesse,1)*maxf(absf(m.lacet_a_fond()),.01))
func conduite():
	var X={}
	for n in Sol.TOUS:
		var x={}; poser(n,50); m.avec_abs=true; while m.vitesse>0 and not m.a_terre: m.frein=true; await physics_frame
		x.arret=m.distance; x.debout=not m.a_terre
		poser(n,50); while m.vitesse>0 and m.distance<2000: await physics_frame
		x.roue_libre=m.distance; poser(n,0); b.moteur.demarrer(); for i in 90: await physics_frame
		m.gaz=1.0; var t=0; var t30=-1.0
		while t<2400:
			await physics_frame; t+=1
			if t30<0 and m.vitesse*3.6>=30: t30=t/60.0
			if m.a_terre: break
		x.vmax=m.vitesse*3.6; x.t30=t30; x.tombe=m.a_terre; x.cap=0.0; if m.a_terre: m.placer(Vector3(0,900,0),0.0)
		# tout droit sans toucher au guidon, 40 km/h : combien il se balade
		poser(n,40); var bas=0.0; for i in 300: m.vitesse=40/3.6; await physics_frame; x.cap=maxf(x.cap,absf(rad_to_deg(m.cap))); bas=maxf(bas,1-m.suspension.appui)
		x.secoue=bas; x.droit=not m.a_terre
		# virage de plus en plus serré à 40 : ce qu'il tient 3 s
		var g=.9
		while g>.05:
			poser(n,40); var d=part(g)
			for i in 180:
				m.direction=minf(d,1.0); m.vitesse=40/3.6; await physics_frame
				if m.a_terre: break
			if not m.a_terre: break
			g-=.04
		x.g=g; poser(n,40,true); for i in 240: m.direction=1.0; m.vitesse=40/3.6; await physics_frame
		x.debutant=not m.a_terre; X[n]=x
		print("%-8s : freine 50-0 en %.1f m, sans gaz %.0f m, 30 km/h en %.1f s, pointe %.0f km/h, virage %.2f g, se balade de %.1f°, secoue %.0f %%"%[n,x.arret,x.roue_libre,x.t30,x.vmax,x.g,x.cap,x.secoue*100])
	var V=X.values(); var N=X.keys()
	ok("chaque sol tient moins que le précédent",range(1,6).all(func(i): return V[i].g<=V[i-1].g+.001)); ok("et ralentit plus",range(1,6).all(func(i): return V[i].roue_libre<V[i-1].roue_libre and V[i].vmax<=V[i-1].vmax+.5))
	ok("goudron : tout droit, le guidon ne bouge pas",X.goudron.cap==0.0 and X.terre.cap==0.0); ok("sable et gravier : il flotte, sans tomber",X.sable.cap>X.gravier.cap and X.gravier.cap>.2 and V.all(func(x): return x.droit))
	ok("plein gaz tout droit : ne tombe pas",V.all(func(x): return not x.tombe)); ok("avec l'ABS : debout partout",V.all(func(x): return x.debout)); ok("débutant : ne tombe sur aucun sol",V.all(func(x): return x.debutant))
	ok("on peut repartir même dans la boue",X.boue.vmax>4 and X.boue.vmax<40); ok("l'herbe ralentit",X.herbe.vmax<X.goudron.vmax-10 and X.sable.vmax<60)
	poser("boue",0); m.recul=true; for i in 120: await physics_frame
	ok("on peut reculer dans la boue",m.vitesse<-.2); m.recul=false
	# passer du goudron à l'herbe en roulant
	poser("goudron",70); m.sol_du_lieu=func(l): return Sol.entre("goudron","herbe",(-l.z-30)/1.0)
	var saut=0.0; var v=m.vitesse
	for i in 240: await physics_frame; saut=maxf(saut,absf(m.vitesse-v)); v=m.vitesse
	ok("du goudron à l'herbe à 70 : pas d'à-coup, debout (%.0f km/h)"%(m.vitesse*3.6),not m.a_terre and saut<.1 and m.vitesse<50/3.6)
func lieux():
	var R=b.rn7; var n={}; var faux=0
	for i in range(R.depart,R.arrivee,7):
		for c in [0.0,2.0,-2.0]: faux+=int(R.sol(R.points[i]+R.droites[i]*c).nom!="goudron")
		for c in [4.8,-4.8]: faux+=int(R.sol(R.points[i]+R.droites[i]*c).nom!="terre")
		for c in [8.0,15.0,30.0,60.0,-8.0,-15.0,-30.0,-60.0]: var s=R.sol(R.points[i]+R.droites[i]*c).nom; n[s]=n.get(s,0)+1
	print("à côté de la RN7 : ",n); ok("goudron sur la route, terre au bord",faux==0); ok("herbe, rizières et terre dehors",n.get("herbe",0)>500 and n.get("boue",0)>0 and n.get("terre",0)>50)
	var u=1<<30          # le meilleur de 5 : un PC occupé ne fausse plus le chrono
	for essai in 5:
		var t0=Time.get_ticks_usec()
		for i in 1000: R.sol(R.points[900]+R.droites[900]*(i*.02))
		u=mini(u,Time.get_ticks_usec()-t0)
	print("1000 recherches : %.1f ms"%(u/1000.0)); ok("rapide",u<40000)
	# sortir de la route pour de vrai
	m.sol_du_lieu=R.sol; m.hauteur_du_sol=R.hauteur; var i=300; var v=R.points[i+4]-R.points[i]; m.placer(R.points[i],atan2(-v.x,-v.z)+.35); m.aide=true; m.vitesse=20.0; var vus=[]
	for t in 240: await physics_frame; if vus.is_empty() or vus[-1]!=m.sol.nom: vus.append(m.sol.nom)
	print("sortie de route : ",vus," à %.0f km/h"%(m.vitesse*3.6)); ok("goudron, terre, puis herbe",vus.slice(0,3)==["goudron","terre","herbe"]); change_scene_to_file("res://modes/course/course.tscn"); await create_timer(1.0).timeout
	b=current_scene; m=b.moto; b.chutes.deja_propose=true; var P=b._mesures; ok("piste : gravier et sable à gauche",P.sol(Vector3(-5,0,-90)).nom=="gravier" and P.sol(Vector3(-5,0,-230)).nom=="sable" and P.sol(Vector3(5,0,-90)).nom=="terre" and P.sol(Vector3(1.7,0,-90)).nom=="goudron" and P.sol(Vector3(-12,0,-90)).nom=="herbe")
	for q in [["gravier",-30.0],["sable",-172.0]]:
		m.placer(Vector3(-4.9,0,q[1]),0.0); b.camera.suivre(m,1.0); m.aide=true; b.moteur.demarrer(); m.vitesse=12.0; var vu=false
		for t in 90:
			await physics_frame; vu=vu or m.sol.nom==q[0]
			if photos and t==40: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg"%[OS.get_environment("ESSAIS"),q[0]],.9); print(q[0]," ",m.sol.nom," ",m.get_node("Effets").force_poussiere," ",m.get_node("Effets")._avec_poussiere," ",m.get_node("Effets")._poussiere.color)
		ok("on roule sur le "+q[0],vu)
	if photos:
		for q in [["p_terre",Vector3(5.0,0,-60)],["p_gravier",Vector3(-4.9,0,-60)],["p_herbe",Vector3(-9.5,0,-60)],["p_sable",Vector3(-4.9,0,-200)]]:
			m.placer(q[1],0.0); b.camera.suivre(m,1.0); b.moteur.demarrer(); m.aide=true
			for t in 75: m.vitesse=14.0; await physics_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg"%[OS.get_environment("ESSAIS"),q[0]],.9); print(q[0]," ",m.sol.nom," ",m.get_node("Effets").force_poussiere," ",m.get_node("Effets")._avec_poussiere," ",m.get_node("Effets")._poussiere.color)
func sens():
	var son=m.get_node("SonRoues"); var eff=m.get_node("Effets"); var X={}
	for n in Sol.TOUS:
		poser(n,50,true); for i in 60: m.vitesse=50/3.6; await process_frame
		var x={"parts":son.parts_sols.duplicate(),"voix":son._numeros_sols.size(),"bruit":son.force_pneus,"nuage":eff.force_poussiere,"sort":eff._poussiere.emitting,"teinte":eff._teinte}
		poser(n,15,true); for i in 20: m.vitesse=15/3.6; await process_frame
		x.lent=eff.force_poussiere; X[n]=x; print("%-8s : on entend %s, poussière %.2f à 50 km/h, %.2f à 15, couleur %s"%[n,x.parts,x.nuage,x.lent,x.teinte.to_html(false)])
	ok("chaque sol a son bruit, un seul à la fois",X.keys().all(func(n): return X[n].parts[n]==1.0 and X[n].voix==int(n!="goudron") and X[n].bruit>.9))
	ok("goudron et boue : pas de poussière",X.goudron.nuage==0.0 and X.boue.nuage==0.0 and not X.goudron.sort and not X.boue.sort)
	ok("sable > terre > gravier > herbe",X.sable.nuage>X.terre.nuage and X.terre.nuage>X.gravier.nuage and X.gravier.nuage>X.herbe.nuage and X.herbe.nuage>0)
	ok("plus vite : plus de poussière",["terre","gravier","herbe","sable"].all(func(n): return X[n].nuage>X[n].lent*1.15))
	poser("goudron",50); for i in 60: m.vitesse=14; await process_frame
	m.sol_du_lieu=func(_l): return Sol.de("gravier")
	var saut=0.0; var avant=1.0; var deux=false; for i in 30: m.vitesse=14; await process_frame; saut=maxf(saut,absf(son.parts_sols["goudron"]-avant)); avant=son.parts_sols["goudron"]; deux=deux or (avant>.2 and son.parts_sols.get("gravier",0.0)>.2)
	ok("le bruit passe en douceur d'un sol à l'autre",deux and saut<.2 and avant==0.0)
	poser("gravier",50); m.pneus.glisse=1.0; await process_frame; ok("sur le gravier, ça ne crisse pas",son.force_crisse<.01 and son.force_pneus>1.2)
	# par terre : la poussière du sol où il glisse
	for n in ["sable","boue","goudron"]:
		poser(n,50); m.sol_du_lieu=func(_l): return Sol.de(n)
		for i in 4: await physics_frame; await process_frame
		m.tomber(); var g=0.0; var c=Color(); for i in 50: await process_frame; g=maxf(g,eff.force_poussiere); c=eff._teinte
		ok("couché, %s : poussière %.2f"%[n,g],(g>.3 and absf(c.b-.6)<.03) if n=="sable" else g==0.0)
		m.placer(Vector3(0,900,0),0.0)
func suite():
	b=current_scene; m=b.moto; b.chutes.deja_propose=true; b.set_physics_process(false)
	if partie in ["","1"]: await conduite()
	if partie in ["","3"]: await sens()
	if partie in ["","2"]: await lieux()
	quit()
