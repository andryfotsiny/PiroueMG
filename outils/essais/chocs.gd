extends SceneTree
# Étape C1 des chutes : murs de face, de biais, frôlement, poteau, débutant. Sans dessin.
var b; var m; var recu=[]
func _initialize(): var r=ReglagesJoueur.actuels(); r.ralenti=false; r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func bloc(taille,lieu):
	var c=StaticBody3D.new(); var f=CollisionShape3D.new(); var x=BoxShape3D.new(); x.size=taille; f.shape=x; c.add_child(f); root.add_child(c); c.position=lieu; return c
# lance vers le mur (face en z=-19,9), « a » degrés avec le mur ; rend ce qui se passe pendant 2 s
func lancer(a,k,aide=false):
	m.placer(Vector3(0,900,0),deg_to_rad(90-a)); m.aide=aide; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=0.0
	m.position=Vector3(0,900,-19.9)+Vector3(cos(deg_to_rad(a)),0,sin(deg_to_rad(a)))*3.0; m.vitesse=k/3.6; m.reset_physics_interpolation(); recu.clear(); await physics_frame
	var t=0
	while recu.is_empty() and t<200: m.vitesse=k/3.6; await physics_frame; t+=1
	var x={"tombe":false,"zmin":0.0,"recul":0.0}; var z0=m.position.z
	for i in 60: await physics_frame; x.zmin=minf(x.zmin,m.position.z); x.recul=maxf(x.recul,m.position.z-z0)
	x.tombe=m.a_terre; x.v=m.vitesse*3.6; x.cap=rad_to_deg(wrapf(m.cap-PI/2,-PI,PI)); x.choc=recu.duplicate(); x.ejecte=m.dernier_choc.get("ejecte",false); return x
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false)
	m.hauteur_du_sol=func(_l): return 900.0      # une fonction par ligne : la suite de la ligne irait dedans
	m.adherence_du_sol=func(_l): return 1.0
	m.choc.connect(func(v,e): recu.append([v*3.6,e]))
	var mur=bloc(Vector3(400,3,.2),Vector3(0,901.5,-20)); await physics_frame; var R={}; var traverse=false; var un=true
	for a in [90,45,15,5]:
		for k in [10,30,60,105]:
			var x=await lancer(a,k); R[[a,k]]=x; traverse=traverse or x.zmin<-19.9; un=un and x.choc.size()>=1
			print("angle %d°, %d km/h : %.0f km/h vers le mur, %s ; après 1 s %.0f km/h, cap %.0f°"%[a,k,x.choc[0][0] if x.choc else -1,"éjecté" if x.ejecte and x.tombe else "tombe" if x.tombe else "debout",x.v,-x.cap])
	ok("ne traverse jamais le mur",not traverse); ok("chaque choc est annoncé",un)
	ok("de face : 10 debout, 30, 60 et 105 par terre",not R[[90,10]].tombe and R[[90,30]].tombe and R[[90,60]].tombe and R[[90,105]].tombe); ok("de face : 60 et 105 éjectent, 10 non",R[[90,60]].ejecte and R[[90,105]].ejecte and not R[[90,10]].ejecte)
	ok("de biais 15° : 105 tombe sans éjecter, 30 frôle",R[[15,105]].tombe and not R[[15,105]].ejecte and not R[[15,30]].tombe)
	ok("frôlement : il continue et se remet droit",R[[5,105]].v>70 and not R[[5,105]].tombe and absf(R[[5,105]].cap)<1 and R[[15,30]].v>15 and absf(R[[15,30]].cap)<1); ok("de face à 60 : il repart en arrière, pas dans le mur",R[[90,60]].recul>.05 and R[[90,60]].recul<3)
	var d=await lancer(90,25,true); var e=await lancer(90,60,true); var g=await lancer(15,105,true); ok("débutant : 25 debout, 60 de face tombe, 105 à 15° debout",not d.tombe and e.tombe and not g.tombe)
	# seuils exacts
	var s=[(await lancer(90,14.5)).tombe,(await lancer(90,15.5)).tombe,(await lancer(90,29)).ejecte,(await lancer(90,31)).ejecte]; ok("seuils 15 et 30 km/h",s==[false,true,false,true])
	# garder le guidon vers le mur
	await lancer(5,60); for i in 120: m.direction=1.0; m.vitesse=maxf(m.vitesse,10.0); await physics_frame
	ok("pousser vers le mur ne traverse pas",m.position.z>-19.9)
	mur.queue_free(); var p=bloc(Vector3(.3,3,.3),Vector3(0,901.5,-30)); await physics_frame
	m.placer(Vector3(0,900,0),0.0); m.aide=false; m.direction=0.0; recu.clear(); 
	for i in 90:
		if not m.a_terre: m.vitesse=105/3.6
		await physics_frame
	ok("poteau à 105 : touché, éjecté",m.a_terre and m.dernier_choc.get("ejecte",false)); p.queue_free()
	# relevé : à l'arrêt, sur la route
	m.hauteur_du_sol=b.rn7.hauteur; b._relever(); ok("relevé debout, à l'arrêt, sur la route",not m.a_terre and m.vitesse==0.0 and m.dernier_choc.is_empty() and b.rn7.eloignement(m.position)<3); quit()
