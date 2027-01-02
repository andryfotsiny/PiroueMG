extends SceneTree
# Étape C4 des chutes : la caméra suit le pilote, bouton « Relever ». IMAGES=1 (avec une fenêtre) : photos.
var b; var m; var c; var P; var mur; var X={}; var photos=OS.get_environment("IMAGES")=="1"
func _initialize():
	var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1
	if OS.get_environment("DISTANCE")!="": r.distance_camera=int(OS.get_environment("DISTANCE"))      # 0 proche, 1 normale, 2 loin
	change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(i,k,cote=0.0):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.position+=Vector3(cos(m.cap),0,-sin(m.cap))*cote; m.position.y=b.rn7.hauteur(m.position); m.aide=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; b.moteur.demarrer(); c.suivre(m,1.0); await process_frame
func bloc(lieu,taille,tourne):
	var s=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=taille; f.shape=x; s.add_child(f)
	if photos: var d=MeshInstance3D.new(); var y=BoxMesh.new(); y.size=taille; d.mesh=y; s.add_child(d)
	root.add_child(s); s.global_transform=Transform3D(Basis(Vector3.UP,m.cap+deg_to_rad(tourne)),lieu); return s
# suit une chute jusqu'à ce qu'il se relève ; « appuie » : s avant de toucher RELEVER, -1 = jamais
func suivre(nom,appuie=-1.0):
	var x={"n":0,"hors":0,"cache":0,"dans":0,"bas":9.0,"saut":0.0,"t":0.0,"bouton":-1.0,"touches":[],"d_max":0.0,"scooter":0,"fin":0}; var esp=root.get_world_3d().direct_space_state; var avant=c.global_position; var k=0; var L=root.get_visible_rect().size
	while m.a_terre and x.t<15:
		await process_frame; k+=1; x.t+=1.0/60
		if not m.a_terre: break
		var q=P.lieu(); var e=c.unproject_position(q); x.n+=1; x.hors+=int(c.is_position_behind(q) or e.x<L.x*.08 or e.x>L.x*.92 or e.y<L.y*.05 or e.y>L.y*.95)
		x.cache+=int(not esp.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position,q+Vector3(0,.25,0),1)).is_empty())
		if x.t>2.5: x.fin+=1; x.scooter+=int(c._points_vus(c.global_position)==0 and mieux())
		var pt=PhysicsPointQueryParameters3D.new(); pt.position=c.global_position; pt.collision_mask=1; x.dans+=int(not esp.intersect_point(pt,1).is_empty())
		x.bas=minf(x.bas,c.global_position.y-b.rn7.hauteur(c.global_position)); x.saut=maxf(x.saut,c.global_position.distance_to(avant)-maxf(m.scooter_tombe.linear_velocity.length(),(P.corps().morceaux["pelvis"]).linear_velocity.length() if P.corps().actif() else 0.0)/60 if k>1 else 0.0); avant=c.global_position; x.d_max=maxf(x.d_max,c.global_position.distance_to(q))
		if x.bouton<0 and b.boutons._rectangles().has("relever"): x.bouton=x.t; x.touches=b.boutons._rectangles().keys()
		if photos and k in [12,40,90,150]: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%03d.png"%[OS.get_environment("ESSAIS"),nom.replace(" ","_"),k])
		if appuie>=0 and x.t>=appuie: b.boutons.appui.emit("relever")
	print("%-24s %.1f s, bouton à %.1f s, pilote hors image %d/%d, caché %d, caméra dans un mur %d, à %.1f m du sol au plus bas, à %.1f m de lui au plus loin, saut %.2f m, derrière le scooter à la fin %d/%d"%[nom,x.t,x.bouton,x.hors,x.n,x.cache,x.dans,x.bas,x.d_max,x.saut,x.scooter,x.fin]); X[nom]=x; return x
# vrai si un des angles de la caméra montrerait bien le pilote (sinon il est coincé dessous : rien à faire)
func mieux():
	var cible=c._viser_pilote(m.position)+Vector3(0,c.HAUT_CHUTE,0)
	var loin=c._loin_derriere()+c._recul_chute; var haut=c._haut_derriere()+c.MONTE_CHUTE-c.HAUT_CHUTE
	for a in c.COTES:
		var pl=cible+Vector3(sin(c._cap+a)*loin,haut,cos(c._cap+a)*loin); var l=c._part_libre(cible,pl,m)["large"]
		if l*cible.distance_to(pl)>=c.PLACE_COTE and c._points_vus(cible.lerp(pl,l))>=2: return true
	return false
