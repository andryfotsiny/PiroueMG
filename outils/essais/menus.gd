extends SceneTree
var S := OS.get_environment("ESSAIS") + "/"
func _initialize():
	change_scene_to_file("res://interface/menus/menu_principal.tscn"); create_timer(.6,true).timeout.connect(suite)
func att(s): await create_timer(s,true).timeout
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func clic(c):          # vrai toucher : doigt -> souris emulee, comme sur Android
	var p=c.get_global_rect().get_center()
	for on in [true,false]:
		var ev=InputEventMouseButton.new(); ev.button_index=1; ev.pressed=on; ev.position=p; ev.global_position=p; root.push_input(ev); await att(.06)
	await att(.12)
func glisser(p,q):          # souris -> doigt emule, comme sur le PC
	var ev=InputEventScreenTouch.new(); ev.index=0; ev.pressed=true; ev.position=p; root.push_input(ev); await att(.05)
	for i in 5:
		ev=InputEventScreenDrag.new(); ev.index=0; ev.position=p.lerp(q,(i+1)/5.0); root.push_input(ev); await att(.03)
	ev=InputEventScreenTouch.new(); ev.index=0; ev.pressed=false; ev.position=q; root.push_input(ev); await att(.05)
func bt(n,t):
	for b in n.find_children("*","Button",true,false):
		if b.text==t: return b
func suite():
	var m=current_scene; var r=ReglagesJoueur.actuels()
	print("ecran ",root.get_visible_rect().size); await img("n1.png")
	await clic(m.cartes["COURSE"]); ok("COURSE ne lance rien",current_scene==m and m._page==null)
	await clic(m.cartes["RANDONNÉE"]); ok("RANDONNEE ne lance rien",current_scene==m and m._page==null)
	await clic(m.cartes["GARAGE"]); await clic(m.cartes["MULTIJOUEUR"]); ok("GARAGE, MULTI ne lancent rien",m._page==null)
	await clic(m.cartes["OPTIONS"]); ok("page options",m._page is PageOptions)
	await img("n2.png"); await clic(bt(m._page,"Régler les graphismes")); var gr=m._page._graphismes; ok("page graphismes",gr!=null and r.mode_graphique==1 and root.msaa_3d==1)
	await clic(gr._modes[2]); var tous=true; for n in r.EFFETS: tous=tous and r.effet(n) and gr._effets[n].text.ends_with("OUI")
	ok("tout allume",tous); await img("n9.png")
	await clic(gr._modes[0]); ok("tout eteint",is_equal_approx(root.scaling_3d_scale,.7) and root.msaa_3d==0 and not r.effet("ombres"))
	await clic(gr._effets["ombres"]); ok("un seul effet : au choix",r.mode_graphique==3 and r.effet("ombres") and not r.effet("reflets") and not gr._modes[0].button_pressed); await img("n10.png")
	m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour ferme seulement les graphismes",m._page!=null and not is_instance_valid(gr)); await att(.4)
	var sl=m._page.find_children("*","HSlider",true,false)[0]; await clic(sl); ok("son %.2f"%r.volume,absf(r.volume-.5)<.06 and absf(AudioServer.get_bus_volume_db(0)-linear_to_db(r.volume))<.1)
	await clic(bt(m._page,"Grands")); await clic(bt(m._page,"À gauche")); ok("commandes",r.taille_boutons==2 and r.gaucher)
	await clic(bt(m._page,"Gyroscope")); await clic(bt(m._page,"Vive")); ok("gyroscope",r.gyroscope and r.sensibilite==2); await img("n2b.png")
	await clic(bt(m._page,"Placer les touches")); var pl=m._page._placement; var T=pl.touches; await img("n7.png")
	var r0=T.rectangle("frein"); await glisser(r0.get_center(),r0.get_center()+Vector2(180,-260)); var r1=T.rectangle("frein")
	ok("touche deplacee",(r1.get_center()-r0.get_center()).distance_to(Vector2(180,-260))<2.0 and T.choisie=="frein" and T.doigts.is_empty())
	await clic(bt(pl,"Plus grand")); await clic(bt(pl,"Plus grand")); ok("touche agrandie",T.rectangle("frein").size.x>r1.size.x*1.2)
	await glisser(T.rectangle("recul").get_center(),Vector2(5000,5000)); ok("jamais hors de l'ecran",Rect2(Vector2.ZERO,T.size).grow(.5).encloses(T.rectangle("recul"))); await img("n8.png")
	var x=T.rectangle("frein").get_center().x; BoutonsTactiles.choisir_cote(r,false); ok("changer de cote garde les places",absf(T.rectangle("frein").get_center().x-(T.size.x-x))<1.0); BoutonsTactiles.choisir_cote(r,true)
	var g=ResourceLoader.load(ReglagesJoueur.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE); ok("places gardees",g.places.has("frein") and g.tailles["frein"]>1.2)
	await glisser(T.rectangle("vue").get_center(),T.rectangle("pause").get_center()); ok("touches collees : prevenu",pl._aide.text==PlacerTouches.COLLEES)
	m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour ferme seulement les touches",m._page!=null and not is_instance_valid(pl)); await att(.4)
	await clic(bt(m._page,"Placer les touches")); pl=m._page._placement; await clic(bt(pl,"Tout remettre")); ok("tout remettre",r.places.is_empty() and r.tailles.is_empty() and not pl.touches.collees()); await clic(bt(pl,"Terminé"))
	await clic(bt(m._page,"Retour")); ok("fermee",m._page==null)
	await clic(m.cartes["PILOTE"]); m._page.find_children("*","LineEdit",true,false)[0].text="Essai"; m._page.find_children("*","LineEdit",true,false)[0].text_changed.emit("Essai"); await img("n3.png")
	m._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour telephone ferme la page",m._page==null and m.cartes["PILOTE"].sous_titre=="Essai")
	await clic(m.cartes["GALERIE"]); await clic(bt(m._page,">")); ok("galerie",m._page._place==1); await img("n4.png"); await clic(bt(m._page,"Retour"))
	await clic(m.cartes["BALADE"]); await att(1.5); var b=current_scene; ok("balade lancee",b!=null and b.get("moto")!=null)
	var R=b.boutons._rectangles(); ok("gaz a gauche",R["gaz"].position.x<200 and R["frein"].end.x<=R["volant"].position.x)
	var dedans=true
	for k in R:
		dedans=dedans and root.get_visible_rect().encloses(R[k])
		for q in R: if q!=k and R[k].intersects(R[q]): dedans=false; print(k,q)
	ok("boutons dans l'ecran, sans se toucher",dedans)
	b._sur_appui("moteur"); await att(.7)
	Input.action_press("gaz"); await att(2.0); Input.action_release("gaz"); await img("n5.png")
	b._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); b._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); ok("retour double = pause",paused); b._mettre_en_pause(true); await att(.1); await img("n6.png"); ok("distance gardee %.1f"%r.distance_totale,absf(r.distance_totale-b.moto.distance)<.01)
	await clic(bt(b.menu,"Menu principal")); await att(.4); ok("retour au menu",current_scene.get("cartes")!=null and not paused)
	var f=ResourceLoader.load(ReglagesJoueur.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE); ok("fichier garde",f.nom_pilote=="Essai" and f.mode_graphique==3 and f.effets["ombres"] and not f.effets["reflets"] and f.gaucher and f.gyroscope and f.sensibilite==2 and f.distance_totale>1)
	await clic(current_scene.cartes["BALADE"]); await att(1.2); ok("2e balade",current_scene.get("moto")!=null and not paused); quit()
