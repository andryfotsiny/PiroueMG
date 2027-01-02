extends SceneTree
# vrais appuis : VUE, GAZ + virage, pause, bouton « Revenir au départ »
var b; var t:=0.0; var e:=0; var p0; var S := OS.get_environment("ESSAIS") + "/"
func _initialize():
	root.unfocusable=true; root.mouse_passthrough=true          # le vrai clavier et la vraie souris ne touchent pas l'essai
	b=load("res://modes/balade/balade.tscn").instantiate(); root.add_child(b)
	create_timer(0.5,true).timeout.connect(suite)
func doigt(i,nom,on):
	var ev=InputEventScreenTouch.new(); ev.index=i; ev.pressed=on; ev.position=b.boutons._rectangles()[nom].get_center(); b.boutons._input(ev)
func pose(i,nom,on,px,py):          # doigt a un endroit precis du rectangle (0..1)
	var R=b.boutons._rectangles()[nom]; var ev=InputEventScreenTouch.new(); ev.index=i; ev.pressed=on; ev.position=R.position+R.size*Vector2(px,py); b.boutons._input(ev)
func glisse(i,nom,px,py):
	var R=b.boutons._rectangles()[nom]; var ev=InputEventScreenDrag.new(); ev.index=i; ev.position=R.position+R.size*Vector2(px,py); b.boutons._input(ev)
func geste(i,on,p,drag=false):       # vue libre : passe par toute la chaine du jeu
	var ev=InputEventScreenDrag.new() if drag else InputEventScreenTouch.new()
	ev.index=i; ev.position=p
	if not drag: ev.pressed=on
	root.push_input(ev)
func img(n): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func att(s):          # le temps, plus deux images : un PC charge ne perd plus un appui
	await create_timer(s,true).timeout
	for i in 2: await process_frame
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func touche(k):
	for on in [true,false]:
		var ev=InputEventKey.new(); ev.keycode=k; ev.physical_keycode=k; ev.pressed=on; Input.parse_input_event(ev); await att(.05)
