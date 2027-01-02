extends SceneTree
# Le chrono de la RN7 : bouton, départ, passages, chute, pause, raccourci, arrivée, fiche, records par niveau. IMAGES avec une fenêtre.
var S:=OS.get_environment("ESSAIS")+"/"; var b; var m; var R
func _initialize(): R=ReglagesJoueur.actuels(); R.volume=0.0; R.niveau=1; R.ralenti=false; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func pas(n): for i in n: await physics_frame
func img(n):
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(S+n+".jpg",.9)
func textes(): return b._fiche._grille.get_children().map(func(l): return l.text)
# saute le long de la route, 30 m par calcul, sans rouler : pour arriver vite à l'arrivée
func filer(jusqua):
	while b._indice_route<jusqua: var i=mini(b._indice_route+10,jusqua); m.position=b.route.points[i]; b._indice_route=i; m.vitesse=15.0; await physics_frame
func finir():
	m.vitesse=0.0; var t=0
	while not b._fiche.visible and t<60: m.vitesse=0.0; await process_frame; t+=1
func suite():
	b=current_scene; m=b.moto; var D=b.rn7.depart; var A=b.rn7.arrivee; var c=b.chrono; b.chutes.deja_propose=true
	ok("au départ : bouton CHRONO, pas de temps",b._ecran.bouton.visible and not b._bloc.visible and b._carte.visible); await img("k1")
	b._ecran.bouton.pressed.emit(); await pas(60); ok("prêt, moteur allumé, le temps attend",c.etat==ChronoRoute.Etat.PRET and c.temps==0.0 and b.moteur.allume and not b._ecran.bouton.visible); await img("k2")
	# les 5 km pour de vrai, avec le pilote automatique
	b.pilote=PiloteAuto.new(); var t=0; var k=0; var faute=0.0
	while c.etat!=ChronoRoute.Etat.FINI and t<36000:
		await physics_frame; t+=int(c.etat!=ChronoRoute.Etat.PRET)
		if c.passages.size()>k: k=c.passages.size(); faute=maxf(faute,absf(c.passages[-1]-t/60.0)); print("  ",b._bloc.passage.text); if k==1: await img("k3")
	b.pilote=null; ok("5 passages, dans l'ordre",c.passages.size()==5 and range(1,5).all(func(i): return c.passages[i]>c.passages[i-1])); ok("temps juste à 0,2 s près (%.2f)"%faute,faute<.2); ok("le temps s'arrête à l'arrivée",c.temps==c.passages[-1])
	await finir(); var t1=c.temps; ok("fiche, jeu arrêté, premier record",b._fiche.visible and paused and R.records_rn7.has(1) and b._fiche._titre.text.begins_with("NOUVEAU RECORD") and textes().size()==40); print("  ",b._fiche._titre.text,", ",textes().slice(4,40)); await img("k4")
	var relu=ResourceLoader.load(ReglagesJoueur.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE); ok("record gardé dans le fichier",absf(relu.records_rn7[1]["temps"]-t1)<.001 and relu.records_rn7[1]["passages"].size()==5)
	# deuxième course, plus lente : pause, chute, puis arrivée
	b._fiche._appuyer(FicheResultats.RECOMMENCER); await pas(5); ok("recommencer : au départ, à zéro",not paused and c.etat==ChronoRoute.Etat.PRET and c.temps==0.0 and b._indice_route==D)
	m.vitesse=10.0; await pas(30); var avant=c.temps; b.menus.mettre_en_pause(true); await create_timer(.6,true).timeout; ok("la pause arrête le temps",absf(c.temps-avant)<.05 and c.temps>.3); b.menus.mettre_en_pause(false)
	m.vitesse=15.0; await pas(5); m.tomber(); avant=c.temps; await pas(150); ok("le temps continue pendant la chute",c.chutes==1 and c.temps-avant>2.3); t=0
	while m.a_terre and t<900: await physics_frame; t+=1
	ok("relevé : le chrono tourne toujours",c.etat==ChronoRoute.Etat.COURSE and c.temps-avant>3.0)
	c.temps+=400; await filer(D+340); ok("plus lent que le record : en rouge, avec un +",b._bloc.passage.text.contains("+") and b._bloc.couleur_passage==BlocChrono.MOINS_BIEN); print("  ",b._bloc.passage.text); await img("k5"); await filer(A+3); await finir()
	ok("moins bien : l'ancien record reste",R.records_rn7[1]["temps"]==t1 and b._fiche._titre.text.begins_with("RN7") and textes().has("1")); await img("k6"); b._fiche.fermer(); await pas(2)
	# débutant, un instant seulement : compte pour débutant
	b._lancer_chrono(); m.vitesse=10.0; await pas(5); m.aide=true; await pas(5); m.aide=false; await filer(A+3); await finir(); ok("l'aide, même un instant : record Débutant à part",R.records_rn7.has(0) and R.records_rn7[1]["temps"]==t1 and b._fiche._montage.text.contains("Débutant")); b._fiche.fermer(); await pas(2)
	b._lancer_chrono(); m.vitesse=10.0; await pas(5); m.position=b.route.points[D+500]; b._indice_route=D+500; await pas(2); ok("raccourci : le temps ne compte pas",c.coupe and c.etat==ChronoRoute.Etat.ATTENTE and not b._bloc.visible)
	b._lancer_chrono(); m.vitesse=10.0; await pas(20); b.menus.pause.revenir_au_depart.emit(); await pas(3); ok("revenir au départ arrête le chrono",c.etat==ChronoRoute.Etat.ATTENTE and b._ecran.bouton.visible and not b._bloc.visible)
	m.vitesse=12.0; await pas(120); ok("sans chrono, la balade reste comme avant",not b._bloc.visible and not b._ecran.bouton.visible)
	ok("écriture des temps",ChronoRoute.ecrire(303.267)=="5:03,27" and ChronoRoute.ecrire(59.999)=="1:00,00" and ChronoRoute.ecrire_ecart(-1.05)=="−1,05 s" and ChronoRoute.ecrire_ecart(-0.001)=="0,00 s" and ChronoRoute.ecrire_ecart(3.2)=="+3,20 s"); quit()
