extends SceneTree
# Étape 5B de la conduite : bosses, appui des pneus, amortisseurs, plongée. Sans dessin.
var b; var m; var sport:=1.0
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; r.niveau=1; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func poser(kmh,aide,sol,tenue):
	m.hauteur_du_sol=func(_l): return 900.0
	m.sol_du_lieu=func(_l): return Sol.de("goudron" if sol==1.0 else "terre")
	m.placer(Vector3(0,900,0),0.0); m.reglages.tenue=tenue; m.aide=aide; m.avec_abs=false; m.moteur_tourne=false; m.gaz=0.0; m.frein=false; m.direction=0.0; m.vitesse=kmh/3.6
func part(g): return g*9.81/(m.vitesse*m.lacet_a_fond())
# 8 s à vitesse tenue, virage à « g » : [appui moyen, plus petit, glisse la plus forte, chute]
func rouler(kmh,g,sol=1.0,tenue=1.0,aide=false):
	poser(kmh,aide,sol,tenue); var s=0.0; var bas=1.0; var gl=0.0; var d=part(g)
	for i in 480:
		m.direction=d; m.vitesse=kmh/3.6; await physics_frame; s+=m.suspension.appui; bas=minf(bas,m.suspension.appui); gl=maxf(gl,m.pneus.glisse)
		if m.a_terre: return [s/(i+1),bas,gl,i/60.0]
	return [s/480,bas,gl,-1.0]
func limite(kmh,sol,tenue):     # le virage le plus fort tenu 8 s sans tomber
	var g=.95*sol
	while g>.2*sol and (await rouler(kmh,g,sol,tenue))[3]>=0: g-=.02
	return g
func suite():
	b=current_scene; m=b.moto; b.set_physics_process(false); var terre=Sol.de("terre").adherence; var X={}
	for c in [[30,1.0],[60,1.0],[105,1.0],[60,terre]]:
		var x=await rouler(c[0],0.0,c[1]); X[c]=x; var y=await rouler(c[0],0.0,c[1],.6); print("%d km/h sur %s : appui moyen %.0f %%, au moins %.0f %% ; amortisseurs sport %.0f et %.0f %%"%[c[0],"terre" if c[1]<1 else "goudron",x[0]*100,x[1]*100,y[0]*100,y[1]*100])
	ok("plus vite = plus secoué",X[[105,1.0]][1]<X[[60,1.0]][1] and X[[60,1.0]][1]<X[[30,1.0]][1]); ok("le goudron reste sage à 60",X[[60,1.0]][1]>.8); ok("la terre secoue plus",X[[60,terre]][1]<X[[60,1.0]][1]-.05)
	for c in [[60,1.0],[105,1.0],[60,terre]]:
		var u=await limite(c[0],c[1],1.0); var v=await limite(c[0],c[1],.6); var n=await limite(c[0],c[1],0.0); print("%d km/h, sol %.2f : virage tenu %.2f g, sport %.2f, sans bosse %.2f"%[c[0],c[1],u,v,n]); X[c]=[u,v,n]
	ok("les bosses enlèvent un peu de virage",X[[105,1.0]][0]<X[[105,1.0]][2] and X[[105,1.0]][0]>.7); ok("amortisseurs sport : jamais moins bien, et mieux sur les bosses",X[[60,1.0]][1]>=X[[60,1.0]][0] and X[[105,1.0]][1]>=X[[105,1.0]][0] and X[[60,terre]][1]>X[[60,terre]][0])
	ok("débutant : terre, ne tombe pas",(await rouler(60,.6,terre,1.0,true))[3]<0)
	poser(60,false,1.0,1.0); var M=b.visuel.mouvements; ok("l'image a les mêmes bosses",M.suspension==m.suspension)
	var r=Ameliorations.appliquer(m.reglages,["amortisseurs_sport"] as Array[String]); ok("la pièce change la tenue",is_equal_approx(r.tenue,.6*m.reglages.tenue) and r.plongee<m.reglages.plongee)
	poser(60,false,1.0,1.0); for i in 60: m.vitesse=60/3.6; await physics_frame; await process_frame
	var a0=M.avant; m.frein=true; var haut=0.0; for i in 60: await physics_frame; haut=maxf(haut,M.avant)
	print("frein : l'avant plonge de %.0f mm"%(haut*1000)); ok("l'avant plonge au frein",haut>.02); quit()
