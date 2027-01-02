extends SceneTree
# Étape C5A des chutes : les rétroviseurs cassent, des éclats volent. Avec dessin et IMAGES=1 : photos.
var b; var m; var mur; var C; var X=[]; var fort=0.0; var nb=0
func _initialize(): var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n):
	if OS.get_environment("IMAGES")=="": return
	await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_environment("ESSAIS")+"/"+n+".jpg")
func neuf():
	# comme une nouvelle balade, sans tout recharger
	change_scene_to_file("res://modes/balade/route_rn7.tscn"); await create_timer(.8).timeout; b=current_scene; m=b.moto; C=m.get_node("Casse"); b.set_physics_process(false); b.chutes.deja_propose=true; fort=0.0; nb=0
	m.touche.connect(func(l,n,f): fort=maxf(fort,f)); C.cassee.connect(func(f): nb+=1)
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; b.moteur.demarrer()
func poser_mur(devant,tourne):
	mur=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=Vector3(60,4,.2); f.shape=x; mur.add_child(f); var d=MeshInstance3D.new(); d.mesh=BoxMesh.new(); d.mesh.size=x.size; mur.add_child(d); b.add_child(mur)
	mur.global_transform=Transform3D(Basis(Vector3.UP,m.cap+deg_to_rad(tourne)),m.position+m._devant()*devant+Vector3(0,1.8,0))
func fin(nom,photo=""):
	b.set_physics_process(true); var x={"nom":nom,"perce":false,"bas":false,"t":0.0}; var cote=0.0
	if mur!=null: cote=signf((mur.global_transform.affine_inverse()*(m.position-m._devant()*2)).z)
	while m.a_terre and x.t<7:
		await physics_frame; x.t+=1.0/Engine.physics_ticks_per_second
		if photo!="" and absf(x.t-.25)<.01: await img(photo+"a")
		if photo!="" and absf(x.t-2.5)<.01: await img(photo+"b")
		for q in C.morceaux:
			if mur!=null and (mur.global_transform.affine_inverse()*q.global_position).z*cote<0: x.perce=true
			if q.global_position.y<b.rn7.hauteur(q.global_position)-.06: x.bas=true
	b.set_physics_process(false); x.retros=m.retros.duplicate(); x.eclats=C.eclats.multimesh.visible_instance_count; x.fort=fort; x.nb=nb; x.couche=m.scooter_tombe==null or absf(m.scooter_tombe.global_basis.y.y)<.65
	await create_timer(1.5).timeout; x.vol=C.eclats.en_vol(); x.pose=C.morceaux.all(func(q): return q.posee()); x.sol=[]
	for q in C.morceaux: x.sol.append(snappedf(q.global_position.y-b.rn7.hauteur(q.global_position),.01))
	for i in x.eclats:
		var p=C.eclats._places[i].origin
		if absf(p.y-b.rn7.hauteur(p))>.03: x.bas=true
		if mur!=null and (mur.global_transform.affine_inverse()*p).z*cote<0: x.perce=true
	print("%-22s reste [gauche, droit] %s, éclats %d, plus gros coup %.1f m/s, bruits %d, posés %s à %s m"%[nom,x.retros,x.eclats,fort,nb,x.pose,x.sol]); X.append(x); return x
func choc(k,tourne,photo=""):
	await neuf(); poser(180,k); poser_mur(4.0,tourne)
	for t in 240:
		if m.a_terre: break
		m.vitesse=k/3.6; await physics_frame
	var x=await fin("mur %d km/h, %d°"%[k,90-tourne],photo); mur.queue_free(); mur=null; return x
func glisse(k,penche,photo=""):
	await neuf(); poser(600,k); m.inclinaison=penche; await physics_frame; m.tomber(); return await fin("glisse %d km/h %s"%[k,"gauche" if penche>0 else "droite"],photo)
func suite():
	var q=OS.get_environment("PARTIE")
	if q!="2":
		var a=await choc(10,0); ok("10 km/h : rien ne casse",a.retros==[true,true] and a.eclats==0)
		var t=await choc(30,0); var s=await choc(60,0,"s"); var c=await choc(105,0,"c")
		ok("105 km/h : les deux rétroviseurs cassent, plein d'éclats",c.retros==[false,false] and c.eclats>=12); ok("plus vite = plus d'éclats",t.eclats<s.eclats and s.eclats<=c.eclats)
		b.visuel.vue_guidon(true); b.visuel.retroviseurs.actif=true; for i in 4: await process_frame
		ok("rétroviseurs vivants : pas d'erreur sans glace",b.visuel.retroviseurs._glaces==[null,null]); m.placer(b.route.points[181],m.cap); m.tomber(); await physics_frame; ok("déjà cassés : plus dans les chocs",m.scooter_tombe._retros==[null,null]); await create_timer(1.2).timeout; ok("rien à casser deux fois",C.morceaux.filter(func(q): return q.mass<.45 and q.get_child_count()>0).size()<=C.MORCEAUX_AU_PLUS and m.retros==[false,false])
		await neuf(); ok("balade suivante : scooter neuf",m.retros==[true,true] and b.visuel.retroviseurs._glaces.all(func(g): return g.visible))
	if q!="1":
		var l=await glisse(8,.3); ok("petite chute lente : rien ne casse",l.retros==[true,true] and l.eclats==0)
		var g=await glisse(60,.5,"g"); var d=await glisse(60,-.5); var v=await glisse(105,-.6)
		ok("glisse à gauche : le gauche casse, pas le droit",g.retros==[false,true]); ok("glisse à droite : le droit casse, pas le gauche",d.retros==[true,false] and not v.retros[1])
		await choc(60,60,"b")
		var long=0.0; var entier=0
		for z in [[100,.02,0],[80,-.02,0],[60,.02,5.2],[80,-.02,5.2]]:
			await neuf(); poser(40,z[0]); m.inclinaison=z[1]; m.position+=Vector3(cos(m.cap),0,-sin(m.cap))*z[2]; m.position.y=b.rn7.hauteur(m.position); m.tomber(); var t=0
			while m.scooter_tombe.global_basis.y.y>.5 and t<300: await physics_frame; t+=1
			long=maxf(long,t/float(Engine.physics_ticks_per_second)); await create_timer(.6).timeout; entier+=int(m.retros==[true,true])
		ok("tombé presque droit, il se couche vite (%.2f s au plus) et casse un rétroviseur"%long,long<.6 and entier==0)
	ok("toujours couché à la fin",X.all(func(x): return x.couche)); ok("rien ne traverse les murs",X.all(func(x): return not x.perce)); ok("rien sous la route",X.all(func(x): return not x.bas)); ok("tout finit posé",X.all(func(x): return x.pose and x.vol==0 and x.sol.all(func(h): return h<.35))); quit()
