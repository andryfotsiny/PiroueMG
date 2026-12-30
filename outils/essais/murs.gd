extends SceneTree
# gaz puis marche arriere, 24 directions, 3 departs : la moto doit rester dans la cour
var b; var i:=int(OS.get_environment("PART"))*24-1; var fin:=i+25; var t:=99.0; var D=[Vector3(-6.6,0,-3.3),Vector3(1.1,0,-6.2),Vector3(7.9,0,-4.2)]
func _initialize():
	if OS.get_environment("LIBRE")=="1":      # sans limiteur, avec le moteur le plus fort
		ReglagesJoueur.actuels().commencer_essai(["piston_63","culasse_sport","papillon_large","boitier_libre","variateur_sport"] as Array[String],"")
	b=load("res://modes/balade/balade.tscn").instantiate(); root.add_child(b)
func _physics_process(dt):
	t+=dt
	if t>(5.0 if i<72 else 12.0):
		if i>=0: print("%d %.2f %.2f"%[i,b.moto.position.x,-b.moto.position.z])
		i+=1; t=0.0; b.moteur.demarrer()
		if i>=fin: return true
		b.moto.position=D[(i%72)/24]; b.moto.cap=TAU*(i%24)/24.0; b.moto.vitesse=0.0
		Input.action_release("gaz"); Input.action_release("recul"); Input.action_press("gaz" if i<72 else "recul")
	return false
