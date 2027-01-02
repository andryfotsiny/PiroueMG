extends SceneTree
# Étape C5C : le pilote se relève, et le ralenti. IMAGES=1 (avec une fenêtre) : photos. PARTIE=1 : se relever, 2 : ralenti.
var b; var m; var P; var c; var photos=OS.get_environment("IMAGES")=="1"; var partie=OS.get_environment("PARTIE")
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(i,k):
	var p=b.route.points[i]; var v=b.route.points[i+3]-p; m.placer(p,atan2(-v.x,-v.z)); m.position.y=b.rn7.hauteur(m.position); m.aide=false; m.gaz=0.0; m.direction=0.0; m.vitesse=k/3.6; c.suivre(m,1.0); await process_frame
func bloc(lieu,taille,tourne=0.0):
	var s=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=taille; f.shape=x; s.add_child(f); root.add_child(s); s.global_transform=Transform3D(Basis(Vector3.UP,m.cap+tourne),lieu); return s
func photo(n): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg"%[OS.get_environment("ESSAIS"),n],.9)
func os(n): return P._sk.global_transform*P._sk.get_bone_global_pose(P._sk.find_bone(n)).origin
# lance une chute, appuie sur RELEVER et suit le geste jusqu'au bout
func releve(nom):
	var x={"nom":nom,"t":0.0,"saut":0.0,"bas":9.0,"os":"","haut":0.0,"leve":false,"glisse":0.0,"dos":false,"sur":false}; var t=0.0
	b.chutes.appuyer()
	while m.a_terre and not P.se_releve() and t<8: await process_frame; t+=1.0/60
	if not P.se_releve(): print(nom," : pas d'animation"); return x
	x.leve=true; x.dos=P._releve.sur_le_dos; var avant={}; var noms=["pelvis","head","hand_l","hand_r","foot_l","foot_r","calf_l","calf_r","lowerarm_l","lowerarm_r"]; var k=0
	while m.a_terre and x.t<5:
		for n in noms:
			var q=os(n); var h=q.y-b.rn7.hauteur(q)
			if h<x.bas: x.bas=h; x.os=n
			if avant.has(n): if q.distance_to(avant[n])>x.saut: x.saut=q.distance_to(avant[n]); x.ou="%s à %.1f s"%[n,x.t]
			avant[n]=q
		x.haut=os("head").y-b.rn7.hauteur(os("head"))
		if photos and k%15==0: await photo("%s_%03d"%[nom,k])
		k+=1; await process_frame; x.t+=1.0/60
	x.sur=not P.tombe() and m.vitesse<.01 and b.rn7.eloignement(m.position)<3
	print("%s (%s) : %.1f s, tête à %.2f m à la fin, plus bas %.3f m (%s), au plus %.1f cm par image (%s)"%[nom,"dos" if x.dos else "ventre",x.t,x.haut,x.bas,x.os,x.saut*100,x.get("ou","")]); return x
func attendre(s): for i in int(s*60): await process_frame
# le met par terre sur le ventre, le dos ou le côté : on tourne tous ses morceaux avant qu'il tombe
func coucher(i,tourne):
	await poser(i,0); m.tomber(); var p=P.corps().morceaux["pelvis"].global_position; var T=Transform3D(Basis.IDENTITY,p+Vector3(cos(m.cap),0,-sin(m.cap))*2.0+Vector3(0,.1,0))*Transform3D(Basis(Vector3.UP,m.cap)*Basis(Vector3.RIGHT,tourne),Vector3.ZERO)*Transform3D(Basis(Vector3.UP,-m.cap),Vector3.ZERO)*Transform3D(Basis.IDENTITY,-p)
	for o in P.corps().morceaux.values(): o.global_transform=T*o.global_transform; o.linear_velocity=Vector3.ZERO; o.angular_velocity=Vector3.ZERO
	await attendre(1.6)
func suite():
	b=current_scene; m=b.moto; c=b.camera; P=b.visuel.pilote; b.set_physics_process(false); b.chutes.deja_propose=true; ReglagesJoueur.actuels().ralenti=false
	if partie!="2": await se_relever()
	if partie!="1": await au_ralenti()
	quit()
