extends SceneTree
# Ticket moto, étape 6 : les pièces touchées se détachent selon la force, et « Réparer » remet tout. Avec dessin et IMAGES=1 : photos.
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
func parties():
	var l=[]
	for p in b.visuel.fiche.pieces:
		if p.seuil>0.0 and not b.visuel.dessin_de(p.chemin).visible: l.append(p.chemin.get_file())
	return l
func suite():
	var q=OS.get_environment("PARTIE")
	if q!="2":
		await choc(10,0); ok("10 km/h : aucune pièce ne part",parties().is_empty())
		await choc(30,0); var a=parties(); print("30 : ",a)
		await choc(60,0,"p60"); var d=parties(); print("60 : ",d)
		ok("60 km/h de face : des pièces de l'avant partent",d.any(func(n): return n in ["FaceAvant","Ecusson","OptiqueGauche","OptiqueDroite","TeteAvant","VerrePhare","AileGauche","AileDroite"]))
		ok("plus vite = plus de pièces",a.size()<=d.size())
		ok("les pièces posées ne bougent plus",C.morceaux.all(func(x): return x.posee()))
		ok("le scooter garde sa selle et son plancher",not "Selle" in d and not "Plancher" in d)
		# Réparer
		ok("il est abîmé",C.abimee()); b.menus.mettre_en_pause(true); ok("« Réparer » est dans le menu",b.menus.pause._bouton_reparer.visible); await img("menu")
		b.menus.pause.reparer.emit(); await process_frame; await process_frame
		ok("réparé : toutes les pièces sont là",parties().is_empty() and m.retros==[true,true]); ok("réparé : plus de rayure ni de débris",C.rayures.nombre==0 and C.morceaux.is_empty() and C.eclats.multimesh.visible_instance_count==0)
		ok("le jeu reprend, scooter debout",not paused and not m.a_terre); b.menus.mettre_en_pause(true); ok("rien d'abîmé : le bouton est caché",not b.menus.pause._bouton_reparer.visible); b.menus.mettre_en_pause(false)
		await img("repare"); X.clear(); poser(180,60); poser_mur(4.0,0)
		for t in 240:
			if m.a_terre: break
			m.vitesse=60/3.6; await physics_frame
		await fin("après réparation"); mur.queue_free(); mur=null; ok("réparé, il peut casser de nouveau",not parties().is_empty())
	if q!="1":
		await glisse(8,.3); ok("petite chute lente : aucune pièce ne part",parties().is_empty())
		await glisse(60,.5,"pg"); print("glisse 60 : ",parties())
		await choc(105,0,"p105"); var f=parties(); print("105 : ",f); ok("105 km/h : débris limités",C.morceaux.size()<=C.MORCEAUX_AU_PLUS and f.size()>=4)
		b.set_physics_process(false); m.placer(b.route.points[300],m.cap); b.visuel.redresser(); await create_timer(.2).timeout
		for z in [["nez",Vector3(-1.3,1.1,-2.0)],["dos",Vector3(1.3,1.2,1.9)]]:
			var cam=Camera3D.new(); b.add_child(cam); cam.fov=50; cam.look_at_from_position(m.global_transform*z[1],m.global_transform*Vector3(0,.65,0)); cam.make_current(); await process_frame; await img("casse_"+z[0])
	ok("rien ne traverse les murs",X.all(func(x): return not x.perce)); ok("rien sous la route",X.all(func(x): return not x.bas)); quit()
