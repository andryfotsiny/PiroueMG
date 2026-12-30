extends SceneTree
# Le garage : pièces fermées, essai sans monter, montage gardé, mêmes chiffres en direct et par calcul, effet en balade
var S := OS.get_environment("ESSAIS") + "/"
func _initialize():
	DisplayServer.window_set_input_event_callback(Callable()); DisplayServer.window_set_window_event_callback(Callable())
	root.unfocusable=true; root.mouse_passthrough=true          # le vrai clavier et la vraie souris ne touchent pas l'essai
	ReglagesJoueur.actuels().distance_totale=21000.0
	change_scene_to_file("res://garage/garage.tscn"); create_timer(.8,true).timeout.connect(suite)
func att(s):          # le temps, plus deux images : un PC charge ne perd plus un appui
	await create_timer(s,true).timeout
	for i in 2: await process_frame
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func img(n): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(S+n)
func clic(c):          # refait une seule fois un clic perdu quand le PC cale, et l'écrit
	var recu=[false]; var note=func(): recu[0]=true
	if c is BaseButton and not c.disabled: c.pressed.connect(note)
	else: recu[0]=true
	await un_clic(c)
	if not recu[0] and is_instance_valid(c) and c.is_visible_in_tree(): print("clic repris : ",c.text); await un_clic(c)
	if is_instance_valid(c) and c is BaseButton and c.pressed.is_connected(note): c.pressed.disconnect(note)
func un_clic(c):
	await process_frame; await process_frame      # la page a fini de se ranger, même si le PC est chargé
	var p=c.get_global_rect().get_center()
	for on in [true,false]:
		var ev=InputEventMouseButton.new(); ev.button_index=1; ev.pressed=on; ev.position=p; ev.global_position=p; root.push_input(ev); await att(.06)
	await att(.12); await process_frame
func bt(n,t):
	for b in n.find_children("*","Button",true,false):
		if b.text==t: return b
func doigt(on,y):          # doigt sur la touche GAZ, y = 0 en haut .. 1 en bas
	var R=current_scene.boutons.rectangle("gaz"); var ev=InputEventScreenTouch.new(); ev.index=3; ev.pressed=on; ev.position=R.position+R.size*Vector2(.5,y); root.push_input(ev)
