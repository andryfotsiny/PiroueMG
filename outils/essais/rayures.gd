extends SceneTree
# Étape C5B des chutes : les rayures. Avec dessin et IMAGES=1 : photos de chaque côté du scooter.
var b; var m; var C; var V=[]; var lent=0.0
func _initialize(): var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func neuf(): change_scene_to_file("res://modes/balade/route_rn7.tscn"); await create_timer(.8).timeout; b=current_scene; m=b.moto; C=m.get_node("Casse"); b.set_physics_process(false); b.chutes.deja_propose=true
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; b.moteur.demarrer()
func detail():
	var l={}
	for p in C.rayures._dessins: l[String(p.name)]=C.rayures._dessins[p][5].size()/3
	return l
func chute(nom,k,penche,garder=false):
	if not garder: await neuf()
	poser(600,k); m.inclinaison=penche; await physics_frame; m.tomber(); var t=0
	while t<60*6 and not m.scooter_tombe.arrete(): await physics_frame; t+=1
	var x={"nom":nom,"n":C.rayures.nombre,"cote":0.0,"ecart":0.0,"d":detail()}; var q=0
	for p in C.rayures._dessins:
		var d=C.rayures._dessins[p]; var rep=b.visuel.get_node(NodePath(b.visuel.get_child(0).name)).global_transform.affine_inverse()*p.global_transform; var arbre=p.mesh.generate_triangle_mesh()
		for i in d[1].size():
			x.cote+=(rep*d[1][i]).x; q+=1; var h=arbre.intersect_ray(d[1][i]+d[2][i]*.0002,-d[2][i]); x.ecart=maxf(x.ecart,absf(h.position.distance_to(d[1][i])) if not h.is_empty() else .0)
	x.cote/=maxi(q,1); print("%-20s %d traces, côté %.2f m, au plus %.1f mm de la pièce, %s"%[nom,x.n,x.cote,x.ecart*1000,x.d]); V.append(x); return x
func photo(nom):
	if OS.get_environment("IMAGES")=="": return
	poser(604,0); var cam=Camera3D.new(); b.add_child(cam); cam.fov=42; b.compteur.visible=false; b.boutons.visible=false
	for cote in [-1,1]:
		var c=m.global_transform*Vector3(0,.62,0); cam.global_position=m.global_transform*Vector3(cote*(1.1 if nom=="m" else 1.9),1.0,-1.9 if nom=="m" else -.9); cam.look_at(c); cam.current=true
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_environment("ESSAIS")+"/%s_%s.jpg"%[nom,"gauche" if cote<0 else "droite"])
	cam.queue_free()
func suite():
	await neuf(); ok("au départ : aucune rayure",C.rayures.nombre==0); var t0=Time.get_ticks_usec(); C.rayures.installer(b.visuel.pieces_rayables()); var deja=(Time.get_ticks_usec()-t0)/1000.0; t0=Time.get_ticks_usec()
	for p in b.visuel.pieces_rayables(): p.mesh.duplicate().generate_triangle_mesh()
	print("préparer les pièces au premier chargement : %.0f ms, ensuite %.1f ms"%[(Time.get_ticks_usec()-t0)/1000.0,deja])
	var a=await chute("lente 8 km/h",8,.3); var g=await chute("gauche 60",60,.5); await photo("g")
	poser(600,60); ok("relevé : les rayures restent",C.rayures.nombre==g.n and C.rayures._dessins.size()>0)
	var d=await chute("droite 60",60,-.5); await photo("d"); var v=await chute("droite 105",105,-.5)
	ok("plus il glisse, plus il y en a : %d, %d, %d"%[a.n,d.n,v.n],a.n<d.n and d.n<v.n and a.n<=4); ok("du bon côté",g.cote<-.05 and d.cote>.05 and v.cote>.05); ok("collées sur les pièces",V.all(func(x): return x.ecart<.004))
	await neuf(); poser(180,60); var mur=StaticBody3D.new(); var f=CollisionShape3D.new(); f.shape=BoxShape3D.new(); f.shape.size=Vector3(30,4,.2); mur.add_child(f); b.add_child(mur); mur.global_transform=Transform3D(Basis(Vector3.UP,m.cap),m.position+m._devant()*4+Vector3(0,1.8,0))
	for i in 200:
		if m.a_terre: break
		m.vitesse=60/3.6; await physics_frame
	for i in 20: await physics_frame
	await photo("m"); var av=0.0
	for p in C.rayures._dessins:
		for q in C.rayures._dessins[p][1]: av=minf(av,(b.visuel.get_child(0).global_transform.affine_inverse()*p.global_transform*q).z)
	print("mur 60 : ",C.rayures.nombre," traces, la plus en avant à %.2f m "%av,detail()); ok("un mur raye l'avant",C.rayures.nombre>0 and av<-.5); mur.queue_free(); await neuf(); await chute("gauche 105",105,.5)
	for i in 4: await chute("encore %d"%i,105,.5 if i%2 else -.5,true)
	ok("jamais plus de 48",C.rayures.nombre==48); await photo("max"); var tri=0
	for p in C.rayures._dessins: tri+=C.rayures._dessins[p][5].size()/3
	ok("léger : %d triangles, %d dessins"%[tri,C.rayures._dessins.size()],tri<=48*12 and C.rayures._dessins.size()<=9)
	C.rayures.nombre=0; poser(600,60); m.tomber(); for i in 40: await physics_frame
	var s=m.scooter_tombe; t0=Time.get_ticks_usec()
	for i in 50: C._rayer_dessous(s)
	var us=(Time.get_ticks_usec()-t0)/50.0; ok("une trace : %.2f ms en moyenne"%(us/1000),us<2000)
	await neuf(); ok("balade suivante : plus de rayures",C.rayures.nombre==0 and C.rayures._dessins.is_empty()); quit()
