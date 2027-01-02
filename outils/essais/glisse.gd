extends SceneTree
# Étape 3 de la conduite : adhérence, glisse, chute, béquille, terre, caméra au freinage.
# KMH=60|80|105 : la RN7 à cette vitesse sans freiner, niveau réaliste. KMH=freine : 105 en ligne droite, freine avant les virages.
var b; var m; var k:=OS.get_environment("KMH")
func _initialize(): ReglagesJoueur.actuels().volume=0.0; ReglagesJoueur.actuels().niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite if k=="" else tenue)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func pas(n): for i in n: await physics_frame
# une grande place plate, loin au-dessus de tout
func poser(kmh,aide,sol=1.0):
	m.hauteur_du_sol=func(_l): return 900.0
	m.sol_du_lieu=func(_l): return Sol.de("goudron" if sol==1.0 else "terre")
	m.placer(Vector3(0,900,0),0.0); m.aide=aide; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=0.0; m.vitesse=kmh/3.6
func tenir(kmh,n,d,frein=false):    # vitesse tenue ; rend la chute (s, ou -1), la glisse et l'angle les plus grands
	var g=0.0; var a=0.0
	for i in n:
		m.direction=d; m.frein=frein
		if not frein and not m.a_terre: m.vitesse=kmh/3.6
		await physics_frame; g=maxf(g,m.pneus.glisse); a=maxf(a,absf(rad_to_deg(m.inclinaison)))
		if m.a_terre: return [i/60.0,g,a]
	return [-1.0,g,a]
func part(g): return g*9.81/(m.vitesse*m.lacet_a_fond())           # volant à tourner pour demander « g » aux pneus
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false)
	poser(60,false); var x=await tenir(60,120,part(.45)); ok("60 km/h, virage de la RN7 : ne glisse pas (%.0f°)"%x[2],x[0]<0 and x[1]==0.0 and x[2]<25)
	for v in [50,105]:
		poser(v,false); await tenir(v,150,part(.88)); print("%d km/h, juste sous la limite : rayon %.0f m, penché %.0f°"%[v,m.vitesse/absf(m._en_travers/m.vitesse),rad_to_deg(m.inclinaison)])
	poser(80,false); x=await tenir(80,300,1.0); print("réaliste, direction à fond à 80 : tombe après %.1f s, à %.0f°"%[x[0],x[2]]); ok("trop pencher fait tomber, mais pas tout de suite",x[0]>.7 and x[0]<3.0)
	poser(80,false); x=await tenir(80,45,1.0); var y=await tenir(80,120,0.3); ok("on peut se rattraper en relâchant",x[0]<0 and y[0]<0 and m.pneus.glisse==0.0)
	poser(80,true); x=await tenir(80,400,1.0); ok("débutant : ne tombe pas (%.0f°)"%x[2],x[0]<0 and x[2]<42)
	poser(80,false); x=await tenir(80,90,part(.75)); ok("penché fort sans freiner : tient",x[0]<0 and x[1]==0.0)
	x=await tenir(80,120,part(.75),true); print("puis plein frein : tombe après %.1f s, glisse %.2f"%[x[0],x[1]]); ok("freiner à fond en plein virage fait tomber",x[0]>.3)
	poser(80,true); await tenir(80,90,part(.75)); x=await tenir(80,120,part(.75),true); ok("débutant : l'aide garde un peu de frein, sans chute",x[0]<0 and m.vitesse*3.6<60)
	poser(100,false); var p0=m.position; x=await tenir(100,400,0.0,true); print("arrêt depuis 100 : %.0f m"%p0.distance_to(m.position)); ok("plein frein tout droit : pas de chute",x[0]<0 and x[1]<.4 and m.vitesse==0)
	var terre=Sol.de("terre").adherence; poser(60,false,terre); x=await tenir(60,240,part(.7)); print("terre, même virage que sur le goudron : glisse %.2f, chute %.1f s"%[x[1],x[0]]); ok("la terre glisse",x[1]>.2)
	poser(60,false,terre); x=await tenir(60,120,part(.4)); ok("terre, doucement : tient",x[1]==0.0)
	# béquille
	var son=m.get_node("SonRoues"); var eff=m.get_node("Effets"); poser(80,true); m.aide=false; var fr=0.0
	for i in 75: m.direction=1.0; m.vitesse=80/3.6; await physics_frame; fr=maxf(fr,m.frottement() if not m.a_terre else 0.0)
	print("volant à fond : penché %.0f°, béquille %.2f"%[absf(rad_to_deg(m.inclinaison)),fr]); ok("la béquille ne touche pas en virage",fr==0.0)
	if not m.a_terre: m.tomber()
	await pas(5); await process_frame; await process_frame; ok("par terre : bruit et étincelles",son.force_frotte>.3 and eff._etincelles.emitting)
	# chute, puis on se relève
	m.hauteur_du_sol=b.rn7.hauteur; m.sol_du_lieu=b.rn7.sol; var v=b.route.points[1184]-b.route.points[1180]; m.placer(b.route.points[1180],atan2(-v.x,-v.z)); m.aide=false; m.vitesse=16; m.inclinaison=.3; m.tomber(); var ou=m.position; var t=0
	while m.a_terre and t<900: await physics_frame; t+=1
	print("chute à 58 km/h : debout après %.1f s, %.0f m plus loin"%[t/60.0,ou.distance_to(m.position)]); ok("après la chute : debout, à l'arrêt, sur la route",not m.a_terre and m.vitesse==0 and m.inclinaison==0 and b.rn7.eloignement(m.position)<3.0)
	# caméra
	var c=b.camera; v=b.route.points[1184]-b.route.points[1180]; m.placer(b.route.points[1180],atan2(-v.x,-v.z)); c.suivre(m,1.0); m.frein=false; m.direction=0.0; m.aide=true
	for i in 90: m.vitesse=22; await physics_frame
	var loin=c.position.distance_to(m.position); m.frein=true; await pas(45); var pres=c.position.distance_to(m.position); var a=c.avance; m.frein=false
	for i in 150: m.vitesse=14; await physics_frame
	print("caméra : %.2f m, au freinage %.2f m (effet %.2f), après %.2f"%[loin,pres,a,c.position.distance_to(m.position)]); ok("la caméra avance au freinage, puis revient",a>.8 and pres<loin*.96 and c.avance<.05)
	# accélération : la caméra recule, puis revient quand la vitesse est stable
	m.placer(b.route.points[1180],atan2(-v.x,-v.z)); c.suivre(m,1.0); b.moteur.demarrer(); await pas(60); m.sol_du_lieu=Callable(); m.gaz=1.0; await pas(110); a=c.recule; m.gaz=0.0
	for i in 150: m.vitesse=12; m.accelere=0.0; await physics_frame
	print("accélération : effet %.2f, vitesse stable : %.2f"%[a,c.recule]); ok("la caméra recule en accélérant, puis revient",a>.6 and c.recule<.05)
	# trois chutes : la fenêtre, une seule fois par balade, et les deux choix
	var R=ReglagesJoueur.actuels(); var w=b.chutes.fenetre
	m.aide=true; b.chutes.quand.clear(); for i in 4: b.chutes.compter()
	ok("débutant : on ne propose pas débutant",not w.visible); m.aide=false
	b.chutes.quand.clear(); b.chutes.compter(); b.chutes.compter(); ok("deux chutes : rien",not w.visible and not paused); b.chutes.temps+=200; b.chutes.compter(); ok("chutes anciennes oubliées",not w.visible)
	b.chutes.compter(); b.chutes.compter(); ok("trois chutes : fenêtre, jeu arrêté",w.visible and paused and b.fenetre_ouverte()==w)
	var B=w.find_children("*","Button",true,false); B[1].pressed.emit(); ok("rester en réaliste",not w.visible and not paused and R.niveau==1)
	for i in 4: b.chutes.compter()
	ok("pas deux fois dans la même balade",not w.visible); w.ouvrir(3); B[0].pressed.emit(); ok("passer en débutant",R.niveau==0 and m.aide and not w.visible)
	quit()