func op(p,n): return p._options.find_child(n,true,false)
func suite_pots(g,p,r,base,ecran):
	r.distance_totale=2000.0; r.pieces_montees=[] as Array[String]; await clic(bt(p,"Échappement"))
	ok("4 cartes, origine montée",p.cartes.size()==4 and p._monter.text=="Monté" and p._monter.disabled and not p._options.visible)
	var noir=Echappements.de_base("pot:fosa_noir"); var rond=Echappements.de_base("pot:vorona_rond"); var bleu=Echappements.de_base("pot:tsiory_bleu")
	await clic(p.cartes[noir]); ok("mode test : ouvert à 2 km",not p._monter.disabled and not p._essayer.disabled)
	r.distance_totale=21000.0; await clic(p.cartes[noir]); ok("ouvert à 21 km",not p._monter.disabled)
	await clic(op(p,"chicane_sans")); ok("chicane soudée : refus avec la raison","soudée" in p.resultat.text and p.choisie==noir)
	await clic(p.cartes[bleu]); await clic(op(p,"calibre_35")); ok("35 mm refusé sans piston 63","Piston 63" in p.resultat.text and p.choisie==bleu); await img("p1.png")
	var L:=[] as Array[String]; var tab={}
	for mm in ["26","28","29","32"]:
		L=[Echappements.changer(bleu,"calibre",mm)] as Array[String]; tab[mm]=BancEssai.mesurer(Ameliorations.appliquer(base,L)); print("calibre ",mm," ",tab[mm]," ",Echappements.effets(L[0],149.0))
	var m0=BancEssai.mesurer(base); ok("gros calibre : perd au départ, gagne en vitesse",tab["32"]["temps"]>tab["26"]["temps"] and tab["32"]["vitesse"]>tab["26"]["vitesse"])
	await clic(op(p,"calibre_32")); await clic(op(p,"chicane_sans")); await clic(op(p,"tuyau_court")); await clic(op(p,"matiere_inox")); var voulu="pot:tsiory_bleu:32:court:inox:sans"
	ok("quatre options choisies",p.choisie==voulu); await clic(p._autre); ok("fiche des cotes",p._cotes.visible and ecran.encloses(p._cotes.get_global_rect())); await img("p2.png")
	var dedans=true
	for b in p.find_children("*","Button",true,false):
		if b.is_visible_in_tree(): dedans=dedans and ecran.encloses(b.get_global_rect()) and (b.get_parent() is HBoxContainer or not b.get_global_rect().intersects(p._rangee.get_global_rect()))
	ok("options dans l'écran, au-dessus des cartes",dedans and p._fiche_piece.get_global_rect().end.y<=p._bas.get_global_rect().position.y); print("fiche ",p._fiche_piece.get_global_rect()," bas ",p._bas.get_global_rect())
	await clic(p._monter); ok("échappement monté et gardé",r.pieces_montees==([voulu] as Array[String]) and (ResourceLoader.load(r.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE) as ReglagesJoueur).pieces_montees==r.pieces_montees)
	var E=g.visuel.echappement; ok("l'ancien se démonte, le nouveau arrive",E.en_mouvement() and E._id==voulu); await att(.5); await img("p5.png"); await att(1.7)
	ok("un seul échappement sur le scooter, bien en place",not E.en_mouvement() and E.get_child_count()==1 and E._monte.get_node("Tuyau").position==Vector3.ZERO and not E._monte.get_node("Silencieux").has_node("Chicane")); await img("p6.png")
	ok("plus fort et plus grave",g.moto.reglages.bruit_db>4 and g.moto.reglages.grave<.96)
	await clic(p.cartes[rond]); await clic(p.cartes[bleu]); ok("sa carte retrouve ses options",p.choisie==voulu and p._monter.text=="Enlever")
	await clic(p.cartes[rond]); await clic(p._monter); ok("clics rapides : pas de pot en trop",E._id==rond); ok("un seul échappement à la fois",r.pieces_montees==([rond] as Array[String]))
	await clic(p._banc); await att(3.6); doigt(true,.98); await att(3.0); await img("p3.png"); ok("essai avec le bon pot",E.get_child_count()==1 and E._monte.get_node("Silencieux").visible and E._monte.get_node("Silencieux").position==Vector3.ZERO); var so=g.moto.get_node("Son"); var joue=so.get_stream_playback(); ok("son mélangé : les huit boucles jouent",(so._numeros+so._gros).size()==8 and (so._numeros+so._gros).all(func(n): return joue.is_stream_playing(n)) and g.moto.reglages.gros_son>0.0 and g.moto.reglages.gros_son<1.0); doigt(false,.5); await clic(p._arreter)
	ok("le son suit le bruit du pot",absf(g.moto.get_node("Son").volume_db-SonMoteur.VOLUME_DB-SonMoteur.BRUIT_MAX_DB*tanh(g.moto.reglages.bruit_db/SonMoteur.BRUIT_MAX_DB))<.01 and g.moto.get_node("Son").volume_db>SonMoteur.VOLUME_DB+0.5)
	while g.etape!=0: await att(.1)
	await clic(bt(p,"Moteur")); await clic(p.cartes["piston_63"]); await clic(p._monter); await clic(bt(p,"Échappement")); await clic(p.cartes[bleu]); await clic(op(p,"calibre_35")); await clic(p._monter)
	ok("35 mm avec le piston 63",r.pieces_montees.size()==2 and ":35:" in r.pieces_montees[1])
	await clic(bt(p,"Montages")); await clic(p.cartes["2"]); ok("montage 2 vide",p._monter.disabled); await clic(p._autre); ok("montage 2 gardé",r.montages.has(2) and "Gardé" in p.resultat.text); await img("p4.png")
	await clic(p.cartes["0"]); await clic(p._monter); ok("revenir à l'origine",r.pieces_montees.is_empty() and g.moto.reglages.puissance==base.puissance and g.moto.reglages.bruit_db==0)
	await clic(p.cartes["2"]); await clic(p._autre); ok("remplacer demande un deuxième appui",r.montages[2].size()==2 and p._autre.text=="Remplacer ?")
	await clic(p.cartes["2"]); await clic(p._monter); ok("montage 2 remonté",r.pieces_montees.size()==2 and g.moto.reglages.cylindree>165)
	var relu=ResourceLoader.load(r.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE) as ReglagesJoueur; ok("montages gardés dans le téléphone",relu.montage(2)==r.montage(2) and relu.montage(2).size()==2)
	await clic(bt(p,"Moteur")); await clic(p.cartes["piston_63"]); await clic(p._monter); ok("sans piston, plus de 35 mm, et c'est dit",r.pieces_montees.is_empty() and "Hexa bleu" in p.resultat.text and p.resultat.visible)
	ok("ancien Pot sport et pièce inconnue",Ameliorations.nettoyer(["pot_sport","xx","pot:zz:1:2:3:4","filtre_sport"] as Array[String])==([Echappements.ANCIEN_POT_SPORT,"filtre_sport"] as Array[String]))