func choc(k,tourne,nom):
	await poser(180,k); mur=bloc(m.position+m._devant()*4.0+Vector3(0,1.4,0),Vector3(14,3,.3),tourne)
	for t in 60:
		if m.a_terre: break
		m.vitesse=k/3.6; await physics_frame
	await suivre(nom); mur.queue_free(); await physics_frame
func suite():
	b=current_scene; m=b.moto; c=b.camera; P=b.visuel.pilote; b.set_physics_process(false); b.chutes.deja_propose=true; var toutes=b.boutons._rectangles().keys()
	for q in [[30,0],[60,0],[105,0],[60,60]]: await choc(q[0],q[1],"mur %d a %d"%[q[0],90-q[1]])
	await poser(600,60); m.inclinaison=.4; m.tomber(); await suivre("glisse 60")
	await poser(1000,105); m.inclinaison=-.5; m.tomber(); await suivre("glisse 105")
	await poser(900,60,5.5); m.inclinaison=.3; m.tomber(); await suivre("terre 60")
	# un couloir étroit : murs des deux côtés, et un derrière
	await poser(700,50); var M=[]; var cote=Vector3(cos(m.cap),0,-sin(m.cap))
	for s in [-1.6,1.6]: M.append(bloc(m.position+m._devant()*12+cote*s+Vector3(0,1.6,0),Vector3(.3,3.4,34),0))
	m.inclinaison=.3; m.tomber(); await suivre("couloir 50")
	for s in M: s.queue_free()
	await physics_frame; var V=X.values()
	ok("le pilote reste dans l'image",V.all(func(x): return x.hors*50<=x.n)); ok("aucun mur entre la caméra et lui",V.all(func(x): return x.cache*50<=x.n)); ok("la caméra n'est jamais dans un mur",V.all(func(x): return x.dans==0))
	ok("après 2,5 s, le scooter ne le cache presque plus",V.all(func(x): return x.scooter*4<=x.fin))
	ok("jamais au ras du sol",V.all(func(x): return x.bas>.5)); ok("pas de saut",V.all(func(x): return x.saut<.35)); ok("bouton une seconde après",V.all(func(x): return absf(x.bouton-1.0)<.1)); ok("par terre : seulement Pause et Relever",V.all(func(x): return x.touches.size()==2))
	ok("sans appuyer, il se relève seul en moins de 13,5 s",V.all(func(x): return x.t<13.5 and x.t>3.5)); ok("les touches reviennent",b.boutons._rectangles().keys()==toutes)
	# appuyer en pleine glissade
	await poser(1000,105); m.inclinaison=.4; m.tomber(); b.boutons.appui.emit("relever"); ok("trop tôt : rien",m.a_terre); var x=await suivre("bouton en glissade",1.2)
	ok("deux appuis en pleine glissade : sur la route, arrêté, moteur en marche",x.t<1.4 and not m.a_terre and m.vitesse==0 and b.rn7.eloignement(m.position)<3 and b.moteur.allume and not P.tombe() and not c.pilote_tombe.is_valid())
	await process_frame; ok("la caméra est revenue derrière",c.global_position.distance_to(m.position)<8)
	b.set_physics_process(true); await poser(120,0); m.tomber(); await create_timer(1.2).timeout; b.boutons.appui.emit("relever"); await create_timer(5.0).timeout
	ok("dans une descente : il reste à l'arrêt après Relever",m.vitesse==0 and absf(m.pente)>.005); print("  pente : ",snappedf(m.pente*100,.1)," %")
	Input.action_press("frein_avant"); await create_timer(.2).timeout; Input.action_release("frein_avant"); await create_timer(2.0).timeout; ok("dès qu'on touche une commande, le frein est lâché",m.vitesse>.2); b.set_physics_process(false)
	# vue guidon, vue libre refusée, menu « revenir au départ »
	c.guidon=true; await poser(600,50); m.tomber(); await process_frame; b._sur_appui("libre"); b._sur_appui("vue"); b._sur_appui("moteur"); ok("par terre : pas de vue libre, ni guidon, ni moteur",not c.libre and not c.guidon and not b.moteur.allume)
	b.placer_au_depart(); await process_frame; ok("revenir au départ pendant une chute",c.guidon and not m.a_terre and b.boutons.seulement.is_empty() and not c.pilote_tombe.is_valid()); quit()
