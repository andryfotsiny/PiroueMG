extends SceneTree
# Caméra vivante : ressorts de la vue arrière (A), vue guidon, corps du pilote et distance (B), sur la RN7.
var b; var m; var c; var V
func _initialize():
	var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; ok("Fort par défaut",r.mouvement_camera==2); change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func pas(n): for i in n: await physics_frame
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=true; m.gaz=0.0; m.direction=0.0; m.frein=false; m.vitesse=k/3.6; c.suivre(m,1.0); await process_frame
# un même freinage, une même accélération et un même virage, à tant d'images par seconde
func rejouer(images):
	var r=[]; m.freine=0.0; m.accelere=0.0; m.inclinaison=0.0; c._suivre_les_forces(m,true,0.0); var dt=1.0/images
	for i in int(3.0*images):
		var t=(i+.5)*dt; m.freine=6.0 if t<1.0 else 0.0; m.accelere=2.5 if t>2.0 else 0.0; m.inclinaison=.5 if t>1.5 else 0.0; c._suivre_les_forces(m,false,dt)
		if (i+1)%int(images/10.0)==0: r.append([c.avance,c.recule,c._penche])
	return r
func suite():
	b=current_scene; m=b.moto; c=b.camera; V=c.REGLAGES; b.set_physics_process(false); b._deja_propose=true
	# mêmes ressorts à 30, 60 et 120 images/s, sans la physique
	m.set_physics_process(false); m.vitesse=15.0; var a=rejouer(30); var d=rejouer(60); var e=rejouer(120); var pire=0.0
	for i in a.size(): for j in 3: pire=maxf(pire,maxf(absf(a[i][j]-d[i][j]),absf(e[i][j]-d[i][j])))
	ok("même mouvement à 30, 60 et 120 images/s (écart %.4f)"%pire,pire<.002)
	var haut=0.0; var bas=0.0; for x in d: haut=maxf(haut,x[0]); bas=minf(bas,x[0])
	print("freinage à 6 m/s² : effet %.2f au plus, retour jusqu'à %.2f, à la fin %.3f"%[haut,bas,d[-1][0]]); ok("dépasse un peu, revient et se calme",haut>.88 and haut<1.1 and bas<-.05 and bas>-.25 and absf(d[-1][0])<.02)
	m.freine=0.0; m.accelere=0.0; m.inclinaison=0.0; m.freine=1.5; c._suivre_les_forces(m,true,0.0); ok("un freinage léger se voit déjà : %.2f m"%(V.avance*c.avance),V.avance*c.avance>.06); m.freine=.4; c._suivre_les_forces(m,true,0.0); ok("rien sous 0,5 m/s²",c.avance==0.0)
	m.freine=7.0; var f=[]; for o in 3: c.mouvement=o; c._suivre_les_forces(m,true,0.0); f.append(c.avance)
	ok("Non : rien. Doux : la moitié",f[0]==0.0 and is_equal_approx(f[1]*2,f[2])); m.freine=0.0; m.inclinaison=.5; c.mouvement=2; c.suivre(m,1.0)
	var roulis=rad_to_deg(c.global_basis.get_euler().z); var devant=-c.global_basis.z; var vers=(m.position-c.position); var cote=vers.cross(devant).y
	print("virage à gauche, scooter penché de 29° : caméra penchée de %.1f°"%roulis); ok("elle penche comme lui, à 30 %",absf(roulis-28.6*.3)<1.0); ok("elle regarde vers l'intérieur",cote>0); m.inclinaison=-.5; c.suivre(m,1.0); ok("pareil à droite",absf(rad_to_deg(c.global_basis.get_euler().z)+28.6*.3)<1.0 and (m.position-c.position).cross(-c.global_basis.z).y<0)
	c.mouvement=0; c.suivre(m,1.0); ok("Non : elle reste droite",absf(c.global_basis.get_euler().z)<.01); c.mouvement=2; m.inclinaison=0.0; m.set_physics_process(true)
	# en vrai : départ plein gaz, freinage fort, léger, bosses
	b.moteur.demarrer(); await poser(700,0); await pas(70); m.gaz=1.0; var g=0.0; for i in 150: await physics_frame; g=maxf(g,c.recule)
	m.gaz=0.0; print("départ plein gaz : recul %.2f m"%(g*V.recul)); ok("elle recule au départ",g*V.recul>.25 and g<1.3)
	await poser(700,70); await pas(60); m.frein=true; g=0.0; for i in 60: await physics_frame; g=maxf(g,c.avance)
	m.frein=false; print("freinage fort : avance de %.2f m, pique de %.1f°"%[g*V.avance,g*V.pique_deg]); ok("elle avance et pique",g*V.avance>.4 and g*V.avance<.75)
	await poser(700,50); await pas(30); m.freins.bloque=m.freins.bloque; m.frein_arriere=true; g=0.0; for i in 40: await physics_frame; g=maxf(g,c.avance)
	m.frein_arriere=false; print("frein arrière seul : avance de %.2f m"%(g*V.avance)); ok("un freinage plus doux se voit aussi",g*V.avance>.1)
	for sol in ["goudron","terre"]:
		await poser(700,60); m.adherence_du_sol=(func(_p): return Pneus.SOLS["terre"]) if sol=="terre" else Callable(); var h=0.0; for i in 240: m.vitesse=60/3.6; await physics_frame; h=maxf(h,absf(c._haut))
		print("bosses, %s à 60 km/h : %.1f cm"%[sol,h*100]); ok("bosses vues, sans secouer trop",h>.004 and h<.1)
	m.adherence_du_sol=b.rn7.adherence; await poser(700,40); await pas(30); var av=c.avance; m.cogne.emit(3.0); g=0.0; var hh=0.0; for i in 30: await physics_frame; g=maxf(g,c.avance-av); hh=minf(hh,c._haut)
	print("choc de 3 m/s : %.2f m vers l'avant, %.1f cm vers le bas"%[g*V.avance,-hh*100]); ok("un choc la pousse",g*V.avance>.05 and hh<-.01); await pas(150); ok("puis elle se calme",absf(c.avance)<.03)
	# partie B : la distance
	var D=[]; m.placer(b.route.points[1000],m.cap); m.set_physics_process(false); for o in 3: c.distance_choisie=o; c.suivre(m,1.0); await process_frame; c.suivre(m,1.0); D.append(c.position.distance_to(m.position+Vector3(0,1.1,0)))
	print("distance : proche %.1f m, normale %.1f, loin %.1f"%D); ok("proche, normale, loin",D[0]<D[1]*.85 and D[2]>D[1]*1.2 and D[0]>2.0); c.distance_choisie=1
	# la vue guidon
	c.guidon=true; m.vitesse=15.0; c.suivre(m,1.0); var q0=m.to_local(c.global_position); var x0=c.global_basis.get_euler().x; m.freine=7.0; c.suivre(m,1.0); var q=m.to_local(c.global_position); print("tête au freinage : %.1f cm devant, %.1f° vers le bas"%[(q0.z-q.z)*100,rad_to_deg(x0-c.global_basis.get_euler().x)]); ok("la tête avance et pique",q0.z-q.z>.03 and q0.z-q.z<.08 and c.global_basis.get_euler().x<x0-.02)
	m.freine=0.0; m.accelere=3.0; c.suivre(m,1.0); ok("elle recule en accélérant",m.to_local(c.global_position).z>q0.z+.02); m.accelere=0.0; m.inclinaison=.5; c.suivre(m,1.0); var g0=rad_to_deg(c.global_basis.get_euler().z); print("scooter penché de 29° : tête penchée de %.0f°"%g0); ok("horizon plus droit : 45 %",absf(g0-28.6*.45)<2.5)
	m.inclinaison=0.0; m.freine=7.0; c.mouvement=0; c.suivre(m,1.0); ok("Non : la tête ne bouge pas",m.to_local(c.global_position).distance_to(q0)<.002); c.mouvement=2; c.guidon=false; m.freine=0.0
	# le corps du pilote : on lui donne les efforts, on regarde sa tête et ses mains
	var P=b.visuel.pilote; var sk=P._sk; var tete=func(): return P.to_local(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head")).origin)
	var mains=0.0; P.vitesse=15.0
	for i in 90: await process_frame
	var t0=tete.call(); var devant_=0.0; P.freine=7.0; for i in 90: await process_frame; devant_=maxf(devant_,t0.z-tete.call().z); mains=maxf(mains,maxf(P.ecart("bras_l"),P.ecart("bras_r")))
	var tenu=t0.z-tete.call().z; P.freine=0.0; var retour_=0.0; for i in 120: await process_frame; retour_=maxf(retour_,tete.call().z-t0.z); mains=maxf(mains,maxf(P.ecart("bras_l"),P.ecart("bras_r")))
	print("pilote, freinage fort : tête %.1f cm devant (%.1f au plus), au retour %.1f cm derrière"%[tenu*100,devant_*100,retour_*100]); ok("il part devant, dépasse un peu et revient",tenu>.05 and devant_>tenu+.004 and retour_>.004 and absf(tete.call().z-t0.z)<.004)
	P.accelere=3.0; var derriere_=0.0; for i in 90: await process_frame; derriere_=maxf(derriere_,tete.call().z-t0.z); mains=maxf(mains,maxf(P.ecart("bras_l"),P.ecart("bras_r")))
	P.accelere=0.0; print("accélération : tête %.1f cm derrière ; mains à %.1f mm de leur place au plus"%[derriere_*100,mains*1000]); ok("il se tasse en arrière",derriere_>.03); ok("les mains restent sur le guidon",mains<.005); m.set_physics_process(true)
	# stable : 1 minute à 80 km/h en ligne droite, elle ne se balance pas toute seule
	await poser(1000,0); var o=0.0; for i in 300: await physics_frame; o=maxf(o,absf(c.avance)+absf(c._penche)+absf(c._haut)) 
	ok("à l'arrêt : rien ne bouge",o<.001); quit()