func pas(n): for i in n: await physics_frame
func suite_essai(g,p,r):          # « Essayer » part rouler ; la fenêtre du matériel ; les kilomètres ; sans limiteur
	r.pieces_montees=["filtre_sport"] as Array[String]; r.distance_totale=1000.0; var ecran=root.get_visible_rect()
	await clic(bt(p,"Échappement")); await clic(p.cartes[Echappements.de_base("pot:tsiory_bleu")]); var bleu=p.choisie; await clic(p._voir_materiel); await img("m1.png")
	ok("au garage : 1 pièce montée, le pot regardé n'y est pas",p.materiel.visible and p.materiel._grille.get_child_count()==1 and bt(p.materiel,"Garder ce montage")==null); await clic(bt(p.materiel,"Fermer")); ok("fermée",not p.materiel.visible)
	await clic(p._banc); await att(3.2); await clic(p._voir_materiel); await img("m2.png"); ok("au banc : le pot est en test",p.materiel._grille.get_child_count()==2 and bt(p.materiel,"Garder ce montage")!=null); await clic(bt(p.materiel,"Fermer"))
	await clic(p._arreter); while g.etape!=0: await att(.1)
	r.volume=0.0; await clic(p._essayer); await att(2.5); var b=current_scene
	ok("Essayer : sur la piste avec le pot, rien monté",b.name=="Course" and b.visuel.echappement._id==bleu and r.pieces_montees==(["filtre_sport"] as Array[String]) and r.en_essai)
	b.moteur.demarrer(); await att(1.2); Input.action_press("gaz",.6); await att(3.0); Input.action_release("gaz"); await img("m3.png")
	await clic(bt(b.compteur,"ESSAI : MATÉRIEL (2)")); await img("m4.png"); var d=b.moto.distance; var L=b.materiel; ok("en route : fenêtre, jeu arrêté",L.visible and paused and L._grille.get_child_count()==2)
	var dedans=true
	for c in L.find_children("*","Button",true,false): dedans=dedans and ecran.encloses(c.get_global_rect())
	ok("fenêtre dans l'écran",dedans); ok("mètres comptés pour chaque pièce, et gardés",d>3 and absf(r.distance_piece(bleu)-d)<.5 and absf(r.distance_piece("filtre_sport")-d)<.5 and absf(r.distance_totale-1000-d)<.5 and r.distance_piece(Echappements.ORIGINE)==0 and absf((ResourceLoader.load(r.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE) as ReglagesJoueur).distance_piece(bleu)-d)<.5)
	ok("mêmes kilomètres avec une autre option",r.distance_piece(Echappements.changer(bleu,"calibre","32"))==r.distance_piece(bleu))
	await clic(bt(L,"Garder ce montage")); ok("gardé, et le jeu repart",not paused and r.pieces_montees.size()==2)
	await clic(bt(b.compteur,"ESSAI : MATÉRIEL (2)")); await clic(bt(L,"Retour au garage")); await att(1.2); g=current_scene; p=g.page
	ok("retour au garage, sur la pièce essayée",p.choisie==bleu and p._monter.text=="Enlever" and p._familles.values().filter(func(x): return x.button_pressed).size()==1 and not r.en_essai and not paused); await img("m5.png")
	await clic(bt(p,"Moteur")); await clic(p.cartes["boitier_libre"]); await img("m6.png"); r.commencer_essai(["boitier_libre"] as Array[String],"boitier_libre"); change_scene_to_file("res://modes/balade/balade.tscn"); await att(2.5); b=current_scene
	ok("sans limiteur : plus de petite limite dans la cour",b.moto.reglages.vitesse_max>25 and b.moto.reglages.part_moteur==1.0 and b.moto.reglages.guidon_lent==b.REGLAGES_COUR.guidon_lent)
	b.moteur.demarrer(); await att(1.2); Input.action_press("gaz",1.0); var vm=0.0
	for i in 60: await att(.05); vm=maxf(vm,b.moto.vitesse)
	Input.action_release("gaz"); print("sans limiteur, plus vite dans la cour : ",vm*3.6," km/h"); ok("il dépasse 22 km/h",vm>6.5)
	var toutes: Array[String]=[]
	for a in Ameliorations.donnees()["ameliorations"]: if a["id"]!="galets_legers": toutes.append(a["id"])
	r.pieces_essai=toutes+([bleu] as Array[String]); b._montrer_materiel(); await att(.3); await img("m7.png"); ok("18 pièces : la liste défile",b.materiel._grille.get_child_count()==18 and ecran.encloses(b.materiel._boutons.get_global_rect())); b.materiel.fermer()
	change_scene_to_file("res://interface/menus/menu_principal.tscn"); await att(.8); ok("menu : l'essai est fini",not r.en_essai)
