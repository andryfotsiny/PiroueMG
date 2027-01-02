extends SceneTree
# La vraie route : 5 km au pilote automatique, hauteur, pentes, freins en côte, parapets, morceaux, retour sur la route
func _initialize():
	ReglagesJoueur.actuels().volume=0.0; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func images(n): for i in n: await physics_frame
func poser(b,i,sens=1): 
	var v=(b.route.points[i+4]-b.route.points[i])*sens; b.moto.placer(b.route.points[i],atan2(-v.x,-v.z)); b._indice_route=i
func suite():
	var b=current_scene; var m=b.moto; var R=b.rn7; var pire=INF
	ok("départ au km 0, à droite, posé",b._indice_route==R.depart and absf(m.position.y-R.points[R.depart].y)<.05 and m.vitesse==0)
	for i in R.points.size():
		for c in [-3.0,-1.5,0.0,1.5,3.0]: pire=minf(pire,R.points[i].y-R.relief.hauteur(R.points[i]+R.droites[i]*c))
	print("sol sous le goudron : %.3f m au moins"%pire); ok("le sol ne perce jamais la route",pire>.02)
	# décor : rien sur la route, les maisons arrêtent la moto
	var D=b.route_3d.decor._morceaux; var mal=0; var maisons=0; var arbres=0; var pres=null
	for k in D:
		var a=D[k]["arbres"]; var h=D[k]["maisons"]
		for i in range(0,a.size(),4): arbres+=1; mal+=int(R.eloignement(Vector3(a[i+1],0,-float(a[i+2])))<7.0)
		for i in range(0,h.size(),9):
			maisons+=1; var p=Vector3(h[i+1],0,-float(h[i+2])); mal+=int(R.eloignement(p)<4.2+minf(h[i+3],h[i+4])/2.0-.5)
			if pres==null and p.distance_to(m.position)<200 and R.eloignement(p)<25: pres=p
	print("%d maisons, %d arbres"%[maisons,arbres]); ok("rien sur la route",mal==0 and maisons>800 and arbres>1500)
	pres.y=R.relief.hauteur(pres)+1.0; var i0=R._chercher(pres,0,R.points.size()); var tir=PhysicsRayQueryParameters3D.create(R.points[i0]+Vector3(0,1,0),pres); ok("les maisons arrêtent la moto",not b.get_world_3d().direct_space_state.intersect_ray(tir).is_empty())
	# pentes : la plus raide montée et la même en descente
	var raide=0; var pmax=0.0
	for i in range(R.depart,R.arrivee-60):
		var p=(R.points[i+20].y-R.points[i].y)/60.0
		if absf(p)>absf(pmax): pmax=p; raide=i
	var monte=1 if pmax>0 else -1; var bas=raide if pmax>0 else raide+20
	poser(b,bas,monte); await images(60); ok("à l'arrêt en montée : ne recule pas",absf(m.vitesse)<.01)
	print("pente %.1f %%"%(pmax*100)); ok("le scooter penche avec la route",m.rotation.x>.03)
	b.moteur.demarrer(); await images(90); var v=[]
	for sens in [monte,-monte]:
		poser(b,bas if sens==monte else bas+20*monte,sens); m.moteur_tourne=true; Input.action_press("gaz",1.0); await images(240); v.append(m.vitesse); Input.action_release("gaz")
	print("après 4 s : %.1f km/h en montée, %.1f en descente"%[v[0]*3.6,v[1]*3.6]); ok("plus lent en montée",v[0]<v[1]-.8 and v[0]>3)
	poser(b,bas+20*monte,-monte); Input.action_press("frein_avant"); await images(60); var tenu=m.vitesse==0; Input.action_release("frein_avant"); await images(120); ok("le frein tient en descente, puis il roule tout seul",tenu and m.vitesse>.2)
	# parapet : on vise le bord du grand pont
	var pont=R.ponts[-1]; poser(b,pont.x+30); m.cap-=.5; m.vitesse=12.0; await images(180); var ecart=R.eloignement(m.position); ok("le parapet garde la moto sur le pont (%.1f m)"%ecart,ecart<4.0 and m.position.y>R.relief.hauteur(m.position)+3)
	m.placer(R.points[900]+R.droites[900]*160,0.0); await images(5); ok("trop loin : retour sur la route",R.eloignement(m.position)<4)
	# les 5 km
	poser(b,R.depart); b.pilote=PiloteAuto.new(); var large=0.0; var haut=0.0; var n_max=0; var trou=0; var t=0
	while b._indice_route<R.arrivee and t<36000:
		await physics_frame; t+=1; large=maxf(large,absf(R.eloignement(m.position)-R.largeur(m.position)*RouteReelle.VOIE)); haut=maxf(haut,absf(m.position.y-b.route.points[b._indice_route].y)); n_max=maxi(n_max,b.route_3d.nombre_de_morceaux())
		if t%60==0: trou+=int(not b.route_3d._morceaux.has(Vector3i(0,(b._indice_route+20)/RouteReelle3D.TRONCON,0)))
	print("5 km en %.0f s, écart %.2f m, hauteur %.2f m, %d morceaux au plus sur %d"%[t/60.0,large,haut,n_max,b.route_3d._centres.size()])
	ok("5 km faits sans sortir de la voie",b._indice_route>=R.arrivee and large<1.4); ok("toujours posé sur la route",haut<.3); ok("jamais de trou devant",trou==0); ok("les morceaux loin sont enlevés",n_max<b.route_3d._centres.size()*.75)
	b.pilote=null; poser(b,R.arrivee); m.vitesse=15; b.chutes.deja_propose=true; b.moteur.demarrer(); Input.action_press("gaz",1.0); var bout=0; var tombe=false
	for i in 1800: await physics_frame; bout=maxi(bout,b._indice_route); tombe=tombe or m.a_terre          # il tape le mur, se relève et repart, gaz toujours tenu
	Input.action_release("gaz"); ok("le mur arrête la moto au bout, même après une chute",tombe and bout<R.points.size()-5)
	quit()
