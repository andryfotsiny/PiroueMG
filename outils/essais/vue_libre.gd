extends SceneTree
# Vue libre sur la RN7 : on roule et on tourne la caméra en même temps. IMAGES=1 (avec une fenêtre) : photos.
var b; var m; var c; var T; var photos=OS.get_environment("IMAGES")=="1"
func _initialize(): var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func att(s): await create_timer(s).timeout
func doigt(i,pos,bas=true,glisse=false):
	var e=InputEventScreenDrag.new() if glisse else InputEventScreenTouch.new(); e.index=i; e.position=pos
	if not glisse: e.pressed=bas
	root.push_input(e,true); await process_frame
func sur(nom,x=.5,y=.5): var r=T.rectangle(nom); return r.position+r.size*Vector2(x,y)
func img(n): if photos: await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_environment("ESSAIS")+"/"+n+".jpg",.9)
func suite():
	b=current_scene; m=b.moto; c=b.camera; T=b.boutons; b.chutes.deja_propose=true; var toutes=T._rectangles().keys(); var L=root.get_visible_rect().size
	var p=b.route.points[1000]; var v=b.route.points[1003]-p; m.placer(p,atan2(-v.x,-v.z)); m.aide=true; b.moteur.demarrer(); await att(1.2); if photos: OS.delay_msec(3000); await att(.3)
	await doigt(0,sur("gaz",.5,.95)); await att(1.5); var k0=m.vitesse; await doigt(1,sur("libre")); await doigt(1,Vector2.ZERO,false); await att(.1)
	ok("vue libre ouverte, le gaz reste tenu",c.libre and Input.is_action_pressed("gaz")); ok("il reste la direction, le gaz, les freins et ARRIÈRE",T._rectangles().keys().size()==5 and T._rectangles().has("recul") and T.is_visible_in_tree() and not b.compteur.visible)
	await att(1.0); ok("elle accélère encore : %.0f puis %.0f km/h"%[k0*3.6,m.vitesse*3.6],m.vitesse>k0+1 and not m.frein); await img("l1")
	var g0=c._tour; var mil=Vector2(L.x*.5,L.y*.45); await doigt(2,mil); await doigt(2,mil+Vector2(-L.y*.35,20),true,true); ok("un autre doigt tourne la caméra en roulant",absf(c._tour-g0)>.8 and Input.is_action_pressed("gaz")); await att(.2); await img("l2")
	g0=c._tour; await doigt(0,sur("gaz",.5,.6),true,true); ok("le doigt du gaz ne la tourne pas",c._tour==g0)
	await doigt(2,sur("frein_avant"),true,true); ok("le doigt de la caméra passe sur le frein : rien",not Input.is_action_pressed("frein_avant")); await doigt(2,mil,false)
	await doigt(0,Vector2.ZERO,false); await doigt(3,sur("volant",.2)); await att(.5); ok("la direction marche",m.direction>.3 and m.inclinaison>.05); await doigt(3,Vector2.ZERO,false); await att(.8)
	var ecart=func(): return wrapf(atan2(c.position.x-m.position.x,c.position.z-m.position.z)-m.cap,-PI,PI)
	var a0=ecart.call(); m.cap+=1.0; await att(2.0); ok("la caméra tourne avec le scooter",absf(wrapf(ecart.call()-a0,-PI,PI))<.12)
	m.placer(p,atan2(-v.x,-v.z)); m.vitesse=14; await att(1.0); ok("sans toucher : elle roule en roue libre, sans freiner",m.vitesse>10 and not m.frein); var k1=m.vitesse; await doigt(0,sur("frein_avant")); await att(1.0); ok("le frein marche",m.vitesse<k1-3); await doigt(0,Vector2.ZERO,false)
	m.vitesse=0; b.moteur.couper(); await att(.2); ok("moteur coupé : DÉMARRER revient",T._rectangles().has("moteur")); await doigt(0,sur("moteur")); await doigt(0,Vector2.ZERO,false); await att(1.2); ok("il démarre, la touche repart",b.moteur.allume and not T._rectangles().has("moteur") and c.libre)
	await doigt(0,sur("recul")); await att(1.5); ok("ARRIÈRE marche en vue libre : %.1f km/h"%(m.vitesse*3.6),m.vitesse<-.1 and c.libre); await img("l4"); await doigt(0,Vector2.ZERO,false); await att(.5)
	# le paysage
	b.vue.ecran._paysage.button_pressed=true; b.vue.ecran._paysage.pressed.emit(); m.vitesse=10; await att(.3); ok("paysage en roulant",c.paysage and m.vitesse>5); await img("l3")
	# jamais sous le sol
	b.vue.ecran._paysage.button_pressed=false; b.vue.ecran._paysage.pressed.emit(); c._montee=-.5; await att(.2); ok("jamais sous la route",c.position.y>b.rn7.hauteur(c.position)+.15)
	b.vue.regarder_librement(false); await att(.1); ok("fermer : toutes les touches reviennent",T._rectangles().keys()==toutes and b.compteur.visible and T.get_parent()==b.compteur and T.is_visible_in_tree() and not T.garder_le_doigt)
	b.vue.regarder_librement(true); m.aide=false; m.vitesse=16; m.inclinaison=.3; m.tomber(); await att(.2); ok("chute en vue libre : on voit la chute",not c.libre and c.pilote_tombe.is_valid() and T._rectangles().keys()==["pause"]); b.moteur.demarrer(); await att(1.0); T.appui.emit("relever"); await att(.1); T.appui.emit("relever"); await att(.2); ok("puis on se relève",not m.a_terre and T._rectangles().keys()==toutes)
	# les trois distances, à fond avec le freinage
	for o in 3: c.distance_choisie=o; m.placer(p,atan2(-v.x,-v.z)); m.vitesse=16; c.suivre(m,1.0); await att(.3); print("distance %d : %.1f m"%[o,Vector2(c.position.x-m.position.x,c.position.z-m.position.z).length()]); await img("d%d"%o)
	c.distance_choisie=0; m.placer(p,atan2(-v.x,-v.z)); m.aide=true; m.vitesse=29; c.suivre(m,1.0); await att(.2); Input.action_press("frein_avant"); Input.action_press("frein_arriere"); await att(.55); var d=c.position.distance_to(m.position+Vector3(0,1.1,0)); await img("d_frein"); ok("proche, freinage à fond : encore à %.1f m de lui"%d,d>1.5); quit()
