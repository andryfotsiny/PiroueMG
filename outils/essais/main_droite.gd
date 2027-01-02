extends SceneTree
# La main droite ne doit pas sauter avec le gaz. Plein gaz par petits coups, puis le doigt qui tremble. On mesure le plus grand saut du poignet par image.
var b
func _initialize(): var R=ReglagesJoueur.actuels(); R.volume=0.0; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func rouler(gaz:Callable):
	var p=b.visuel.pilote; var avant={}; var pire={"_l":0.0,"_r":0.0}
	for i in 240:
		var g:float=gaz.call(i)
		if g>0: Input.action_press("gaz",g)
		else: Input.action_release("gaz")
		await process_frame
		for c in ["_l","_r"]:
			var q:Quaternion=p._membres.membres["bras"+c].tour.get_rotation_quaternion()
			if i>60: pire[c]=maxf(pire[c],rad_to_deg(avant[c].angle_to(q)))
			avant[c]=q
	Input.action_release("gaz"); return pire
func suite():
	b=current_scene; b.chutes.deja_propose=true; b.moteur.demarrer(); b.moto.vitesse=14.0
	var x=await rouler(func(i): return 1.0 if i%20<10 else 0.0); print("coups de gaz : main droite %.1f°, gauche %.1f° par image"%[x["_r"],x["_l"]]); ok("coups de gaz : la main reste calme",x["_r"]<3.5)
	x=await rouler(func(i): return .6+.05*sin(i*2.1)); print("doigt qui tremble : main droite %.2f°"%x["_r"]); ok("doigt qui tremble : la main ne bouge pas",x["_r"]<.4); quit()
