extends SceneTree
# Écran 120 Hz, 60 calculs par seconde (à lancer avec --fixed-fps 120) : tout avance à chaque image, sans saut.
var b; var m; var v; var c; var R; var tete:=Vector3.ZERO; var os:=0.0
func _initialize():
	ReglagesJoueur.actuels().volume=0.0; ReglagesJoueur.actuels().niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,x): print("OK   " if x else "ECHEC ",n)
func images(n): for i in n: await process_frame
func dessin(n): return n.get_global_transform_interpolated()
# lit une valeur à chaque image ; rend la moyenne, le pire, et combien d'images n'ont pas bougé
func suivre(n,lire):
	var avant=lire.call(); var L=[]; var somme=0.0
	for i in n:
		await process_frame; var x=lire.call(); var d=x.distance_to(avant) if x is Vector3 else absf(x-avant); L.append(d); somme+=d; avant=x
	var moyenne=somme/n; return {"moyenne":moyenne,"pire":L.max(),"nulles":L.filter(func(d): return d<moyenne*.05).size(),"sur":n}
func dire(nom,x,unite,k): print("%s : %.2f %s par image, pire %.2f, sans bouger %d sur %d"%[nom,x.moyenne*k,unite,x.pire*k,x.nulles,x.sur])
func suite():
	b=current_scene; m=b.moto; v=b.visuel; c=b.camera; R=b.rn7; b._deja_propose=true; b.moteur.demarrer()
	ok("60 calculs, lissage allumé",Engine.physics_ticks_per_second==60 and physics_interpolation)
	# tout droit, lancé
	b.pilote=PiloteAuto.new(); await images(700)
	var x=await suivre(120,func(): return dessin(m).origin); dire("moto",x,"mm",1000); ok("la moto avance à chaque image, sans saut",x.nulles==0 and x.pire<x.moyenne*1.1)
	x=await suivre(120,func(): return dessin(v._roues[0]).origin); dire("roue",x,"mm",1000); ok("le dessin aussi",x.nulles==0 and x.pire<x.moyenne*1.1)
	x=await suivre(120,func(): return c.global_position); dire("caméra derrière",x,"mm",1000); ok("la caméra aussi",x.nulles==0 and x.pire<x.moyenne*1.2)
	x=await suivre(120,func(): return c.global_position.distance_to(dessin(v).origin)); dire("entre les deux",x,"mm",1000); ok("le scooter ne tremble pas devant la caméra",x.pire<.006)
	while not c.guidon: b._changer_de_vue()
	await images(5); x=await suivre(120,func(): return c.global_position); dire("vue guidon",x,"mm",1000); ok("la vue guidon aussi",x.nulles==0 and x.pire<x.moyenne*1.2)
	while c.guidon: b._changer_de_vue()
	# la moto se couche : penché et guidon, pendant que ça change
	b.pilote=null; Input.action_press("gaz"); Input.action_press("gauche",.6); await images(6); x=await suivre(24,func(): return v.rotation.z); dire("penché",x,"degrés",rad_to_deg(1)); ok("elle penche à chaque image",x.nulles==0 and x.moyenne>deg_to_rad(.05))
	Input.action_release("gauche"); Input.action_press("droite",.6); await images(4); x=await suivre(16,func(): return v.pilote.braquage); dire("guidon",x,"degrés",rad_to_deg(1)); ok("le guidon tourne à chaque image",x.nulles<=1 and x.moyenne>0.0)
	Input.action_release("droite"); Input.action_release("gaz"); ok("les mains tiennent le guidon",maxf(v.pilote.ecart("bras_l"),v.pilote.ecart("bras_r"))<.03)
	# replacée loin : pas de glissade depuis l'ancienne place
	var i=R.arrivee-60; m.placer(b.route.points[i],m.cap); c.suivre(m,1.0); ok("replacée : la caméra y est tout de suite",c.global_position.distance_to(m.position)<8.0); await images(1); ok("et encore à l'image d'après",dessin(m).origin.distance_to(b.route.points[i])<.05)
	# par terre : le scooter, le pilote, une pièce cassée et la caméra avancent à chaque image, et restent près du calcul
	while c.guidon: b._changer_de_vue()
	m.placer(b.route.points[300],atan2(-(b.route.points[303]-b.route.points[300]).x,-(b.route.points[303]-b.route.points[300]).z)); m.vitesse=16; await images(6)
	var p0=dessin(v).origin; m.tomber(); var saut=0.0
	for k in 8: await images(1); var p1=dessin(v).origin; saut=maxf(saut,p1.distance_to(p0)); p0=p1
	print("début de chute : au plus %.0f mm entre deux images"%(saut*1000)); ok("pas de saut quand il tombe",saut<.30)
	var P=v.pilote; var morceau=v.get_node("../Casse")._jeter(v.dessin_de("Direction/RetroviseurGauche"),[] as Array[MeshInstance3D],.3,Vector3.ZERO,m.scooter_tombe.linear_velocity+Vector3.UP*3)
	await images(3); var L={"scooter":func(): return dessin(v)*MotoChoisie.fiche.milieu,"pilote":func(): return P._sk.global_transform*tete,"pièce":func(): return dessin(morceau).origin,"caméra":func(): return c.global_position,"tour":func(): return dessin(v).basis.x}
	P._sk.skeleton_updated.connect(func(): tete=P._sk.get_bone_global_pose(P._sk.find_bone("neck_01")).origin; os=maxf(os,(P._sk.global_transform*tete).distance_to(P.corps().places()["neck_01"].origin) if P.corps().actif() else 0.0)); await images(2)
	var avant={}; var X={}; var loin=0.0
	for n in L: avant[n]=L[n].call(); X[n]=[]
	for k in 60:
		await images(1)
		for n in L: var q=L[n].call(); X[n].append(q.distance_to(avant[n])); avant[n]=q
		loin=maxf(loin,dessin(v).origin.distance_to(m.scooter_tombe.global_position))
	for n in X:
		var somme=0.0; var zigzag=0.0; var nulles=0
		for d in X[n]: somme+=d
		for k in range(1,X[n].size()): zigzag+=absf(X[n][k]-X[n][k-1])
		for d in X[n]: nulles+=int(d<somme/60*.05)
		print("chute, %s : %.1f mm par image, %d images sans bouger, irrégulier à %.0f %%"%[n,somme/60*1000,nulles,zigzag/somme*100]); ok("chute, %s : avance à chaque image"%n,nulles<=3 and zigzag/somme<.35)
	print("le dessin est à %.0f mm du scooter calculé, la tête à %.0f mm"%[loin*1000,os*1000]); ok("le dessin reste près du calcul",loin<.35 and os<.40)
	# relevé : plus rien de la chute
	m.placer(b.route.points[300],m.cap); await images(3); ok("relevé : le scooter est droit, à sa place",dessin(v).origin.distance_to(dessin(m).origin)<.01 and absf(dessin(v).basis.x.y)<.08)
	quit()
