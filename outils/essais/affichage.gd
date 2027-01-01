extends SceneTree
# L'affichage en roulant : cadran, carte complète, carte ronde, bloc du chrono, réglages. PARTIE=1 : RN7, 2 : piste. IMAGES avec une fenêtre.
var S:=OS.get_environment("ESSAIS")+"/"; var b; var m; var R; var C
func _initialize(): root.unfocusable=true; R=ReglagesJoueur.actuels(); R.volume=0.0; change_scene_to_file("res://modes/course/course.tscn" if OS.get_environment("PARTIE")=="2" else "res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func pas(n): for i in n: await physics_frame
func img(n):
	if DisplayServer.get_name()!="headless": await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n+".png")
# sans fenêtre, l'écran est carré : la place du cadran se vérifie seulement avec une fenêtre
func libre(): var c=Rect2(C.cadran.position,Cadran.TAILLE); return DisplayServer.get_name()=="headless" or Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(c) and not b.boutons.rectangles().any(func(t): return t.intersects(c))
func aller(i,v): var d=b.route.points[i+4]-b.route.points[i]; m.placer(b.route.points[i],atan2(-d.x,-d.z)); b._indice_route=i; m.vitesse=v; b.camera.suivre(m,1.0)
func suite():
	b=current_scene; m=b.moto; C=b.compteur; b._deja_propose=true; b.moteur.demarrer(); b.pilote=PiloteAuto.new()
	print("écran ",root.get_visible_rect().size," cadran ",C.cadran.position); ok("le cadran ne cache aucune touche",libre())
	for g in [false,true]: for t in 3: R.gaucher=g; R.taille_boutons=t; b._placer_cadran(); ok("cadran libre : gaz à %s, touches %d"%["gauche" if g else "droite",t],libre())
	R.gaucher=true; R.taille_boutons=1; b._placer_cadran(); b.boutons.queue_redraw(); await img("gauche"); R.gaucher=false; b._placer_cadran(); b.boutons.queue_redraw()
	if OS.get_environment("PARTIE")=="2":
		await img("p1"); m.vitesse=20.0; await pas(360); ok("piste : la barre avance",b._carte.visible and absf(b._carte.metres-(b.route.points[0].z-m.position.z))<2.0 and b._carte.metres>50); await img("p2"); quit(); return
	var D=b.rn7.depart; aller(D+1124,15.0); await pas(200); ok("balade : carte complète, au bon endroit",b._carte.visible and not b._carte_ronde.visible and absf(b._carte.metres-b._metres_faits())<12.0 and b._carte.metres>3372)
	ok("vitesse juste",C.cadran.vitesse.text==str(roundi(m.vitesse*3.6))); ok("tours justes",absf(C.cadran.tours-b.moteur.tours)<60); await img("a1")
	b._sur_appui("feux"); await create_timer(.4).timeout; ok("FEUX s'allume",C.cadran.feux)
	var F=b.visuel.feux; ok("code : phare devant, rien derrière",F.force("ampoule")==.7 and F.force("feu")==0.0 and F.force("feu_stop")==0.0)
	b._sur_appui("feux"); await create_timer(.3).timeout; ok("deuxième appui : plein phare",F.force("ampoule")==1.0 and b.boutons.plein_phare)
	b._sur_appui("feux"); await create_timer(.3).timeout; ok("troisième : éteint",F.force("ampoule")==0.0 and not C.cadran.feux)
	b.pilote=null; Input.action_press("frein_arriere"); await create_timer(.3).timeout; ok("on freine : le feu arrière s'allume seul",F.force("feu_stop")==1.0); Input.action_release("frein_arriere"); await create_timer(.3).timeout; ok("on lâche : il s'éteint",F.force("feu_stop")==0.0)
	m.vitesse=12.0; await pas(3); m.tomber(); await pas(30); ok("la chute coupe le moteur",not b.moteur.allume); b._finir_chute(); await pas(5); ok("relevé : le moteur est déjà en marche",b.moteur.allume and not m.a_terre)
	var T=b.boutons; var toutes=T._rectangles().size(); R.gyroscope=true; ok("gyroscope : pas de volant",not T._rectangles().has("volant") and T._rectangles().size()==toutes-1); R.gyroscope=false; ok("volant : il revient",T._rectangles().has("volant"))
	R.touches_cachees.assign(["klaxon","boule"]); ok("deux touches cachées",T._rectangles().size()==toutes-2 and T.touche_sous(T.size*.5)==""); R.transparence_boutons=1.0; b._appliquer_ecran(); ok("transparence",absf(T.modulate.a-.15)<.01)
	var P=PlacerTouches.new(); root.add_child(P); P.touches.choisie="gaz"; P._cacher(); ok("le gaz ne se cache pas",not R.touches_cachees.has("gaz")); P.touches.choisie="vue"; P._cacher(); ok("cacher",R.touches_cachees.has("vue")); P._cacher(); ok("montrer",not R.touches_cachees.has("vue")); P._remettre(); ok("tout remettre",R.touches_cachees.is_empty()); P.fermer(); R.transparence_boutons=0.0; b._appliquer_ecran()
	b.moteur.couper(); b.moteur.allume=false; R.touches_cachees.assign(["moteur"]); b._appliquer_ecran(); ok("touche moteur cachée : il démarre seul",b.moteur.allume); R.touches_cachees.clear(); b.pilote=PiloteAuto.new()
	b._lancer_chrono(); await pas(5); ok("chrono : carte ronde et bloc",b._carte_ronde.visible and not b._carte.visible and b._bloc.visible); await img("a2")
	R.records_rn7[1]={"temps":300.0,"passages":[60.0,120.0,180.0,240.0,300.0]}; b.chrono.passages.assign([61.0,119.0]); b.chrono.etat=ChronoRoute.Etat.COURSE; b.chrono.temps=178.0
	aller(D+990,16.0); b.chrono._metres=b._metres_faits(); await pas(200); ok("kilomètre 3 passé, le 4 arrive",b._bloc.passage.text!="" and C._nom_borne.text=="KILOMÈTRE 4" and absf(C._borne.text.to_int()-(4000-b._metres_faits()))<3); print("   ",b._bloc.passage.text," ",C._borne.text); await img("a3")
	for q in [["a4",150],["a5",700],["a6",1400],["a7",1560]]: aller(D+q[1],22.0); b.chrono._metres=b._metres_faits(); b.chrono.coupe=false; await pas(90); await img(q[0])
	ok("dernier kilomètre : ARRIVÉE",C._nom_borne.text=="ARRIVÉE")
	# la borne est dessinée là où la route passe : même calcul dans le dessin et ici
	ok("le scooter est au bas de la carte",absf(CarteRonde.projeter(Vector2.ZERO,Vector2.UP).x)<.01 and CarteRonde.projeter(Vector2(0,-300),Vector2.UP).y<CarteRonde.projeter(Vector2.ZERO,Vector2.UP).y and CarteRonde.projeter(Vector2(50,-100),Vector2.UP).x>0)
	b._placer_au_depart(); await pas(5)
	for q in [[1,true,false],[2,false,true],[3,false,false]]: R.carte=q[0]; b._appliquer_ecran(); await pas(3); ok("réglage carte %d"%q[0],b._carte.visible==q[1] and b._carte_ronde.visible==q[2] and (C._nature.text=="")==q[1])
	b._lancer_chrono(); await pas(3); await img("a8"); R.montrer_images=false; b._appliquer_ecran(); ok("images/s cachées",not C._images.visible); quit()
