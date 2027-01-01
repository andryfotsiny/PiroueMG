extends SceneTree
# Étape 4 de la conduite : freins séparés, poids sur l'avant, blocage, ABS. Sans dessin.
var b; var m
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
# distance d'arrêt, ou chute. levier : 1 avant, 2 arrière, 3 les deux ; garde : secondes d'appui (0 = tout le temps)
func arret(kmh,levier,aide,abs_,sol=1.0,pousse=0.0,d=0.0):
	m.hauteur_du_sol=func(_l): return 900.0
	m.sol_du_lieu=func(_l): return Sol.de("goudron" if sol==1.0 else "terre")
	m.placer(Vector3(0,900,0),0.0); m.aide=aide; m.avec_abs=abs_; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=d
	if d!=0.0:
		for i in 100: m.vitesse=kmh/3.6; await physics_frame
	m.vitesse=kmh/3.6; var p0=m.distance; var g=0.0; var av=0.0; var ar=0.0; var t=0; var fort=0.0; var transfert=0.0
	while m.vitesse>0 and t<1200:
		var appuie=pousse==0.0 or fmod(t/60.0,pousse+.18)<pousse
		m.frein_avant=levier&1 and appuie; m.frein_arriere=levier&2 and appuie
		await physics_frame; t+=1; g=maxf(g,m.pneus.glisse); av=maxf(av,m.freins.bloque.x); ar=maxf(ar,m.freins.bloque.y); fort=maxf(fort,m.freine); transfert=maxf(transfert,m.freins._transfert)
		if m.a_terre: return {"chute":t/60.0,"m":-1.0,"av":av,"ar":ar,"g":g,"fort":fort}
	return {"chute":-1.0,"m":m.distance-p0,"av":av,"ar":ar,"g":g,"fort":fort,"avant":m.reglages.part_avant+transfert*m.reglages.hauteur_poids/(m.reglages.empattement*9.81)}
func dire(n,x): print("%s : %s, roue avant bloquée %.0f %%, arrière %.0f %%, glisse %.2f"%[n,"%.1f m"%x.m if x.m>=0 else "CHUTE après %.1f s"%x.chute,x.av*100,x.ar*100,x.g])
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false); var t=Sol.de("terre").adherence
	var av=await arret(50,1,false,false); dire("50 km/h, avant seul",av); var ar=await arret(50,2,false,false); dire("50, arrière seul",ar); var d=await arret(50,3,false,false); dire("50, les deux",d); print("poids sur l'avant : 42 %% à l'arrêt, %.0f %% au plus fort"%(d.avant*100))
	ok("50 à 0 entre 12 et 16 m avec les deux",d.m>12 and d.m<16); ok("l'avant freine bien plus que l'arrière",ar.m>av.m*1.5); ok("le poids passe sur l'avant",d.avant>.7 and d.avant<.9)
	ok("sec, tout droit : l'avant ne bloque pas, l'arrière dérape sans chute",av.av==0 and d.av==0 and d.ar==1 and d.chute<0 and d.g<.4)
	var a=await arret(50,3,false,true); dire("50, les deux, ABS",a); ok("ABS : aucune roue bloquée, arrêt aussi court",a.av==0 and a.ar==0 and a.g==0 and a.m<d.m+.3)
	var c=await arret(50,1,true,false); dire("50, débutant, un seul levier",c); ok("débutant : un levier serre les deux freins",c.m<av.m and c.av==0 and c.ar==0)
	var x=await arret(100,3,false,false); dire("100, les deux",x); ok("100 à 0 sans chute",x.chute<0 and x.m<60)
	x=await arret(50,1,false,false,t); dire("terre, avant à fond",x); ok("terre : l'avant à fond bloque et fait tomber",x.av==1 and x.chute>.4 and x.chute<2)
	x=await arret(50,2,false,false,t); dire("terre, arrière",x); ok("terre : l'arrière dérape sans chute",x.ar==1 and x.chute<0)
	x=await arret(50,1,false,false,t,.18); dire("terre, avant par petits coups",x); ok("terre : par petits coups, il reste debout",x.chute<0)
	x=await arret(50,3,false,true,t); dire("terre, ABS",x); ok("terre avec l'ABS : debout",x.chute<0 and x.av==0)
	var v=.7*9.81*0.9/(9.81*tan(deg_to_rad(43.5)/.9))
	x=await arret(60,1,false,false,1.0,0.0,v); dire("en virage, avant à fond",x); ok("virage : l'avant à fond fait tomber",x.chute>.3)
	x=await arret(60,2,false,false,1.0,0.0,v); dire("en virage, arrière à fond",x); ok("virage : l'arrière bloqué finit par tomber",x.ar==1 and x.chute>.6)
	x=await arret(60,3,false,true,1.0,0.0,v); dire("en virage, ABS",x); ok("virage avec l'ABS : debout",x.chute<0)
	x=await arret(60,3,true,false,1.0,0.0,v); ok("débutant en virage : debout",x.chute<0)
	# réglages du menu
	var r=ReglagesJoueur.actuels(); m.sol_du_lieu=Callable(); r.avec_abs=true; ok("réglage ABS branché",m.avec_abs and not m.aide); r.avec_abs=false; ok("puis éteint",not m.avec_abs)
	var V=b.visuel; V.roues_bloquees=Vector2(0,1); var q0=V._roues[0].basis; var q1=V._roues[1].basis; V.rouler(10.0); V._process(.01); ok("roue bloquée : elle ne tourne plus, l'autre oui",V._roues[0].basis.is_equal_approx(q0) and not V._roues[1].basis.is_equal_approx(q1)); quit()
