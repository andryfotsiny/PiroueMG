extends SceneTree
# Étape 2 de la conduite : le gaz donne une force. La vitesse vient de l'air, des pneus et de la pente. Sans dessin, quelques secondes.
var libre=load("res://moto/physique/moto_simple.tres")
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func rouler(gaz,pente=0.0,baisse=0.0,r=libre,depart=0.0):      # vitesse tenue en km/h, et temps de 0 à 80
	var m=MotoPhysique.new(); m.reglages=r; m.moteur_tourne=true; m.gaz=gaz; m.pente=pente; m.part_boule=baisse; m.vitesse=depart/3.6; var t80=0.0
	for i in 60*150:
		m.avancer_vitesse(1/60.0)
		if t80==0.0 and m.vitesse*3.6>=80: t80=i/60.0
	var v=m.vitesse*3.6; m.free(); return [v,t80]
func pieces(L):
	var l: Array[String]=[]; l.assign(L); return Ameliorations.appliquer(libre,l)
func _initialize():
	var o=rouler(1.0); print("origine : %.1f km/h, 0 à 80 en %.1f s"%o); ok("vitesse maximale entre 105 et 112 km/h",o[0]>105 and o[0]<112); ok("0 à 80 entre 9 et 11 s",o[1]>9 and o[1]<11)
	var b=rouler(1.0,0.0,1.0)[0]; print("baissé : %.1f"%b); ok("baissé : l'air freine moins",b>o[0]+3)
	var h=rouler(1.0,.05)[0]; var d=rouler(1.0,-.03)[0]; print("montée 5 %% : %.1f, descente 3 %% : %.1f"%[h,d]); ok("ralentit en montée, accélère en descente",h<o[0]-8 and d>o[0]+4)
	var L=[]; for g in [.1,.25,.5,.75,1.0]: L.append(rouler(g)[0])
	print("vitesse tenue selon le gaz : ",L); ok("chaque cran de gaz tient une vitesse",L[0]>25 and range(4).all(func(i): return L[i+1]>L[i]+5))
	ok("la vitesse ne dépend pas du départ",absf(rouler(.5,0.0,0.0,libre,100.0)[0]-L[2])<1.0)
	ok("le moteur ne pousse plus au-dessus de sa coupure",rouler(1.0,-.03,1.0)[0]<libre.vitesse_max*3.6)
	var p=rouler(1.0,0.0,0.0,pieces(["piston_63"]))[0]; var e=rouler(1.0,0.0,0.0,pieces(["piston_63","engrenages_longs"]))[0]; print("piston %.1f, avec engrenages longs %.1f"%[p,e]); ok("les pièces ajoutent de la vitesse",p>o[0]+3 and e>p+3)
	var c=load("res://moto/physique/moto_cour.tres"); var v=rouler(1.0,0.0,0.0,c)[0]; print("cour : %.1f"%v); ok("la cour garde sa petite limite",v>18 and v<=21.6)
	var pmax=0.0
	for t in range(5000,int(libre.tours_max)+1,100): pmax=maxf(pmax,CourbeMoteur.couple(libre,t)*t*TAU/60)
	print("moteur %.0f W, roue %.0f W"%[pmax,libre.puissance]); ok("la roue reçoit moins que le moteur",libre.puissance<pmax*.9 and libre.puissance>pmax*.75); quit()