func suite():
	var dep=b.moto.position
	ok("moteur eteint au debut",not b.moteur.allume); pose(0,"gaz",true,.5,.95); await att(.4); ok("sans moteur, pas de depart",b.moto.vitesse==0.0); await img("v0.png"); pose(0,"gaz",false,.5,.5)
	doigt(0,"moteur",true); await att(.1); doigt(0,"moteur",false); await att(.8); ok("bouton DEMARRER",b.moteur.allume and b.boutons.moteur_tourne)
	doigt(0,"vue",true); await att(.1); doigt(0,"vue",false); await att(.1)
	ok("vue guidon",b.camera.guidon)
	pose(0,"gaz",true,.5,.95); await att(.8); pose(1,"volant",true,.1,.5); await att(.35); await img("v1.png")
	ok("roule",b.moto.vitesse>1.0); ok("distance compte",b.moto.distance>0.5); print("distance ",b.compteur._distance.text)
	doigt(2,"pause",true); await att(.2); await img("v2.png")
	ok("pause",paused and b.menus.pause.visible); ok("boutons laches",not Input.is_action_pressed("gaz") and b.boutons.doigts.is_empty())
	p0=b.moto.position; await att(.6); ok("moto immobile en pause",p0==b.moto.position)
	var bt=b.menus.pause.find_children("*","Button",true,false)
	for clic in [0]:
		var ev=InputEventMouseButton.new(); ev.button_index=1; ev.pressed=true; ev.position=bt[0].get_global_rect().get_center(); ev.global_position=ev.position; root.push_input(ev)
		await att(.05); ev=ev.duplicate(); ev.pressed=false; root.push_input(ev); await att(.2)
	ok("reprendre au clic",not paused and not b.menus.pause.visible)
	b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour telephone = pause",paused)
	bt[1].pressed.emit(); await att(.2)
	await img("v2b.png"); ok("retour au depart",b.moto.position.distance_to(dep)<0.05 and b.moto.distance<0.1 and not paused)
	doigt(0,"vue",true); await att(.1); doigt(0,"vue",false); await att(.3); ok("vue arriere",not b.camera.guidon); await img("v3.png")
	for i in 2:
		await touche(KEY_P); await att(.15); ok("touche P : "+("pause" if i==0 else "reprise"),paused==(i==0))
	await touche(KEY_V); await att(.15); ok("touche V",b.camera.guidon)
	await touche(KEY_V); await att(.1); b.placer_au_depart()
	# gaz progressif : un peu, puis a fond
	pose(0,"gaz",true,.5,.1); await att(.1); ok("gaz en haut = rien",b.moto.gaz==0.0)
	glisse(0,"gaz",.5,.40); await att(.3); var g1=b.moto.gaz; var v0=b.moto.vitesse; await att(.3); var a1=b.moto.vitesse-v0
	await img("v4.png"); b.placer_au_depart()
	glisse(0,"gaz",.5,2.0); await att(.3); var g2=b.moto.gaz; v0=b.moto.vitesse; await att(.3); var a2=b.moto.vitesse-v0
	ok("gaz %.2f puis %.2f : accelere %.2f puis %.2f"%[g1,g2,a1,a2],g1>.1 and g1<.5 and g2==1.0 and a2>a1*1.8)
	pose(0,"gaz",false,.5,.5); await att(.1); ok("gaz lache = 0",b.moto.gaz==0.0); b.placer_au_depart()
	# volant progressif, et le doigt peut deborder
	pose(1,"volant",true,.5,.5); await att(.05); ok("volant au milieu = tout droit",b.moto.direction==0.0)
	glisse(1,"volant",.35,.5); await att(.05); var d1=b.moto.direction; glisse(1,"volant",-.3,-1.0); await att(.05); var d2=b.moto.direction
	glisse(1,"volant",.65,.5); await att(.05); ok("volant %.2f %.2f %.2f"%[d1,d2,b.moto.direction],d1>0 and d1<.6 and d2==1.0 and is_equal_approx(b.moto.direction,-d1))
	pose(1,"volant",false,.5,.5); await att(.05); ok("volant lache = tout droit",b.moto.direction==0.0)
	# gyroscope : capteur simule
	var r=ReglagesJoueur.actuels(); Input.set_gravity(Vector3(4.0,-8.9,0)); await att(.05); ok("gyroscope eteint",b.moto.direction==0.0)
	r.gyroscope=true; await att(.05); var gd=b.moto.direction; await img("v5.png"); Input.set_gravity(Vector3(-1.5,-6,-7.5)); await att(.05); var gg=b.moto.direction
	ok("gyroscope droite %.2f, gauche %.2f"%[gd,gg],gd<-.5 and gg>.1 and gg<.6)
	ok("gyroscope : pas de volant à l'écran",not b.boutons._rectangles().has("volant")); Input.action_press("droite"); await att(.05); ok("une commande passe avant le gyroscope",b.moto.direction<-.5); Input.action_release("droite")
	Input.set_gravity(Vector3(0,-9.8,0)); await att(.05); ok("telephone droit = tout droit",b.moto.direction==0.0); r.gyroscope=false
	# vue libre
	pose(0,"gaz",true,.5,.95); await att(.7); doigt(2,"libre",true); await att(.1)
	ok("vue libre",b.camera.libre and b.vue.ecran.visible and not b.compteur.visible); await att(1.2); ok("elle roule encore, sans freiner toute seule",b.moto.vitesse>0.0 and not b.moto.frein); pose(0,"gaz",false,.5,.5)
	b.moto.placer(Vector3(-6.5,0,-2.6),2.6); b.camera.commencer_libre(b.moto); await att(.1)
	var c0=b.camera.position; geste(0,true,Vector2(700,400)); geste(0,true,Vector2(500,380),true); await att(.1); await img("w1.png")
	ok("un doigt tourne la camera",c0.distance_to(b.camera.position)>.8)
	geste(0,true,Vector2(200,380),true); await att(.1); await img("w2.png")
	geste(0,true,Vector2(200,640),true); await att(.1); await img("w3.png"); ok("vue de haut",b.camera.position.y>2.5)
	geste(1,true,Vector2(400,640)); var l0=b.camera._loin; geste(1,true,Vector2(600,640),true); await att(.05); ok("deux doigts rapprochent",b.camera._loin<l0*.6)
	geste(1,false,Vector2(600,640)); geste(0,true,Vector2(200,-2000),true); await att(.05); ok("jamais sous le sol",b.camera.position.y>.15); geste(0,false,Vector2.ZERO)
	b.vue.ecran._paysage.button_pressed=true; b.vue.ecran._paysage.pressed.emit(); await att(.1); ok("paysage",b.camera.paysage)
	geste(0,true,Vector2(300,300)); geste(0,true,Vector2(700,380),true); await att(.1); await img("w4.png"); geste(0,false,Vector2.ZERO)
	b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.3); ok("retour telephone = fin de la vue libre",not b.camera.libre and not paused and b.compteur.visible)
	pose(0,"gaz",true,.5,.95); await att(.6); ok("on repart",b.moto.vitesse>.2); pose(0,"gaz",false,.5,.5)
	# options depuis la pause
	b.menus.mettre_en_pause(true); b.menus.pause.ouvrir_options.emit(); await att(.3); await img("w5.png"); ok("options dans la pause",is_instance_valid(b.menus.pause._options))
	b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("retour ferme les options",paused and not is_instance_valid(b.menus.pause._options))
	await att(.3); b.menus._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); await att(.1); ok("puis reprend",not paused)
	quit()
