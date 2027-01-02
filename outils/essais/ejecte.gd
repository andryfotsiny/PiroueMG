extends SceneTree
# Étape C2 des chutes : le corps du pilote. IMAGES=1 (avec une fenêtre) : photos. Sinon : contrôles, sans dessin.
var b; var m; var P; var mur; var photos=OS.get_environment("IMAGES")=="1"
func _initialize(): var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.5).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=false; m.moteur_tourne=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; b.camera.suivre(m,1.0)
func poser_mur(devant,tourne):
	mur=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=Vector3(12,3,.3); f.shape=x; mur.add_child(f)
	if photos: var d=MeshInstance3D.new(); var y=BoxMesh.new(); y.size=x.size; d.mesh=y; mur.add_child(d)
	root.add_child(mur); mur.global_transform=Transform3D(Basis(Vector3.UP,m.cap+deg_to_rad(tourne)),m.position+m._devant()*devant+Vector3(0,1.4,0))
# suit une chute : rend les pires valeurs
var vu:=0.0
# à l'image : écart entre la longueur d'un os et sa vraie longueur
func regarder_os(sk):
	if not P.corps().actif(): return
	for n in P.corps().morceaux:
		if n=="pelvis": continue
		var i=sk.find_bone(n); vu=maxf(vu,absf(sk.get_bone_global_pose(i).origin.distance_to(sk.get_bone_global_pose(sk.get_bone_parent(i)).origin)-sk.get_bone_rest(i).origin.length()))
func suivre(nom):
	var c=P.corps(); var x={"nom":nom,"bas":9.0,"etire":0.0,"tordu":0,"n":0,"pire":0.0,"ou":"","t":0.0,"loin":0.0,"vite":0.0,"calme":false,"dans":false}; var p0=m.position; var k=0
	while m.a_terre and x.t<12:
		await physics_frame; x.t+=1.0/60; k+=1
		if not c.actif(): break
		x.n+=1; var mal=false
		for n in c.morceaux:
			var q=c.morceaux[n].global_position; x.bas=minf(x.bas,q.y-b.rn7.hauteur(q)); x.vite=maxf(x.vite,c.morceaux[n].linear_velocity.length())
			if n=="pelvis": x.loin=maxf(x.loin,q.distance_to(p0)); continue
			x.etire=maxf(x.etire,c.etire(n)); var a=c.angles(n); var l=c.limites(n)
			for j in 3:
				var d=maxf(l[j].x-a[j],a[j]-l[j].y)
				if d>x.pire: x.pire=d; x.ou=n+" "+"xyz"[j]
				mal=mal or d>22
		x.tordu+=int(mal); x.calme=c.calme()
		if photos and k in [4,14,30,60,110]: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_environment("ESSAIS")+"/%s_%03d.png"%[nom,k])
	print("%s : %.1f s, pilote à %.0f m, étiré %.0f mm, tordu %d/%d images (pire %.0f° %s), plus bas %.2f m, vite %.0f m/s, calme %s"%[nom,x.t,x.loin,x.etire*1000,x.tordu,x.n,x.pire,x.ou,x.bas,x.vite,x.calme]); return x
func choc(nom,k,tourne,i=180):
	poser(i,k); poser_mur(4.0,tourne)
	for t in 60:
		if m.a_terre: break
		m.vitesse=k/3.6; await physics_frame
	var part=m.a_terre and P.tombe(); var x=await suivre(nom); x.parti=part; mur.queue_free(); await physics_frame; return x
func suite():
	b=current_scene; m=b.moto; P=b.visuel.pilote; P._sk.skeleton_updated.connect(regarder_os.bind(P._sk)); b.set_physics_process(false); b.chutes.deja_propose=true; var X=[]; var assis=P.get_parent()
	if photos:
		X.append(await choc("face60",60,0)); poser(400,70); m.tomber(); X.append(await suivre("glisse70")); quit(); return
	for k in [30,60,105]: X.append(await choc("mur de face %d"%k,k,0))
	X.append(await choc("mur de biais 60",60,60)); X.append(await choc("mur de face 80, plus loin",80,0,1500))
	for q in [[600,60,.5],[1000,85,-.6],[1700,105,.4],[1400,45,-.5],[500,15,.3],[700,15,-.2]]:
		poser(q[0],q[1]); m.inclinaison=q[2]; await physics_frame; m.tomber(); X.append(await suivre("glisse %d km/h"%q[1]))
	poser(900,60); m.position+=Vector3(cos(m.cap),0,-sin(m.cap))*5.5; m.position.y=b.rn7.hauteur(m.position); m.tomber(); X.append(await suivre("sur la terre 60"))
	ok("il quitte le scooter à chaque choc",X.slice(0,5).all(func(x): return x.parti))
	ok("rien ne passe sous la route",X.all(func(x): return x.bas>-.08)); print("os étirés à l'image : %.1f mm au plus"%(vu*1000)); ok("à l'image, aucun os ne s'étire",vu<.002); ok("dans le calcul, moins de 12 cm",X.all(func(x): return x.etire<.12))
	ok("tordu moins d'une image sur dix",X.all(func(x): return x.tordu*10<x.n)); ok("rien n'explose",X.all(func(x): return x.vite<40))
	ok("relevé à chaque fois, en moins de 10 s",X.all(func(x): return x.t<10)); for i in 300:
		if not m.a_terre: break
		await physics_frame
	ok("rassis à sa place",P.get_parent()==assis and P.transform.is_equal_approx(Transform3D.IDENTITY) and not P.tombe())
	await process_frame; await process_frame; ok("mains sur le guidon",P.ecart("bras_l")<.02 and P.ecart("bras_r")<.02)
	# vue guidon
	b.camera.guidon=true; poser(600,50); m.tomber(); await process_frame; var dehors=not b.camera.guidon; m.placer(b.route.points[600],0.0); ok("vue guidon : dehors pendant la chute, puis retour",dehors and b.camera.guidon and not P.tombe()); quit()
