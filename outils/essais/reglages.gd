extends SceneTree
# Menu Réglages pendant une balade sur la RN7. IMAGES=1 : photos. Vrais appuis, comme au doigt.
var b; var P; var r; var S:=OS.get_environment("ESSAIS")+"/"
func _initialize():
	DisplayServer.window_set_input_event_callback(Callable()); DisplayServer.window_set_window_event_callback(Callable()); root.unfocusable=true; root.mouse_passthrough=true
	r=ReglagesJoueur.actuels(); r.volume=0.8; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func att(s): await create_timer(s,true).timeout; await process_frame; await process_frame
func img(n): if OS.get_environment("IMAGES")=="1": await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(S+n+".jpg",.92)
func appui(c,part=Vector2(.5,.5)):
	var p=c.get_global_rect().position+c.get_global_rect().size*part
	for on in [true,false]:
		var ev=InputEventMouseButton.new(); ev.button_index=1; ev.pressed=on; ev.position=p; ev.global_position=p; root.push_input(ev); await att(.04)
func onglet(nom): await appui(P.onglets[P.ONGLETS.find(nom)]); await att(.05)
func fleche(nom,sens="Apres"): P._defile.ensure_control_visible(P.lignes[nom]); await process_frame; await process_frame; await appui(P.lignes[nom].find_child(sens,true,false))
func valeur(nom): return P.lignes[nom]._valeur.text
func touffes():
	var n=0
	for x in get_nodes_in_group("herbe"): n+=x.multimesh.visible_instance_count*int(x.visible)
	return n