func se_relever():
	var X=[]
	await coucher(300,-PI/2); X.append(await releve("ventre")); await coucher(500,PI/2); X.append(await releve("dos")); await poser(600,50); m.inclinaison=.4; m.tomber(); await attendre(1.2); X.append(await releve("glissade"))
	await poser(800,60); var mur=bloc(m.position+m._devant()*5+Vector3(0,1.4,0),Vector3(14,3,.3))
	for t in 60:
		if m.a_terre: break
		m.vitesse=60/3.6; await physics_frame
	await attendre(1.2); X.append(await releve("mur60")); mur.queue_free(); await physics_frame
	ok("il se relève sur le ventre et sur le dos",X[0].leve and X[1].leve and not X[0].dos and X[1].dos); var V=X.filter(func(x): return x.leve)
	ok("en 2 à 3 secondes",V.all(func(x): return x.t>2 and x.t<3)); ok("debout à la fin",V.all(func(x): return x.haut>1.35)); ok("rien sous la route",V.all(func(x): return x.bas>.02)); ok("pas de saut",V.all(func(x): return x.saut<.09))
	ok("puis sur le scooter, arrêté, sur la route",X.all(func(x): return x.sur or not x.leve) and not m.a_terre)
	# enfermé entre quatre murs
	await coucher(300,-PI/2); var q=P.lieu(); var M=[]
	for s in [[1,0],[-1,0],[0,1],[0,-1]]: M.append(bloc(q+Basis(Vector3.UP,m.cap)*Vector3(s[0]*.45,.8,s[1]*.45),Vector3(.1 if s[0] else 1.0,2,.1 if s[1] else 1.0)))
	await physics_frame; b.chutes.appuyer(); await process_frame; await process_frame; ok("coincé : pas d'animation, tout de suite sur la route",not m.a_terre and not P.tombe())
	for s in M: s.queue_free()
	# deux appuis
	await coucher(300,-PI/2); ok("bouton RELEVER",not b.boutons.passer and "relever" in b.boutons.seulement); b.chutes.appuyer(); await attendre(.5); ok("il se relève, le bouton dit PASSER",P.se_releve() and b.boutons.passer); b.chutes.appuyer(); ok("deuxième appui : on passe",not m.a_terre and not P.tombe() and b.boutons.seulement.is_empty())
	await process_frame; var assis=P.get_parent()==b.visuel or b.visuel.is_ancestor_of(P); await attendre(.5); ok("il est bien assis, mains sur le guidon",assis and P.ecart("bras_l")<.02 and P.ecart("bras_r")<.02 and P.ecart("jambe_r")<.02)
	# pause, départ, réparer pendant le geste
	await coucher(300,PI/2); b.chutes.appuyer(); await attendre(.5); var av=P._releve.temps; b.menus.mettre_en_pause(true); await attendre(.5); ok("la pause arrête le geste",P._releve.temps==av); b.menus.mettre_en_pause(false); b.placer_au_depart(); ok("revenir au départ pendant le geste",not P.tombe() and not m.a_terre)
	await coucher(300,PI/2); var t=0.0
	while m.a_terre and not P.se_releve() and t<9: await process_frame; t+=1.0/60
	ok("sans appuyer, il se relève aussi",P.se_releve()); await attendre(2.8); ok("et repart",not m.a_terre)
func taper(k):
	await poser(180,k); var mur=bloc(m.position+m._devant()*4+Vector3(0,1.4,0),Vector3(14,3,.3))
	for t in 90:
		if m.a_terre: break
		m.vitesse=k/3.6; await physics_frame
	return mur
func au_ralenti():
	var r=ReglagesJoueur.actuels(); var casse=m.get_node("Casse"); var N=[]; var loin=[]
	for oui in [false,true]:
		r.ralenti=oui; var mur=await taper(60); var d=b.chutes.ralenti.en_cours(); var t=0.0; var calculs=0; var p0=m.position; var dernier=Engine.get_physics_frames(); var pire=0
		while t<1.45:
			await process_frame; t+=1.0/60; var f=Engine.get_physics_frames(); pire=maxi(pire,f-dernier); dernier=f
			if photos and oui and int(t*60)%18==0: await photo("ralenti_%03d"%int(t*60))
		if oui: ok("éjecté : ralenti",d); ok("au plus %d calculs par image"%pire,pire<=2); await attendre(.15); ok("fini après 1,5 s, tout est revenu",not b.chutes.ralenti.en_cours() and Engine.time_scale==1.0)
		else: ok("réglé sur Non : pas de ralenti",not d and Engine.time_scale==1.0)
		await attendre(3.0 if oui else 2.0); loin.append(P.lieu().distance_to(p0)); N.append(get_nodes_in_group("morceaux").size()); print("  ralenti %s : pilote à %.1f m, rétros %s"%[oui,loin[-1],m.retros]); b.chutes.finir(); casse.reparer(); mur.queue_free(); await physics_frame
	ok("la même chute, avec ou sans ralenti (%.1f et %.1f m)"%loin,absf(loin[0]-loin[1])<2.5)
	await poser(600,60); m.inclinaison=.4; m.tomber(); ok("simple glissade : pas de ralenti",not b.chutes.ralenti.en_cours()); b.chutes.finir()
	var mur=await taper(60); b.menus.mettre_en_pause(true); ok("la pause l'arrête",Engine.time_scale==1.0); b.menus.mettre_en_pause(false); b.chutes.finir(); mur.queue_free(); await physics_frame
	mur=await taper(60); await attendre(1.05); var encore=b.chutes.ralenti.en_cours(); b._sur_appui("relever"); ok("RELEVER après une vraie seconde, et il l'arrête",encore and not b.chutes.ralenti.en_cours() and b.chutes.veut_se_relever); b.chutes.finir(); mur.queue_free(); await physics_frame
	mur=await taper(60); b.chutes.ralenti._exit_tree(); ok("quitter la balade remet la vitesse",Engine.time_scale==1.0)
