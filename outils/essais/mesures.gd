extends SceneTree
# Étape 0 de « Vraie conduite » : l'enregistreur, puis la RN7 à vitesse tenue. KMH=60|80|105 (rien = l'enregistreur et les chiffres d'origine)
func _initialize():
	ReglagesJoueur.actuels().volume=0.0; var k=OS.get_environment("KMH"); if k!="": ReglagesJoueur.actuels().mesures=true
	change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite if k=="" else tenue.bind(k.to_float()))
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func images(n): for i in n: await physics_frame
func poser(b,i):
	var v=b.route.points[i+4]-b.route.points[i]; b.moto.placer(b.route.points[i],atan2(-v.x,-v.z)); b._indice_route=i
# 0-50, 0-80, pointe et 50-0 sur du plat, avec la vraie conduite
func chiffres(pieces,pas,boule):
	var m=MotoPhysique.new(); var L:Array[String]=[]; L.assign(pieces); m.reglages=Ameliorations.appliquer(load("res://moto/physique/moto_simple.tres"),L); m.moteur_tourne=true; m.gaz=1.0; m.part_boule=float(boule)
	var t=0.0; var a=0.0; var c=0.0
	while t<90.0:
		m.avancer_vitesse(pas); t+=pas
		if a==0.0 and m.vitesse*3.6>=50: a=t
		if c==0.0 and m.vitesse*3.6>=80: c=t
	var p=m.vitesse*3.6; m.gaz=0.0; m.part_boule=0.0; m.frein=true; m.vitesse=50/3.6; var d=0.0
	while m.vitesse>0.0: m.avancer_vitesse(pas); d+=m.vitesse*pas
	m.free(); return [a,c,p,d]
func suite():
	var b=current_scene; var m=b.moto; var r=ReglagesJoueur.actuels(); var garde={}
	for hz in [60,120]:
		for boule in [false,true]:
			var x=chiffres([],1.0/hz,boule); garde[[hz,boule]]=x; print("origine, %d calculs, %s : 0-50 %.1f s, 0-80 %.1f s, max %.1f km/h, 50-0 %.1f m"%[hz,"baissé" if boule else "assis",x[0],x[1],x[2],x[3]])
	ok("60 et 120 calculs donnent la même moto",absf(garde[[60,false]][2]-garde[[120,false]][2])<.5 and absf(garde[[60,false]][3]-garde[[120,false]][3])<.4)
	ok("rien sans l'option",b.mesure==null)
	r.mesures=true; await images(3); ok("l'option allume les mesures pendant la balade",b.mesure!=null and b._panneau_mesures.is_inside_tree())
	# 105 km/h pendant 3 s : la place change bien de 29,2 m par seconde
	poser(b,1180); m.direction=0.0; await images(2); var p0=m.position; var d0=m.distance
	for i in 180: m.vitesse=105/3.6; await physics_frame
	print("à 105 km/h : %.2f m par seconde"%((m.distance-d0)/3.0)); ok("105 km/h = 29,2 m par seconde",absf((m.distance-d0)/3.0-29.17)<.2 and absf(p0.distance_to(m.position)-87.5)<1.0)
	# adhérence : freinage fort à plat, puis virage tenu
	poser(b,1180); await images(3); b.mesure.plus_forte=0.0; m.vitesse=20.0; Input.action_press("frein_avant"); Input.action_press("frein_arriere"); await images(50); var frein=b.mesure.adherence; var attendu=(m.freinage()+MotoPhysique.FREIN_MOTEUR)/9.81; Input.action_release("frein_avant"); Input.action_release("frein_arriere")
	print("freinage : %.2f mesuré, %.2f donné par les freins et le moteur"%[frein,attendu]); ok("adhérence du freinage juste",absf(frein-attendu)<.02)
	poser(b,1180); Input.action_press("gauche",1.0)
	for i in 90: m.vitesse=20.0; await physics_frame
	var lat=b.mesure.adherence; var voulu=tan(m.inclinaison/MotoPhysique.PART_PENCHE); Input.action_release("gauche"); print("virage : %.2f mesuré, %.2f selon l'angle"%[lat,voulu]); ok("adhérence du virage juste",absf(lat-voulu)<.03)
	PanneauMesures.choisir_calculs(self,120); await images(30); ok("120 calculs",Engine.physics_ticks_per_second==120 and physics_interpolation)
	var f=b.mesure.fichier; r.mesures=false; await images(5); ok("éteint : plus de panneau, 60 calculs",b.mesure==null and Engine.physics_ticks_per_second==60 and not physics_interpolation)
	var T=FileAccess.get_file_as_string(f).strip_edges().split("\n"); var n=T[0].split(",").size(); print("%d lignes, %d colonnes"%[T.size()-1,n])
	ok("fichier CSV complet",n==13 and T.size()>50 and Array(T).all(func(l): return l.split(",").size()==n)); quit()
func tenue(kmh):
	var b=current_scene; var m=b.moto; var R=b.rn7; var v=kmh/3.6; b.set_physics_process(false); poser(b,R.depart); await images(2); b.mesure.plus_forte=0.0
	var pire={}; var sortie={}; var t=0
	while b._indice_route<R.arrivee-10 and t<30000:
		var i=b._indice_route; var but=b.route.points[mini(i+maxi(int(v*.55/R.pas),2),b.route.points.size()-1)]-m.position; var e=wrapf(atan2(-but.x,-but.z)-m.cap,-PI,PI)
		m.direction=clampf(atan(2.0*sin(e)*m.reglages.empattement/but.length())/lerpf(m.reglages.guidon_lent,m.reglages.guidon_rapide,minf(v/m.reglages.vitesse_guidon,1.0)),-1,1); m.vitesse=v; m.moteur_tourne=false
		await physics_frame; t+=1; var k=snappedf((i-R.depart)*R.pas/1000.0,.05); pire[k]=maxf(pire.get(k,0.0),b.mesure.adherence); sortie[k]=maxf(sortie.get(k,0.0),R.eloignement(m.position))
	var fort=[]; for k in pire: if pire[k]>.8: fort.append("%.2f"%k)
	var hors=[]; for k in sortie: if sortie[k]>R.largeur/2: hors.append("%.2f"%k)
	var tri=pire.values(); tri.sort(); print("%d km/h, km %.1f atteint : adhérence la plus forte %.2f, plus de 0.8 aux km %s | hors du goudron aux km %s (%.1f m du milieu)"%[kmh,b.kilometre(),tri[-1],fort,hors,sortie.values().max()]); quit()
