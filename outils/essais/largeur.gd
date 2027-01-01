extends SceneTree
# RN7 : 7 m dans les villages, 6 m ailleurs. IMAGES=1 (avec une fenêtre) : photos.
var b; var R
func _initialize(): var r=ReglagesJoueur.actuels(); r.volume=0.0; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func rang(metres): return R.depart+roundi(metres/R.pas)
func suite():
	b=current_scene; R=b.rn7; var L=R.largeurs
	ok("7 m dans les 3 villages",L[rang(300)]==7.0 and L[rang(3500)]==7.0 and L[rang(4250)]==7.0); ok("6 m en campagne",L[rang(2000)]==6.0 and L[rang(3900)]==6.0 and L[rang(4990)]==6.0)
	var pont=0.0; for p in R.ponts: for i in range(p.x-1,p.y+2): pont=maxf(pont,L[i])
	ok("6 m sur les ponts",pont==6.0); var saut=0.0
	for i in L.size()-1: saut=maxf(saut,absf(L[i+1]-L[i]))
	ok("passage doux : %.0f cm de large en plus au plus, tous les 3 m"%(saut*100),saut<.13)
	var demi=func(i): return R.points[i]+R.droites[i]*3.25
	ok("à 3,25 m du milieu : goudron au village, terre en campagne",R.adherence(demi.call(rang(3500)))==Pneus.SOLS["goudron"] and R.adherence(demi.call(rang(3900)))<Pneus.SOLS["goudron"]-.05)
	var marche=0.0; for i in range(rang(690),rang(750)): for x in 40: var p=R.points[i].lerp(R.points[i+1],.5)+R.droites[i]*(x*.1); marche=maxf(marche,absf(R.hauteur(p)-R.hauteur(p+R.droites[i]*.1)))
	ok("pas de marche au bord (%.1f cm)"%(marche*100),marche<.05)
	var milieu=rang(720); ok("largeur lue au milieu du passage : %.2f m"%R.largeur(R.points[milieu]),absf(R.largeur(R.points[milieu])-6.5)<.06)
	if OS.get_environment("IMAGES")=="1":
		b._deja_propose=true; b.moteur.demarrer(); var n=0
		for d in [300.0,722.0,2000.0,3500.0,4185.0,4400.0]:
			var i=rang(d); var v=R.points[i+3]-R.points[i]; b.moto.placer(b.route.points[i],atan2(-v.x,-v.z)); b.camera.suivre(b.moto,1.0); await create_timer(.5).timeout; OS.delay_msec(3000); await create_timer(.6).timeout
			b.moto.placer(b.route.points[i],atan2(-v.x,-v.z)); b.camera.suivre(b.moto,1.0); await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(OS.get_environment("ESSAIS")+"/w%d.jpg"%n,.9); n+=1
	quit()