func suite():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH,true)      # la vraie souris ne gêne pas l'essai
	var g=current_scene; var p=g.page; var r=ReglagesJoueur.actuels(); var base=g.BASE
	if OS.get_environment("PART")=="essai": await suite_essai(g,p,r); quit(); return
	if OS.get_environment("PART")=="pots":      # les échappements et les montages, à part : les deux moitiés tournent ensemble
		await suite_pots(g,p,r,base,root.get_visible_rect()); r.pieces_montees=["pot:vorona_rond:32:long:titane:sans"] as Array[String]
		change_scene_to_file("res://modes/balade/balade.tscn"); await att(2.5); var V=current_scene.moto.get_node("Visuel")
		ok("en balade : le pot choisi, et la fumée à son bout",V.echappement._id==r.pieces_montees[0] and V.echappement.get_child_count()==1 and V.sortie_du_pot().origin.distance_to(current_scene.moto.global_position)<1.2)
		quit(); return
	print("ecran ",root.get_visible_rect().size); await img("g1.png")
	var t0=Time.get_ticks_usec(); var m0=BancEssai.mesurer(base); print("calcul ",(Time.get_ticks_usec()-t0)/1000.0," ms")
	print("origine ",m0)
	for a in Ameliorations.donnees()["ameliorations"]:
		var L: Array[String]=[a["id"]]; print("piece %s "%a["id"],BancEssai.mesurer(Ameliorations.appliquer(base,L)))
	ok("origine 86 km/h, 6,4 s",absf(m0["vitesse"]-86)<1.5 and absf(m0["temps"]-6.4)<.3)
	var ecran=root.get_visible_rect(); var dedans=true
	for c in g.find_children("*","Button",true,false): dedans=dedans and ecran.encloses(c.get_global_rect())
	await clic(bt(p,"›")); ok("flèche : famille suivante",p._categorie=="transmission")
	for fam in ["moteur","transmission","échappement","freins","suspension","roues","carénages","montages"]:
		await clic(bt(p,fam.capitalize()))
		for c in g.find_children("*","Button",true,false): dedans=dedans and ecran.encloses(c.get_global_rect())
		await img("f_%s.png"%fam)
		if fam!="montages": ok("famille "+fam,Ameliorations.categorie(Ameliorations.trouver(p.choisie))==fam)
	ok("tout tient dans l'écran",dedans)
	await clic(bt(p,"Moteur")); await clic(p.cartes["culasse_sport"]); ok("culasse sans piston : grisée, avec la raison",p._monter.disabled and p._essayer.disabled and p._banc.disabled and "Piston" in p._texte.text); ok("fiabilité réduite affichée","fiabilité réduite" in p._texte.text)
	await clic(p.cartes["piston_63"]); ok("piston ouvert, même fragile",not p._essayer.disabled and "fiabilité" in p._texte.text and not p._monter.disabled)
	var pos=g.moto.position
	await clic(p._banc); ok("essai lancé, rien monté",g.etape==1 and r.pieces_montees.is_empty() and not p._bas.visible)
	await att(2.6); ok("sans gaz : ralenti, la roue ne tourne pas",g.etape==2 and g.moto.vitesse==0 and g.moteur.tours>1500 and g.moteur.tours<2500); await img("g2a.png")
	var M=p.performances._mesures; print("ralenti ",M.map(func(l): return l.text)); ok("mesures au ralenti : pas de couple, moteur froid",M[0].text.begins_with("0,0") and M[5].text=="Froid" and g.moteur.temperature>25.5)
	var R=[p.performances.get_global_rect(),p._arreter.get_global_rect(),g.courbe.get_global_rect(),g.boutons.rectangle("gaz")]; var libre=true
	for i in 4:
		libre=libre and ecran.encloses(R[i])
		for j in i: libre=libre and not R[i].intersects(R[j])
	ok("panneau, courbe, GAZ et Arrêter ne se touchent pas",libre)
	r.gaucher=true; g._placer_courbe(); ok("gaucher : la courbe change de côté",g.courbe.position.x>400 and not g.courbe.get_global_rect().intersects(g.boutons.rectangle("gaz"))); print("gaucher ",g.courbe.get_global_rect()," ",p.performances.get_global_rect()); r.gaucher=false; g._placer_courbe()
	ok("seulement la touche GAZ, à sa place, rien dessous",g.boutons._rectangles().size()==1 and not g.boutons.rectangle("gaz").intersects(p.performances.get_global_rect()) and not g.boutons.rectangle("gaz").intersects(p._arreter.get_global_rect()))
	var ang=g._angle; doigt(true,.55); await att(3.0); var v1=g.moto.vitesse; ok("un peu de gaz : avance doucement (%.0f km/h)"%(v1*3.6),v1>2 and g.moto.gaz>.2 and g.moto.gaz<.8)
	doigt(false,.5); await att(1.5); ok("gaz lâché : ralentit seul",g.moto.gaz==0 and g.moto.vitesse<v1 and g.etape==2)
	while g.moto.vitesse>0: await att(.1)
	await att(.2); doigt(true,.98); await att(6.5); print("plein gaz ",M.map(func(l): return l.text)); await img("g2.png"); ok("sur place, la roue tourne",g.moto.position==pos and g.moto.vitesse>16 and g._angle==ang)
	await att(9.0); var L1: Array[String]=["piston_63"]; var m1=BancEssai.mesurer(Ameliorations.appliquer(base,L1))
	print("direct ",g.pointe*3.6," ",g.meilleur_temps); ok("plein gaz = calcul",absf(g.pointe*3.6-m1["vitesse"])<.6 and absf(g.meilleur_temps-m1["temps"])<.05)
	print("fond ",M.map(func(l): return l.text)); ok("couple et puissance au fond",g.moteur.couple()>11 and g.moteur.couple()<12.5)
	var c=base.duplicate(); c.force_en_bas=.9; var bas=BancEssai.mesurer(c); c=base.duplicate(); c.force_en_haut=1.1; c.vitesse_max*=pow(1.1,1.0/3.0); var haut=BancEssai.mesurer(c)
	print("moins en bas ",bas," plus en haut ",haut); ok("moins en bas : départ plus lent, même pointe",bas["temps"]>m0["temps"]+.1 and absf(bas["vitesse"]-m0["vitesse"])<.3); ok("plus en haut : pointe plus haute",haut["vitesse"]>m0["vitesse"]+1)
	doigt(false,.5); await clic(p._arreter); ok("Arrêter freine",g.etape==3); await img("g3.png")
	while g.etape!=0: await att(.1)
	ok("après l'essai : moto d'origine",g.moto.reglages.puissance==base.puissance)
	await clic(p._monter); ok("piston monté",r.pieces_montees==L1 and g.moto.reglages.puissance>base.puissance*1.13)
	ok("gardé dans le téléphone",(ResourceLoader.load(r.FICHIER,"",ResourceLoader.CACHE_MODE_IGNORE) as ReglagesJoueur).pieces_montees==L1); await img("g4.png")
	r.distance_totale=40000.0; await clic(p.cartes["culasse_sport"]); await clic(p._monter); ok("culasse avec piston",r.pieces_montees.size()==2)
	await clic(p.cartes["piston_63"]); await clic(p._monter); ok("sans piston, plus de culasse",r.pieces_montees.is_empty())
	await clic(bt(p,"Transmission")); await clic(p.cartes["galets_legers"]); await clic(p._monter); await clic(p.cartes["galets_lourds"]); await img("g5.png"); await clic(p._monter)
	ok("la page tient toujours après un essai",ecran.encloses(p.get_global_rect()))
	ok("un seul jeu de galets",r.pieces_montees==(["galets_lourds"] as Array[String]))
	await clic(p._banc); await att(2.5); await clic(p._arreter); ok("bouton Arrêter",g.etape==3 or g.etape==0)
	while g.etape!=0: await att(.1)
	await clic(p._monter); await clic(bt(p,"Moteur")); await clic(p._monter); ok("piston remonté",r.pieces_montees==L1)
	r.pieces_montees=L1
	await clic(bt(g,"Retour")); await att(.6); ok("retour au menu",current_scene.name!="Garage")
	change_scene_to_file("res://modes/balade/balade.tscn"); await att(1.5); var b=current_scene
	ok("en balade : pot d'origine",b.moto.get_node("Visuel").echappement._id==Echappements.ORIGINE and b.moto.get_node("Son")._gros.is_empty())
	ok("en balade : plus de force, même limite dans la cour",b.moto.reglages.puissance>8500 and b.moto.reglages.vitesse_max==6.0)
	quit()
