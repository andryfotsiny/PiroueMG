extends SceneTree
# Étape C3A des chutes : le scooter tombe, glisse, tourne et tape les murs. Sans dessin.
var b; var m; var mur; var e; var X={}
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; b.moteur.demarrer()
func poser_mur(devant,tourne):
	mur=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=Vector3(60,4,.2); f.shape=x; mur.add_child(f); root.add_child(mur)
	mur.global_transform=Transform3D(Basis(Vector3.UP,m.cap+deg_to_rad(tourne)),m.position+m._devant()*devant+Vector3(0,1.8,0))
func hauteur(p): return p.y-b.rn7.hauteur(p)
func suivre(nom):
	e=m.scooter_tombe; var p0=m.position; var x={"t":0.0,"haut":0.0,"bas":9.0,"loin":0.0,"tour":0.0,"debout":1.0,"passe":false,"dessin":0.0,"moteur":b.moteur.allume}; var cote=0.0
	if mur!=null: cote=signf((mur.global_transform.affine_inverse()*p0).z)
	while m.a_terre and x.t<14:
		await physics_frame; x.t+=1.0/60
		if not m.a_terre: break
		var h=hauteur(e.milieu()); x.haut=maxf(x.haut,h); x.bas=minf(x.bas,h); x.tour+=rad_to_deg(e.angular_velocity.y)/60; x.loin=maxf(x.loin,p0.distance_to(m.position)); x.debout=absf(e.global_basis.y.y)
		if mur!=null: x.passe=x.passe or (mur.global_transform.affine_inverse()*e.milieu()).z*cote<0
		x.dessin=maxf(x.dessin,b.visuel.global_position.distance_to(e.global_position)-e.linear_velocity.length()/30)
	print("%s : arrêté à %.0f m, relevé après %.1f s, milieu entre %.2f et %.2f m du sol, a tourné de %.0f°"%[nom,x.loin,x.t,x.bas,x.haut,x.tour]); x.droit=not m.a_terre and m.vitesse==0.0 and b.visuel.transform.origin.length()<.01 and b.rn7.eloignement(m.position)<3 and not is_instance_valid(e) or m.scooter_tombe==null and not m.a_terre and b.rn7.eloignement(m.position)<3
	X[nom]=x; return x
func choc(k,tourne):
	poser(180,k); poser_mur(4.0,tourne)
	for t in 60:
		if m.a_terre: break
		m.vitesse=k/3.6; await physics_frame
	var tombe=m.a_terre
	if tombe: await suivre("mur %d km/h, %d°"%[k,90-tourne])
	mur.queue_free(); mur=null; await physics_frame; return tombe
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false); b._deja_propose=true; var couche=m.collision_layer
	var dix=await choc(10,0)
	for q in [[30,0],[60,0],[105,0],[60,60],[105,75]]: await choc(q[0],q[1])
	for q in [[600,60,.5],[1000,105,-.6]]: poser(q[0],q[1]); m.inclinaison=q[2]; await physics_frame; m.tomber(); await suivre("glisse %d km/h"%q[1])
	poser(900,60); m.inclinaison=.3; m.tomber(); var g=await suivre("goudron 60 km/h")
	poser(900,60); m.inclinaison=.3; m.position+=Vector3(cos(m.cap),0,-sin(m.cap))*5.5; m.position.y=b.rn7.hauteur(m.position); m.tomber(); var t=await suivre("terre 60 km/h")
	var V=X.values(); ok("10 km/h de face : il ne tombe pas",not dix)
	ok("aucun mur traversé",V.all(func(x): return not x.passe)); ok("jamais sous la route, jamais à plus de 2,5 m",V.all(func(x): return x.bas>.15 and x.haut<2.5))
	ok("toujours couché à la fin",V.all(func(x): return x.debout<.65)); ok("toujours arrêté et relevé en moins de 9 s",V.all(func(x): return x.t<9))
	ok("glisse plus loin sur le goudron que sur la terre",g.loin>t.loin*1.1); ok("il tourne sur lui-même",absf(X["glisse 105 km/h"].tour)>15); ok("le dessin suit le corps",V.all(func(x): return x.dessin<.1))
	ok("moteur coupé par la chute",V.all(func(x): return not x.moteur)); ok("relevé debout, sur la route",V.all(func(x): return x.droit) and m.collision_layer==couche and m.scooter_tombe==null); quit()
