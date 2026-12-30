extends SceneTree
# La piste d'essai : menu, départ, 500 m plein gaz, bornes, mur du fond, 300 m, kilomètres des pièces
var S := OS.get_environment("ESSAIS") + "/"
func _initialize():
	var r=ReglagesJoueur.actuels(); r.volume=0.0; r.commencer_essai(["piston_63","boitier_libre"] as Array[String],"")
	change_scene_to_file("res://modes/course/course.tscn"); create_timer(1.0).timeout.connect(suite)
func att(s): await create_timer(s).timeout
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n):
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func suite():
	var b=current_scene; var m=b.moto; var r=ReglagesJoueur.actuels()
	ok("départ derrière la ligne, voie de droite",m.position.z>.6 and m.position.z<1.2 and absf(m.position.x-1.75)<.01 and m.vitesse==0 and b._choix.visible)
	ok("vraie vitesse du scooter, avec les pièces",m.reglages.vitesse_max>27 and not m.reglages.vitesse_bridee); await img("piste1.png")
	b.moteur.demarrer(); await att(1.2); Input.action_press("gaz",1.0); var t=0.0; var vm=0.0; var bas=0.0; var vu=false
	while m.position.z>-500 and t<60: await physics_frame; t+=1.0/60; vm=maxf(vm,m.vitesse); bas=maxf(bas,absf(m.position.y)); vu=vu or b._choix.visible and m.vitesse>1
	print("500 m en %.1f s, pointe %.0f km/h"%[t,vm*3.6]); ok("500 m tout droit",t>20 and t<35 and absf(m.position.x-1.75)<.05 and bas<.01 and vm*3.6>85); ok("choix de longueur caché en roulant",not vu); await img("piste2.png")
	Input.action_release("gaz"); Input.action_press("frein_avant"); Input.action_press("frein_arriere")
	while m.vitesse>0: await physics_frame
	print("arrêt %.0f m après la ligne"%(-m.position.z-500)); ok("la place pour freiner suffit",-m.position.z<560); Input.action_release("frein_avant"); Input.action_release("frein_arriere")
	Input.action_press("gaz",1.0); await att(9.0); Input.action_release("gaz"); ok("le mur du fond arrête la moto",m.position.z>-600 and m.position.z<-595 and m.vitesse<.5); await img("piste3.png")
	b._garder_distance(); ok("kilomètres comptés",absf(r.distance_piece("piston_63")-m.distance)<1 and m.distance>590)
	b._changer_longueur(); await att(.3); ok("300 m : piste refaite, moto au départ",r.longueur_piste==300 and b.piste.fin()==400 and m.position.z>.6 and b.route.points.size()<210 and b.terrain.get_parent()==b)
	b._changer_longueur(); await att(.3); ok("retour à 500 m",b.piste.fin()==600); var n=0
	for x in b.piste.find_children("*","GeometryInstance3D",true,false): n+=1
	print("dessins de la piste : ",n); ok("peu de dessins",n<=16)
	quit()
