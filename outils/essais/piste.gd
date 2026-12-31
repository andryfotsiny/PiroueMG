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
	print("arrêt %.0f m après la ligne"%(-m.position.z-500)); ok("la place pour freiner suffit",-m.position.z<575); Input.action_release("frein_avant"); Input.action_release("frein_arriere")
	# le mur du fond : elle prend de la vitesse, le touche, tombe, puis repart de la ligne
	Input.action_press("gaz",1.0); var fond=0.0; var chute=false; t=0.0
	while not chute and t<15: await physics_frame; t+=1.0/60; fond=minf(fond,m.position.z); chute=m.a_terre
	var parcouru=m.distance; var choc=m.dernier_choc.duplicate(); Input.action_release("gaz"); await img("piste3.png")
	print("mur du fond touché à %.0f km/h"%(choc.get("vers",0.0)*3.6)); ok("le mur du fond fait tomber, sans être traversé",chute and fond>-600 and fond<-595)
	t=0.0
	while m.a_terre and t<10: await physics_frame; t+=1.0/60
	ok("après la chute : debout sur la ligne",not m.a_terre and m.vitesse==0.0 and absf(m.position.z)<5)
	b._garder_distance(); ok("kilomètres comptés",r.distance_piece("piston_63")>=parcouru-1 and r.distance_piece("piston_63")<parcouru+30 and parcouru>590)
	var pays=b.get_children().filter(func(x): return x is Paysage3D)[0]; var dans_route=0; var dessins=0; var ombres=0; var total=0
	for d in pays.find_children("*","GeometryInstance3D",true,false):
		dessins+=1; ombres+=int(d.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if d is MultiMeshInstance3D:
			for i in d.multimesh.instance_count:
				total+=1; var x=d.position.x+d.multimesh.get_instance_transform(i).origin.x; dans_route+=int(absf(x)<b._mesures.largeur/2.0+1.5)
	print("paysage : ",dessins," dessins, ",total," plantes et maisons"); ok("rien ne pousse sur la route",DisplayServer.get_name()=="headless" or dans_route==0); ok("aucune ombre portée par le paysage",ombres==0 and dessins<150)
	var tir=PhysicsRayQueryParameters3D.create(Vector3(pays._maisons[0].x-15,1,pays._maisons[0].y),Vector3(pays._maisons[0].x+15,1,pays._maisons[0].y)); ok("les maisons arrêtent la moto",pays._maisons.size()>=20 and not b.get_world_3d().direct_space_state.intersect_ray(tir).is_empty())
	b._changer_longueur(); await att(.3); ok("300 m : piste refaite, moto au départ",r.longueur_piste==300 and b.piste.fin()==400 and m.position.z>.6 and b.route.points.size()<210 and b.terrain.get_parent()==b)
	b._changer_longueur(); await att(.3); ok("retour à 500 m",b.piste.fin()==600); var n=0
	for x in b.piste.find_children("*","GeometryInstance3D",true,false): n+=1
	print("dessins de la piste : ",n); ok("peu de dessins",n<=16)
	quit()