func tenue():
	b=current_scene; m=b.moto; b.chutes.deja_propose=true; b.set_physics_process(false); var R=b.rn7; var P=b.route.points; m.aide=false; b.moteur.demarrer(); await pas(60)
	var vmax=PackedFloat32Array(); vmax.resize(P.size())          # vitesse permise : 0,65 dans les virages, freinage à 4 m/s²
	for i in P.size():
		var a=P[maxi(i-5,0)]; var d=P[mini(i+5,P.size()-1)]; var u=P[i]-a; var w=d-P[i]; var ang=absf(wrapf(atan2(w.x,w.z)-atan2(u.x,u.z),-PI,PI)); vmax[i]=minf(105/3.6,sqrt(.65*9.81*maxf(u.length(),1)/maxf(ang,.001))) if k=="freine" else k.to_float()/3.6
	if k=="freine":
		for i in range(P.size()-2,-1,-1): vmax[i]=minf(vmax[i],sqrt(vmax[i+1]*vmax[i+1]+2*4.0*R.pas))
	var chutes=[]; var hors={}; var t=0; var g=0.0; var j=b._indice_route
	while b._indice_route<R.arrivee-10 and t<27000 and not (t>600 and j<.02):
		var i=b._indice_route; var v=maxf(m.vitesse,3.0); var but=P[mini(i+maxi(int(v*.9/R.pas),2),P.size()-1)]-m.position; var e=wrapf(atan2(-but.x,-but.z)-m.cap,-PI,PI)
		m.direction=clampf(2.0*sin(e)*v/but.length()/maxf(absf(m.lacet_a_fond()),.05),-1,1); var cible=vmax[mini(i+1,P.size()-1)]
		if k=="freine": m.gaz=1.0 if m.vitesse<cible-.5 else 0.0; m.frein=m.vitesse>cible+.7
		else: m.gaz=1.0; if not m.a_terre and m.vitesse>cible: m.vitesse=cible
		if not m.a_terre: b.moteur.demarrer()          # une chute cale le moteur
		var avant=m.a_terre; await physics_frame; t+=1; g=maxf(g,m.pneus.glisse); j=(b._indice_route-R.depart)*R.pas/1000.0
		if m.a_terre and not avant: chutes.append("%.2f"%j)
		if R.eloignement(m.position)>R.largeur(m.position)/2+.4: hors["%.1f"%j]=1
	print("RN7 %s : %.0f s, km %.1f, plus forte glisse %.2f, %d chute(s) aux km %s, hors du goudron aux km %s"%[k,t/60.0,j,g,chutes.size(),chutes,hors.keys()]); quit()
