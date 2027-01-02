extends SceneTree
# Le chrono : feu, faux départ, course d'origine puis améliorée, freinage, mur, 300 m, fiche de résultats
var S := OS.get_environment("ESSAIS") + "/"
var b
func _initialize():
	root.unfocusable=true; root.mouse_passthrough=true
	ReglagesJoueur.actuels().volume=0.0; ReglagesJoueur.actuels().pieces_montees=[] as Array[String]
	change_scene_to_file("res://modes/course/course.tscn"); create_timer(1.0).timeout.connect(suite)
func att(s):
	await create_timer(s,true).timeout
	for i in 2: await process_frame
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n):
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func lacher():
	for a in ["gaz","frein_avant","frein_arriere"]: Input.action_release(a)
func textes(): return b._fiche._grille.get_children().map(func(l): return l.text)
func courir(freiner:=true, photo:=""):          # attend le vert, plein gaz, puis freine à la ligne
	while not b._depart_donne: await physics_frame
	if photo!="": await img(photo+"_vert.png")
	Input.action_press("gaz",1.0); var i=0
	while b._chrono.etat!=ChronoCourse.Etat.FREINAGE and i<4000:
		await physics_frame; i+=1
		if photo!="" and b._message!="" and b._message.begins_with("100"): await img(photo+"_100.png"); photo=""
	Input.action_release("gaz")
	if freiner: Input.action_press("frein_avant"); Input.action_press("frein_arriere")
	else: Input.action_press("gaz",1.0)
	i=0
	while not b._fiche.visible and i<2500: await process_frame; i+=1
	lacher()
func suite():
	b=current_scene; var r=ReglagesJoueur.actuels()
	ok("bouton du feu visible, pas de chrono",b._bouton_feu.visible and b._grand_temps.text=="")
	await img("c1.png")
	b._bouton_feu.pressed.emit(); await att(1.2); ok("feu en marche, moteur allumé",b._feu.en_marche and b._feu._rouges==1 and b.moteur.allume and not b._bouton_feu.visible and not b._choix.visible)
	b.menus.mettre_en_pause(true); await att(1.5); ok("la pause arrête le feu",b._feu._rouges==1); b.menus.mettre_en_pause(false)
	Input.action_press("gaz",1.0); await att(1.0); ok("faux départ",b._faux_depart>0 and not b._feu.visible); await img("c2.png"); Input.action_release("gaz")
	await att(2.6); ok("retour au départ",b.moto.position.z>.9 and b.moto.vitesse==0 and b._bouton_feu.visible)
	b._bouton_feu.pressed.emit(); Input.action_press("frein_arriere"); Input.action_press("gaz",1.0); await att(1.5); ok("frein serré : on peut donner du gaz au rouge",b._feu.en_marche and b.moto.vitesse==0); print('glisse ',.95-b.moto.position.z); lacher()
	b._lancer_feu(); Input.action_press("frein_arriere"); Input.action_press("gaz",1.0); while not b._depart_donne: await physics_frame
	Input.action_release("frein_arriere"); await att(6.5); lacher(); var elan=b._chrono.a_vitesse.get(60,-1.0); print("départ frein + gaz : 0 à 60 en %.2f s"%elan); ok("départ frein + gaz un peu plus rapide",elan>5.0 and elan<6.24)
	b._lancer_feu(); await courir(true,"c3"); var c=b._chrono; var o=ChronoCourse.calculer(Ameliorations.appliquer(b.reglages_libres,[]),500,c.freine_de)
	print("origine en roulant ",c.a_vitesse,c.a_distance," pointe %.1f, frein de %.1f : %.2f m"%[c.pointe,c.freine_de,c.freinage]); print("origine calculée  ",o.a_vitesse,o.a_distance," pointe %.1f, %.2f m"%[o.pointe,o.freinage])
	var ecart=0.0
	for d in o.a_distance: ecart=maxf(ecart,absf(c.a_distance[d]-o.a_distance[d]))
	for v in o.a_vitesse: ecart=maxf(ecart,absf(c.a_vitesse[v]-o.a_vitesse[v]))
	print("plus grand écart de temps %.3f s"%ecart); ok("scooter d'origine = calcul",ecart<.1 and absf(c.freinage-o.freinage)<1.0 and absf(c.pointe-o.pointe)<.5)
	ok("fiche ouverte, jeu arrêté",b._fiche.visible and paused and textes()[0]=="" and textes().size()==32); await img("c4.png")
	b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour ferme la fiche, sans pause",not b._fiche.visible and not paused and not b.menus.pause.visible)
	ok("pas de deuxième fiche",b._bouton_feu.visible); var m0=r.distance_totale
	r.commencer_essai(["piston_63","boitier_libre"] as Array[String],"piston_63"); change_scene_to_file("res://modes/course/course.tscn"); await att(1.0); b=current_scene
	b._lancer_feu(); await courir(); var t=b._chrono; print("amélioré ",t.a_vitesse,t.a_distance," pointe %.1f"%t.pointe)
	ok("le montage du garage va plus vite",t.a_distance[500]<c.a_distance[500]-.3 and t.pointe>c.pointe+2); ok("écart en vert",textes().any(func(x): return x.begins_with("−"))); await img("c5.png")
	ok("mètres comptés",r.distance_totale>m0+500)
	b._fiche._appuyer(FicheResultats.RECOMMENCER); await att(.3); ok("recommencer",b._feu.en_marche and not paused and b.moto.position.z>.9)
	await courir(false); ok("sans freiner : pas de distance de freinage",b._chrono.freinage<0 and textes().has("Freinage")); await img("c6.png"); b._fiche.fermer(); await att(.2)
	b._changer_longueur(); b._lancer_feu(); await courir(); ok("300 m",b._chrono.longueur==300 and not b._chrono.a_distance.has(500) and textes().size()==28 and b._chrono.temps==b._chrono.a_distance[300]); b._fiche.fermer(); await att(.2)
	b._lancer_feu(); while not b._depart_donne: await physics_frame
	Input.action_press("gaz",1.0); await att(3.0); lacher(); Input.action_press("frein_avant"); await att(5.0); lacher(); ok("arrêté en route : pas de fiche",not b._fiche.visible and b._bouton_feu.visible and b._grand_temps.text=="")
	b._changer_longueur(); var t0=Time.get_ticks_usec(); ChronoCourse.calculer(Ameliorations.appliquer(b.reglages_libres,[]),500,85); print("calcul de l'origine : %.0f ms"%((Time.get_ticks_usec()-t0)/1000.0)); quit()
