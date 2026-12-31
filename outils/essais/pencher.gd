extends SceneTree
# Étape 5A de la conduite : le temps pour pencher, le contre-braquage, le passage d'un côté à l'autre. Sans dessin.
var b; var m; var guidon=0.0
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(kmh,aide):
	m.hauteur_du_sol=func(_l): return 900.0
	m.adherence_du_sol=Callable(); m.placer(Vector3(0,900,0),0.0); m.aide=aide; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=0.0; m.vitesse=kmh/3.6
func volant(deg): return 9.81*tan(deg_to_rad(deg)/.9)/(m.vitesse*m.lacet_a_fond())
# penche à « deg » : temps pour 90 %, dépassement, guidon à l'envers, écart à l'envers (cm), puis temps pour se relever
func essai(kmh,deg,aide=false):
	poser(kmh,aide); await physics_frame; var d=volant(deg); var t90=-1.0; var haut=0.0; var g=0.0; var e=0.0; var bouge=-1.0; var retour=-1.0
	for i in 150:
		m.direction=d; m.vitesse=kmh/3.6; await physics_frame; var a=rad_to_deg(m.inclinaison); haut=maxf(haut,a); g=minf(g,rad_to_deg(guidon)); e=maxf(e,m.position.x*100)
		if t90<0 and a>=.9*deg: t90=i/60.0
	for i in 120:
		m.direction=0.0; m.vitesse=kmh/3.6; await physics_frame
		if retour<0 and rad_to_deg(m.inclinaison)<=.1*deg: retour=i/60.0
	print("%d km/h, %d° %s: 90 %% en %.2f s, au plus %.1f°, guidon à l'envers %.1f°, écart à l'envers %.1f cm, relevé en %.2f s"%[kmh,deg,"(débutant) " if aide else "",t90,haut,-g,e,retour]); return [t90,haut,-g,e,retour]
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false); m.guidon_tourne.connect(func(a): guidon=a)
	var x40=await essai(40,30); var x60=await essai(60,30); var x105=await essai(105,30); var a60=await essai(60,30,true)
	# d'un côté à l'autre
	poser(60,false); var d=volant(30); for i in 90: m.direction=d; m.vitesse=60/3.6; await physics_frame
	var t=0; while m.inclinaison>-deg_to_rad(27) and t<300: m.direction=-d; m.vitesse=60/3.6; await physics_frame; t+=1
	print("de 30° à gauche à 27° à droite, à 60 km/h : %.2f s"%(t/60.0))
	if OS.get_environment("AVANT")=="1": quit(); return
	ok("à 60, il penche en 0,5 à 0,9 s",x60[0]>.5 and x60[0]<.9); ok("plus lourd à 105 qu'à 40",x105[0]>x40[0]*1.3 and x105[0]<1.4)
	ok("pas de rebond",x40[1]<32 and x60[1]<32 and x105[1]<32); ok("le guidon part d'abord de l'autre côté",x60[2]>.8 and x60[2]<5 and x105[2]>.2)
	ok("le scooter s'écarte à peine",x60[3]>.5 and x60[3]<25 and x105[3]<35); ok("débutant : plus vif, sans écart",a60[0]<x60[0] and a60[3]<.5); ok("il se relève aussi en douceur",x60[4]>.4 and x60[4]<1.1); ok("d'un côté à l'autre en 0,7 à 1,5 s",t>42 and t<90); quit()
