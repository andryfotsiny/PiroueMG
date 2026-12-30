extends SceneTree
# Le garage : pièces fermées, essai sans monter, montage gardé, mêmes chiffres en direct et par calcul, effet en balade
var S := OS.get_environment("ESSAIS") + "/"
func _initialize():
	ReglagesJoueur.actuels().distance_totale=21000.0
	change_scene_to_file("res://garage/garage.tscn"); create_timer(.8,true).timeout.connect(suite)
func att(s): await create_timer(s,true).timeout
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func clic(c):
	var p=c.get_global_rect().get_center()
	for on in [true,false]:
		var ev=InputEventMouseButton.new(); ev.button_index=1; ev.pressed=on; ev.position=p; ev.global_position=p; root.push_input(ev); await att(.06)
	await att(.12)
func bt(n,t):
	for b in n.find_children("*","Button",true,false):
		if b.text==t: return b
func suite():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)      # la vraie souris ne gêne pas l'essai
	var g=current_scene; var p=g.page; var r=ReglagesJoueur.actuels(); var base=g.BASE
	print("ecran ",root.get_visible_rect().size); await img("g1.png")
	var t0=Time.get_ticks_usec(); var m0=BancEssai.mesurer(base); print("calcul ",(Time.get_ticks_usec()-t0)/1000.0," ms")
	print("origine ",m0)
	for a in Ameliorations.donnees()["ameliorations"]:
		var L: Array[String]=[a["id"]]; print("piece %s "%a["id"],BancEssai.mesurer(Ameliorations.appliquer(base,L)))
	ok("origine 86 km/h, 6,4 s",absf(m0["vitesse"]-86)<1.5 and absf(m0["temps"]-6.4)<.3)
	var ecran=root.get_visible_rect(); var dedans=true
	for c in g.find_children("*","Button",true,false): dedans=dedans and ecran.encloses(c.get_global_rect())
	await clic(bt(p,"›")); ok("flèche : famille suivante",p._categorie=="transmission")
	for fam in ["moteur","transmission","échappement","freins","suspension","roues","carénages"]:
		await clic(bt(p,fam.capitalize()))
		for c in g.find_children("*","Button",true,false): dedans=dedans and ecran.encloses(c.get_global_rect())
		await img("f_%s.png"%fam)
		ok("famille "+fam,Ameliorations.categorie(Ameliorations.trouver(p.choisie))==fam)
	ok("tout tient dans l'écran",dedans)
	await clic(bt(p,"Moteur")); await clic(p.cartes["culasse_sport"]); ok("35 km : fermée",p._monter.disabled and "35" in p._texte.text)
	await clic(p.cartes["piston_63"]); ok("piston ouvert à 20 km",not p._monter.disabled)
	var pos=g.moto.position
	await clic(p._essayer); ok("essai lancé, rien monté",g.etape==1 and r.pieces_montees.is_empty() and not p._bas.visible)
	await att(6.0); await img("g2.png"); ok("sur place, la roue tourne",g.moto.position==pos and g.moto.vitesse>10)
	while g.etape==2: await att(.1)
	print(p.resultat.text," en ",g.banc.chrono," s"); await img("g3.png")
	var L1: Array[String]=["piston_63"]; var m1=BancEssai.mesurer(Ameliorations.appliquer(base,L1))
	ok("direct = calcul",absf(g.banc.pointe*3.6-m1["vitesse"])<.1 and absf(g.banc.temps_60-m1["temps"])<.05)
	while g.etape!=0: await att(.1)
	ok("après l'essai : moto d'origine",g.moto.reglages.puissance==base.puissance)
	await clic(p._monter); ok("piston monté",r.pieces_montees==L1 and g.moto.reglages.puissance>base.puissance*1.13)
	ok("gardé dans le téléphone",(ResourceLoader.load(r.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE) as ReglagesJoueur).pieces_montees==L1); await img("g4.png")
	r.distance_totale=40000.0; await clic(p.cartes["culasse_sport"]); await clic(p._monter); ok("culasse avec piston",r.pieces_montees.size()==2)
	await clic(p.cartes["piston_63"]); await clic(p._monter); ok("sans piston, plus de culasse",r.pieces_montees.is_empty())
	await clic(bt(p,"Transmission")); await clic(p.cartes["galets_legers"]); await clic(p._monter); await clic(p.cartes["galets_lourds"]); await img("g5.png"); await clic(p._monter)
	ok("la page tient toujours après un essai",ecran.encloses(p.get_global_rect()))
	ok("un seul jeu de galets",r.pieces_montees==(["galets_lourds"] as Array[String]))
	await clic(p._mon_scooter); await att(2.5); await clic(p._arreter); ok("bouton Arrêter",g.etape==3 or g.etape==0)
	while g.etape!=0: await att(.1)
	await clic(p._monter); await clic(bt(p,"Moteur")); await clic(p._monter); ok("piston remonté",r.pieces_montees==L1)
	await clic(bt(g,"Retour")); await att(.6); ok("retour au menu",current_scene.name!="Garage")
	change_scene_to_file("res://modes/balade/balade.tscn"); await att(1.5); var b=current_scene
	ok("en balade : plus de force, même limite dans la cour",b.moto.reglages.puissance>8500 and b.moto.reglages.vitesse_max==6.0)
	quit()
