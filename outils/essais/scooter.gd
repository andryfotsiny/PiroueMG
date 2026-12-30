extends SceneTree
# roues, bras et compteur du scooter
func _initialize():
	var b=load("res://modes/balade/balade.tscn").instantiate(); root.add_child(b)
	await create_timer(.4).timeout
	var v=b.moto.get_node("Visuel"); var r=v._roues[0]; var d=v._direction
	var a0=r.basis.y; Input.action_press("gaz"); await create_timer(.25).timeout; var a1=r.basis.y
	print("OK   " if a1.z<a0.z-.001 else "ECHEC ","la roue tourne vers l'avant")
	await create_timer(1.0).timeout
	print("OK   " if v._chiffres.text==str(roundi(b.moto.vitesse*3.6)) and v._chiffres.text!="0" else "ECHEC ","compteur ",v._chiffres.text)
	Input.action_release("gaz"); v.tourner_guidon(.5); var pire=0.0
	for i in 2:
		var x=-1.0 if i==0 else 1.0
		var main=d.transform*(Vector3(x*.30,1.02,-.35)-Vector3(0,1.01,-.36))
		var bout=v._avant_bras[i].transform*Vector3(0,0,-Vector3(.27,1.08,-.06).distance_to(Vector3(.30,1.02,-.35)))
		pire=max(pire,main.distance_to(bout))
	print("OK   " if pire<.002 else "ECHEC ","les bras tiennent le guidon"); quit()