func suite():
	var c=b; b=current_scene; c=b.camera; OS.delay_msec(2500); await att(.3); b.menus.mettre_en_pause(true); await att(.1)
	var bouton; for x in b.menus.pause.find_children("*","Button",true,false): if x.text=="Réglages": bouton=x
	await appui(bouton); P=b.menus.pause._options; ok("ouvert depuis la pause, sur la caméra",P is PageReglages and P.lignes.has("Distance")); ok("le jeu se voit : plus de compteur ni de pause",not b.compteur.visible and not b.menus.pause._centre.visible and P.fond.color.a<.7); await img("m0")
	var d0=c.position.distance_to(b.moto.position); await fleche("Distance"); await fleche("Distance"); var d1=c.position.distance_to(b.moto.position)
	ok("Loin : la caméra recule tout de suite derrière le menu (%.1f puis %.1f m)"%[d0,d1],r.distance_camera==2 and d1>d0+1 and valeur("Distance")=="Loin" and paused); await img("m1")
	await fleche("Distance"); ok("la flèche tourne en rond",r.distance_camera==0); await fleche("Distance","Avant"); ok("l'autre aussi",r.distance_camera==2)
	await appui(P.lignes["Secousses"],Vector2(.2,.5)); ok("toucher une ligne l'explique",P._titre_texte.text=="SECOUSSES" and r.vibration==2)
	for q in ["Hauteur","Mouvement","Secousses"]: await fleche(q)
	ok("hauteur, mouvement, secousses",r.hauteur_camera==2 and r.mouvement_camera==0 and r.vibration==0 and c.mouvement==0)
	var a=P.lignes["Angle de vue"]._curseur; await appui(a,Vector2(.98,.5)); var ouvert=c.fov; await img("n1"); await appui(a,Vector2(.02,.5)); ok("angle de vue : %.0f° à %.0f°"%[c.fov,ouvert],absf(c.fov-58)<.6 and absf(ouvert-74)<.6); await img("n0")
	c.guidon=true; r.angle_de_vue=1.0; ok("en vue guidon aussi",absf(c.fov-84)<.1); c.guidon=false; r.angle_de_vue=0.0
	await appui(P.remettre); ok("réinitialiser : demande encore",r.hauteur_camera==2 and P.remettre.text=="Appuie encore"); await att(3.2); ok("puis oublie",P.remettre.text==P.REINITIALISER)
	r.niveau=0; await appui(P.remettre); await appui(P.remettre); ok("deux appuis : cet onglet seulement",r.distance_camera==0 and r.hauteur_camera==1 and r.mouvement_camera==2 and r.vibration==2 and r.niveau==0 and r.angle_de_vue==.5 and absf(c.fov-66)<.1 and valeur("Hauteur")=="Normale"); r.niveau=1
	await onglet("Conduite"); await fleche("Niveau"); await fleche("ABS"); ok("conduite",b.moto.aide and b.moto.avec_abs); await fleche("Ralenti des chutes"); ok("ralenti des chutes : Non",not r.ralenti); await fleche("Ralenti des chutes"); await fleche("Chiffres de test"); ok("chiffres de test",b.mesure!=null); await img("m2"); await fleche("Chiffres de test"); await fleche("Niveau"); await fleche("ABS")
	await onglet("Commandes"); await img("m3"); await fleche("Côté du gaz"); await fleche("Taille des boutons"); ok("commandes",r.gaucher and r.taille_boutons==2); r.places["gaz"]=Vector2(.5,.5)
	var T=b.boutons; var fo=[]
	for x in 3: r.sensibilite=x; T._tourner(.5); fo.append(Input.get_action_strength("droite")); T._tourner(1.0); fo.append(Input.get_action_strength("droite"))
	T._tourner(0.0); ok("sensibilité du volant à moitié : %.2f, %.2f, %.2f ; pareil à fond"%[fo[0],fo[2],fo[4]],fo[0]<fo[2]-.08 and fo[4]>fo[2]+.08 and fo[1]==1.0 and fo[3]==1.0 and fo[5]==1.0); r.sensibilite=1
	await fleche("Place des boutons"); ok("place des boutons",is_instance_valid(P._placement)); b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.4); ok("retour ferme seulement cette page",is_instance_valid(P) and not is_instance_valid(P._placement))
	await appui(P.remettre); await appui(P.remettre); ok("commandes remises, places aussi",not r.gaucher and r.taille_boutons==1 and r.places.is_empty())
	await onglet("Graphismes"); await img("m4"); var h2=touffes(); await fleche("Herbe"); var h0=touffes(); await img("h0"); await fleche("Herbe"); var h1=touffes(); await img("h1"); await fleche("Herbe"); ok("herbe : %d touffes, peu %d, non %d"%[h2,h1,h0],h2>1000 and h0==0 and absf(h1/float(h2)-.4)<.02 and touffes()==h2 and r.details==4); r.choisir_details(2); P._montrer()
	await fleche("Détails"); ok("Ultra : tout est allumé",r.effet("lueurs") and valeur("Ombres du soleil")=="Oui" and valeur("Détails")=="Ultra"); await fleche("Détails"); ok("Base : effets éteints, peu d'herbe, même résolution",valeur("Détails")=="Base" and valeur("Herbe")=="Peu" and not r.effet("ombres") and root.scaling_3d_scale==1.0)
	await fleche("Détails"); ok("Moyen : ombres sans reflets",valeur("Détails")=="Moyen" and r.effet("ombres") and not r.effet("reflets") and valeur("Herbe")=="Normale"); r.choisir_details(0); P._montrer()
	await fleche("Résolution"); ok("résolution très basse : la moitié",valeur("Résolution")=="Très basse" and r.resolution==-1 and is_equal_approx(root.scaling_3d_scale,.5) and ResourceLoader.load(ReglagesJoueur.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE).resolution==-1); await img("m4b")
	await fleche("Résolution"); ok("résolution basse, notée lourde",valeur("Résolution")=="Basse" and is_equal_approx(root.scaling_3d_scale,.7) and P._poids.visible and P._poids.text.begins_with("Lourd") and valeur("Détails")=="Base"); await fleche("Résolution"); ok("puis moyenne",is_equal_approx(root.scaling_3d_scale,.85))
	await fleche("Images/s max"); ok("60 images/s au plus",valeur("Images/s max")=="60" and Engine.max_fps==60); await fleche("Images/s max"); ok("120 : sans limite",Engine.max_fps==0); await fleche("Images/s max")
	await fleche("Ombres du soleil"); ok("un effet : au choix",r.effet("ombres") and valeur("Détails")=="Au choix" and not r.effet("reflets")); await fleche("Moment"); ok("le soir tout de suite",r.soir)
	P._defile.scroll_vertical=5000; await att(.1); var n=P.lignes["Bords lisses"]; ok("la liste défile jusqu'en bas",P._defile.get_global_rect().grow(1).encloses(n.get_global_rect())); await fleche("Bords lisses"); ok("bords lisses, léger",r.effet("lissage") and not P._poids.visible and root.msaa_3d==Viewport.MSAA_2X); await img("m5")
	await appui(P.remettre); await appui(P.remettre); ok("graphismes remis",r.details==2 and not r.soir and valeur("Détails")=="Élevé" and root.scaling_3d_scale==1.0 and Engine.max_fps==0)
	var vieux=[]; for v in [[-1,{}],[0,{}],[1,{}],[2,{}],[3,{"nettete":false,"ombres":true}],[3,{"nettete":true}]]: var q=ReglagesJoueur.new(); q.mode_graphique=v[0]; q.effets.assign(v[1]); q.reprendre_ancien_mode(); vieux.append([q.details,q.resolution,q.mode_graphique,q.effets.has("nettete")])
	ok("les anciens choix sont gardés",vieux==[[2,2,-1,false],[0,0,-1,false],[2,2,-1,false],[3,2,-1,false],[4,0,-1,false],[4,2,-1,false]])
	await onglet("Son"); var s=P.lignes["Volume général"]._curseur; await appui(s); ok("son %.2f"%r.volume,absf(r.volume-.5)<.06 and absf(AudioServer.get_bus_volume_db(0)-linear_to_db(r.volume))<.1); 
	for q in [["Moteur","volume_moteur"],["Vent","volume_vent"],["Chocs","volume_chocs"]]:
		var k=AudioServer.get_bus_index(q[0]); await appui(P.lignes[q[0]]._curseur); var joue=P._essai.playing and P._essai.bus==q[0]; ok("%s : son volume seul, et on l'entend"%q[0],absf(r.get(q[1])-.5)<.06 and absf(AudioServer.get_bus_volume_db(k)-linear_to_db(r.get(q[1])))<.1 and joue)
	await img("m6"); await att(1.4); ok("l'essai du son s'arrête",not P._essai.playing)
	await appui(P.lignes["Vent"]._curseur,Vector2(.01,.5)); ok("vent à 0 : muet, pas le reste",AudioServer.is_bus_mute(AudioServer.get_bus_index("Vent")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Moteur")) and not AudioServer.is_bus_mute(0))
	var v0=r.volume; await appui(P.remettre); await appui(P.remettre); ok("sons remis",r.volume==.8 and r.volume_vent==1.0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Vent")))
	var so=b.moto; ok("chaque bruit dans sa voie",so.get_node("Son").bus==&"Moteur" and so.get_node("SonChoc").bus==&"Chocs" and so.get_node("SonRoues")._vent.bus==&"Vent" and so.get_node("SonRoues").bus==&"Master")

	var f=ResourceLoader.load(ReglagesJoueur.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE); ok("gardé dans le téléphone",absf(f.volume-r.volume)<.01)
	var ecran=root.get_visible_rect(); var bien=true; var petit=999.0
	for i in 5:
		P.ouvrir_onglet(i); await att(.06)
		for x in P.find_children("*","Button",true,false): petit=minf(petit,minf(x.size.x,x.size.y)); if not x.text in ["<",">"] and not ecran.grow(-14).encloses(x.get_global_rect()): bien=false; print("dehors ",x.text)
		if P._defile.get_global_rect().position.x<80: bien=false
		for l in P.lignes.values(): var e=l._ligne.get_child(0); var large=e.get_theme_font("font").get_string_size(e.text,0,-1,28).x; if large>e.size.x: bien=false; print("coupé : ",e.text)
	ok("tout dans l'écran, rien sous l'encoche, rien de coupé",bien); ok("facile à toucher : %d au plus petit"%petit,petit>=60)
	P.ouvrir_onglet(3); await appui(P.retour); await att(.1); ok("Retour : la pause revient, le compteur aussi",paused and b.menus.pause._centre.visible and b.compteur.visible and not is_instance_valid(b.menus.pause._options))
	await appui(bouton); ok("il se rouvre sur le même onglet",b.menus.pause._options.lignes.has("Détails")); await att(.4); b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.5); ok("retour du téléphone",paused and b.menus.pause._centre.visible)
	b.menus.mettre_en_pause(false); await att(.2); ok("on repart",not paused and not b.menus.pause.visible); quit()
