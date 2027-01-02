extends SceneTree
# Le jeu ralentit ou le téléphone chauffe : il demande avant de baisser un réglage. IMAGES=1 : photos.
var b; var s; var w; var r; var S:=OS.get_environment("ESSAIS")+"/"
func _initialize(): r=ReglagesJoueur.actuels(); r.volume=0.0; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func att(s_): await create_timer(s_,true).timeout; await process_frame; await process_frame
func img(n): if OS.get_environment("IMAGES")=="1": await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(S+n+".jpg",.92)
func bouton(t): return w.find_children("*","Button",true,false).filter(func(x): return x.text==t)[0]
func remettre(): s.se_tait=false; s._chaleur_dite=false; s._attente=0.0; s._lent=false; s._chaleur=-1
func lent(ips,chaleur): s._attente=0.0; s._recommencer(); s.juger(ips,chaleur); await process_frame; await process_frame
func suite():
	while current_scene==null or current_scene.get("surveillance")==null: await process_frame
	b=current_scene; s=b.surveillance; w=s.fenetre; await att(.5); r.details=3; r.resolution=2; r.avertir=true
	remettre(); await lent(60.0,1); ok("60 images/s, un peu chaud : pas de question",not w.visible and not paused)
	await lent(50.0,1); ok("50 images/s : question, jeu arrêté",w.visible and paused and b.fenetre_ouverte()==w and w._titre.text=="LE TÉLÉPHONE CHAUFFE"); ok("rien n'a changé avant la réponse",r.resolution==2 and r.details==3); await img("avertir1")
	bouton("Oui").pressed.emit(); ok("un seul oui : Élevée vers Moyenne et Ultra vers Élevé, appliqué",r.resolution==1 and r.details==2 and is_equal_approx(root.scaling_3d_scale,.85) and not paused and not w.visible)
	s.juger(50.0,0); await process_frame; await process_frame; ok("pas de nouvelle question tout de suite",not w.visible and s._attente>50.0)
	await lent(50.0,0); ok("plus tard, téléphone froid : « le jeu ralentit »",w.visible and w._titre.text=="LE JEU RALENTIT"); bouton("Oui").pressed.emit(); ok("encore oui : Basse et Moyen",r.details==1 and r.resolution==0 and not paused); r.details=2; r.resolution=1
	await lent(50.0,0); b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); ok("le bouton retour : c'est non, et rien ne change",not w.visible and not paused and r.details==2 and r.resolution==1); await lent(40.0,2); ok("après un non : plus de question",not w.visible)
	remettre(); await lent(60.0,2); ok("très chaud sans ralentir : question",w.visible); bouton("Oui").pressed.emit(); await lent(60.0,2); ok("la chaleur seule : une seule fois",not w.visible and r.resolution==0 and r.details==1)
	r.details=0; remettre(); await lent(50.0,0); ok("de Basse vers Très basse",w.visible and "Basse vers Très basse" in w._texte.text); bouton("Oui").pressed.emit(); ok("oui : la moitié",r.resolution==-1 and is_equal_approx(root.scaling_3d_scale,.5)); r.details=1
	remettre(); await lent(50.0,0); ok("résolution déjà au plus bas : seulement les détails",w.visible and not "Résolution" in w._texte.text and "Détails" in w._texte.text); bouton("Oui").pressed.emit(); ok("oui : Base, et la résolution reste Très basse",r.details==0 and r.resolution==-1)
	remettre(); await lent(50.0,0); ok("plus rien à baisser : pas de question",not w.visible); r.details=4; r.resolution=2; remettre(); await lent(50.0,0); bouton("Oui").pressed.emit(); ok("détails « au choix » : seule la résolution baisse",r.details==4 and r.resolution==1); r.details=3
	remettre(); b.chrono.etat=ChronoRoute.Etat.COURSE; await lent(50.0,0); ok("pendant le chrono : elle attend",not w.visible); b.chrono.etat=ChronoRoute.Etat.ATTENTE; await process_frame; await process_frame; ok("après le chrono : elle arrive",w.visible); w.fermer()
	remettre(); r.avertir=false; await lent(50.0,2); ok("réglage sur Non : jamais",not w.visible); r.avertir=true
	remettre(); b.chutes.compter(); b.chutes.compter(); b.chutes.compter(); ok("la fenêtre des chutes marche toujours",b.chutes.fenetre.visible and paused and b.fenetre_ouverte()==b.chutes.fenetre); b.chutes.fenetre.fermer(); ok("et se ferme",not paused)
	remettre(); await lent(50.0,1); b.menus.mettre_en_pause(false); w.fermer()
	var p=PageReglages.new(); root.add_child(p); await att(.1); p._graphismes(); p._montrer(); var l=p.lignes["Avertir si ça ralentit"]; ok("le réglage est dans la page : "+l._valeur.text,l._valeur.text=="Oui"); print("FIN"); quit()
