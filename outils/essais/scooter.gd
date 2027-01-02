extends SceneTree
# roues, bras et compteur du scooter
func _initialize():
	var b=load("res://modes/balade/balade.tscn").instantiate(); root.add_child(b)
	await create_timer(.4).timeout
	b.moteur.demarrer(); await create_timer(.7).timeout; var v=b.moto.get_node("Visuel"); var r=v._roues[0]; var d=v._direction
	var a0=r.basis.y; Input.action_press("gaz"); await create_timer(.45).timeout; var a1=r.basis.y
	print("OK   " if a1.z<a0.z-.001 else "ECHEC ","la roue tourne vers l'avant")
	await create_timer(1.0).timeout
	print("OK   " if v.ecran.valeur("vitesse")==roundi(b.moto.vitesse*3.6) and v.ecran.valeur("vitesse")>0 else "ECHEC ","compteur ",v.ecran.valeur("vitesse"))
	Input.action_release("gaz"); await _pilote(b); await _mouvements(b)
	_conduite_reelle(); await _freins(b)
	await _graphismes(b)
	await _details(b); await _compteur(b); quit()


func _dire(bon: bool, texte: String) -> void:
	print("OK   " if bon else "ECHEC ", texte)


func _compteur(b) -> void:
	var m=b.moteur; var e=b.visuel.ecran; var E=EcranCompteur
	await create_timer(3.0).timeout
	_dire(absf(m.tours-2000.0)<150.0 and e.valeur("tours")==2,"ralenti %d tours"%m.tours)
	_dire(not e.valeur("moteur") and not e.valeur("huile") and not e.valeur("gauche"),"voyants eteints apres le demarrage")
	b.placer_au_depart(); Input.action_press("gaz"); var haut=0.0
	for i in 20: await create_timer(.05).timeout; haut=maxf(haut,m.tours)
	Input.action_release("gaz"); _dire(haut>3200.0 and haut<=4200.0,"les tours montent avec le gaz : %d"%haut)
	_dire(E.barres_essence(6.0,6.0)==8 and E.barres_essence(1.5,6.0)==1 and E.barres_essence(1.6,6.0)==2,"jauge : une barre a 1,5 litre")
	b._sur_appui("cligno_gauche"); var vu={}
	for i in 16: await create_timer(.05).timeout; vu[e.valeur("gauche")]=true
	_dire(vu.size()==2 and not e.valeur("droite"),"le clignotant gauche clignote")
	b._sur_appui("cligno_droit"); await create_timer(.1).timeout
	_dire(e.valeur("droite") and not e.valeur("gauche"),"le droit remplace le gauche")
	b._sur_appui("cligno_droit"); await create_timer(.1).timeout; _dire(not e.valeur("droite"),"deuxieme appui : eteint")
	m.essence=0.00001; await create_timer(.3).timeout; _dire(m.essence>5.9,"reservoir vide : plein automatique")
	b.moto.distance=250.0; b._distance_gardee=0.0; await create_timer(.1).timeout
	_dire(e.valeur("km")=="%.1f"%(floorf((ReglagesJoueur.actuels().distance_totale+250.0)/100.0)/10.0),"kilometres "+e.valeur("km"))
	var bon=true
	for t in range(500,9500,50):
		var p=SonMoteur.melange(t); var somme=0.0
		for x in p: somme+=x*x
		bon=bon and absf(somme-1.0)<.001
	_dire(bon and SonMoteur.melange(3000.0)[1]>.999 and SonMoteur.melange(7200.0)[3]>.999,"melange des sons regulier")
	# frein + gaz : les tours montent, la moto ne bouge pas
	b.placer_au_depart(); _deux_freins(true); Input.action_press("gaz"); await create_timer(1.2).timeout
	_dire(m.tours>5000.0 and b.moto.vitesse==0.0 and b.moto.distance<.01,"frein + gaz : %d tours, %.1f m/s"%[m.tours,b.moto.vitesse])
	_deux_freins(false); await create_timer(.5).timeout; _dire(b.moto.vitesse>.5,"frein lache : elle part")
	b._sur_appui("moteur"); _dire(m.allume,"on ne coupe pas en roulant")
	Input.action_release("gaz"); _deux_freins(true); await create_timer(.8).timeout; _deux_freins(false)
	b._sur_appui("moteur"); await create_timer(1.5).timeout; _dire(not m.allume and m.tours<50.0 and e.valeur("moteur"),"moteur coupe, voyant allume")
	Input.action_press("gaz"); await create_timer(.5).timeout; _dire(b.moto.vitesse==0.0,"moteur coupe : le gaz ne fait rien"); Input.action_release("gaz")
	b._sur_appui("moteur"); await create_timer(1.5).timeout; _dire(m.allume and m.tours>1900.0,"il redemarre")
	var son=b.moto.get_node("Son"); var tous=son._numeros.size()==4
	for w in MotoChoisie.fiche.boucles: tous=tous and w.loop_end>90000
	var joue=son.get_stream_playback()
	for n in son._numeros: tous=tous and joue.is_stream_playing(n)
	_dire(tous,"les quatre boucles jouent encore")
	await _feux(b)
	b.queue_free(); await create_timer(.3).timeout


func _feux(b) -> void:
	var F=b.visuel.feux; var e=b.visuel.ecran; var a=func(): await create_timer(.1).timeout
	_dire(F._matieres.size()==FeuxScooter.LAMPES.size(),"toutes les lampes sont dans le modele")
	await a.call(); _dire(F.force("feu")==0.0 and F.force("ampoule")==0.0,"feux eteints au depart")
	b._sur_appui("feux"); await a.call(); var code=F.force("ampoule"); _dire(code>0.0 and F.force("feu_position")>0.0 and F.force("feu")==0.0 and not e.valeur("phare"),"code : devant seulement, voyant bleu eteint")
	_deux_freins(true); await a.call(); _dire(F.force("feu_stop")==1.0 and F.force("feu")==1.0,"on freine : l'arriere s'allume"); _deux_freins(false); await a.call(); _dire(F.force("feu_stop")==0.0,"frein lache : arriere eteint")
	b._sur_appui("feux"); await a.call(); _dire(F.force("ampoule")>code and e.valeur("phare"),"plein phare, voyant bleu allume")
	var r=ReglagesJoueur.actuels(); r.soir=true; await a.call(); _dire(F._faisceau.visible,"le soir, le phare eclaire la cour")
	r.soir=false; await a.call(); _dire(not F._faisceau.visible,"le jour, pas de lumiere en plus")
	for cote in ["gauche","droit"]:
		b._sur_appui("cligno_"+cote); var bon=true; var vu={}
		for i in 16:
			await create_timer(.05).timeout; var f=F.force("cligno_avant_"+cote); vu[f]=true
			bon=bon and f==F.force("cligno_arriere_"+cote) and (f>0.0)==e.valeur("gauche" if cote=="gauche" else "droite") and F.force("cligno_avant_"+("droit" if cote=="gauche" else "gauche"))==0.0
		_dire(bon and vu.size()==2,"clignotants "+cote+" avec leur voyant"); b._sur_appui("cligno_"+cote)
	Input.action_press("klaxon"); await a.call(); _dire(b.klaxon.playing and b.klaxon.stream.loop_end>30000,"klaxon tenu : il sonne"); Input.action_release("klaxon"); await a.call(); _dire(not b.klaxon.playing,"klaxon lache : silence")
	var bat=[0]; b.visuel.clignotant_battu.connect(func(_a): bat[0]+=1); b._sur_appui("cligno_droit"); await create_timer(1.5).timeout; b._sur_appui("cligno_droit"); await a.call(); var fin=bat[0]; await create_timer(.8).timeout
	_dire(fin>=4 and fin<=6 and bat[0]==fin,"le clignotant fait clic-clac, puis se tait : %d"%fin)
	b._sur_appui("moteur"); await create_timer(1.5).timeout; _dire(F.force("ampoule")==0.0 and F.force("feu")==0.0,"moteur coupe : feux eteints")
	_deux_freins(true); await a.call(); _dire(F.force("feu_stop")==1.0,"le stop marche sans moteur"); _deux_freins(false)
	b._sur_appui("moteur"); await create_timer(1.5).timeout; b._sur_appui("feux"); await a.call(); _dire(F.feux==0,"troisieme appui : eteint")


func _pilote(b) -> void:
	var p=b.visuel.pilote; var m=b.moto; var att=func(s): await create_timer(s).timeout
	var pire=func(): var e=0.0; for n in p._membres.membres: e=maxf(e,p.ecart(n)); return e
	b.placer_au_depart(); await att.call(1.0); _dire(p._pieds[0]==1.0 and p._pieds[1]==0.0,"a l'arret, un seul pied au sol"); _dire(pire.call()<.005,"arret : mains et pieds a leur place")
	b._sur_appui("boule"); await att.call(.3); _dire(m.part_boule==0.0 and not b.boutons.boule,"pas de boule a l'arret")
	Input.action_press("gaz"); var e=0.0
	for i in 36: await att.call(.05); e=maxf(e,pire.call())
	_dire(p._pieds[0]==0.0 and e<.005,"en roulant, les deux pieds sur le plancher"); _dire(p.force("gaz")>.8,"gaz : le buste recule")
	var limite=m.plafond(); b._sur_appui("boule"); await att.call(.8); _dire(b.boutons.boule and m.part_boule==1.0 and m.plafond()>limite*1.05,"boule : un peu plus vite"); _dire(pire.call()<.02,"boule : les mains tiennent")
	b._sur_appui("boule"); await att.call(.8); _dire(m.part_boule==0.0 and not b.boutons.boule,"boule : un deuxieme clic, il se releve"); b._sur_appui("boule"); await att.call(.8)
	_deux_freins(true); await att.call(.3); _dire(m.part_boule<.6 and p.force("frein")>.8,"frein : il se releve")
	Input.action_release("gaz")
	await att.call(1.5); _deux_freins(false); Input.action_press("recul"); await att.call(.8); e=0.0; var leve=[false,false]
	for i in 30:
		await att.call(.05); e=maxf(e,pire.call())
		for k in 2: leve[k]=leve[k] or p._membres.membres["jambe"+["_l","_r"][k]].cible.y>.10
	_dire(leve[0] and leve[1] and e<.03,"recul : les pieds poussent tour a tour (%d mm)"%(e*1000)); _dire(m.part_boule==0.0 and p.force("recul")>.9,"recul : il regarde derriere")
	Input.action_release("recul"); await att.call(.5); m.direction=0.0
	e=0.0
	for angle in [-.6,-.3,.3,.6]:
		b.moto.set_physics_process(false); b.visuel.tourner_guidon(angle); await att.call(.1); e=maxf(e,maxf(p.ecart("bras_l"),p.ecart("bras_r")))
	b.moto.set_physics_process(true); b.placer_au_depart(); Input.action_press("recul"); Input.action_press("droite")
	for i in 20: await att.call(.05); e=maxf(e,maxf(p.ecart("bras_l"),p.ecart("bras_r")))
	Input.action_release("recul"); Input.action_release("droite"); _dire(e<.02,"guidon braque a fond, meme en reculant : les mains tiennent (%d mm)"%(e*1000)); b.placer_au_depart()


func _mouvements(b) -> void:
	var v=b.visuel; var m=v.mouvements; var att=func(s): await create_timer(s).timeout
	var ecart=func(): var e=0.0; for k in 2: e=maxf(e,absf((v.global_transform.affine_inverse()*v._roues[k].global_position).y-v._rayons[k])); return e
	b.placer_au_depart(); await att.call(.8); _dire(m.bequille==0.0,"moteur allume : bequille pliee")
	Input.action_press("gaz"); var haut=0.0; var e=0.0
	for i in 20: await att.call(.05); haut=maxf(haut,m.arriere); e=maxf(e,ecart.call())
	var tours=[]; for k in 2: tours.append(v._roues[k].basis)
	var chemin=b.moto.distance; await process_frame; await process_frame; await process_frame; chemin=b.moto.distance-chemin
	for k in 2: tours[k]=(tours[k].inverse()*v._roues[k].basis).get_rotation_quaternion().get_angle()
	_dire(haut>.005,"gaz : l'arriere s'assoit de %d mm"%(haut*1000)); _dire(absf(tours[1]/tours[0]-.243/.229)<.02,"chaque roue tourne selon sa taille")
	Input.action_release("gaz"); _deux_freins(true); var bas=0.0
	for i in 12: await att.call(.05); bas=maxf(bas,m.avant); e=maxf(e,ecart.call())
	_deux_freins(false); _dire(bas>.015,"frein : l'avant plonge de %d mm"%(bas*1000)); _dire(e<.006,"les roues restent au sol (%.1f mm)"%(e*1000))
	await att.call(1.2); _dire(absf(m.avant)<.004 and absf(m.arriere)<.004,"a l'arret, la suspension se calme")
	b.moteur.couper(); await att.call(4.0); _dire(m.bequille==1.0 and v.rotation.z>deg_to_rad(4.5),"moteur coupe : pose sur la bequille")
	var t=m._laterale.global_transform*(m._fiche.bequille_pliee.normalized()*.235); _dire(absf(t.y-b.moto.global_position.y)<.012,"la bequille touche le sol (%.0f mm)"%((t.y-b.moto.global_position.y)*1000))
	Input.action_press("recul"); await att.call(.6); _dire(m.bequille==0.0,"recul : la bequille se plie"); Input.action_release("recul"); await att.call(.4)
	b.moteur.demarrer(); await att.call(.8); b.placer_au_depart(); await att.call(.5); _dire(m.bequille==0.0,"moteur rallume : bequille pliee")


# chiffres de la conduite, sans murs, en temps simule
func _rouler(gaz: float, av: bool, ar: bool, v0: float, duree: float) -> Array:
	var m=MotoPhysique.new(); m.reglages=load("res://moto/physique/moto_simple.tres"); m.moteur_tourne=true; m.vitesse=v0; m.gaz=gaz; m.frein_avant=av; m.frein_arriere=ar
	var t=0.0; var d=0.0; var a40=0.0
	while t<duree and (v0==0.0 or m.vitesse>0.0):
		m.avancer_vitesse(1.0/60); t+=1.0/60; d+=m.vitesse/60
		if a40==0.0 and m.vitesse*3.6>=40: a40=t
	var r=[a40,d,m.vitesse*3.6]; m.free(); return r

func _conduite_reelle() -> void:
	var r=_rouler(1.0,false,false,0.0,40.0); _dire(r[0]>3.0 and r[0]<5.0,"0 a 40 km/h en %.1f s"%r[0]); _dire(r[2]>104.0 and r[2]<112.0,"vitesse de pointe %d km/h"%r[2])
	var v=50/3.6; var deux=_rouler(0,true,true,v,30)[1]; var av=_rouler(0,true,false,v,30)[1]; var ar=_rouler(0,false,true,v,30)[1]
	_dire(deux>11.0 and deux<16.0 and deux<av and av<ar-2.0,"arret a 50 km/h : deux %.0f m, avant %.0f m, arriere %.0f m"%[deux,av,ar])
	_dire(_rouler(1.0,true,true,0.0,2.0)[2]==0.0,"plein gaz, freins serres : elle ne bouge pas")

func _deux_freins(oui: bool) -> void:
	for f in ["frein_arriere","frein_avant"]:
		if oui: Input.action_press(f)
		else: Input.action_release(f)

func _freins(b) -> void:
	var R=b.moto.get_node("SonRoues")
	var att=func(s): await create_timer(s).timeout
	var p=b.visuel.pilote; var F=b.visuel.feux
	b.placer_au_depart(); Input.action_press("gaz"); await att.call(.2); _dire(R.playing and R.force_freins==0.0,"sans freiner, pas de bruit de frein"); await att.call(.8); _dire(R.force_pneus>.05,"on entend les pneus")
	Input.action_release("gaz"); Input.action_press("frein_arriere"); await att.call(.3); _dire(R.force_freins>.05,"on entend le frein")
	_dire(b.moto.serrage==Vector2(0,1) and F.force("feu_stop")==1.0,"frein arriere seul, avec le stop"); _dire(p.force("main_l")>.8 and p.force("main_r")<.1,"seule la main gauche serre")
	Input.action_release("frein_arriere"); await att.call(.4); _deux_freins(true); await att.call(.35); _dire(b.moto.serrage==Vector2.ONE and p.force("main_r")>.8,"les deux freins ensemble"); await att.call(.8); _dire(R.force_freins==0.0 and R.force_pneus==0.0,"a l'arret, plus de bruit de roues"); _deux_freins(false); await att.call(.5)
	var m=b.visuel.mouvements; var h=[]
	for i in 20: await process_frame; h.append(m._groupe.position.y)
	_dire(h.max()-h.min()>.0006 and h.max()-h.min()<.004,"le moteur tremble au ralenti (%.1f mm)"%((h.max()-h.min())*1000)); b.placer_au_depart()


func _details(b) -> void:
	var e=b.moto.get_node("Effets"); var r=ReglagesJoueur.actuels(); r.choisir_details(ReglagesJoueur.Details.ELEVE)
	b.placer_au_depart(); b.moteur.couper(); await create_timer(1.0).timeout
	_dire(e.force_fumee==0.0 and not e._fumee.emitting,"moteur coupe : pas de fumee")
	b.moteur.demarrer(); var haut=0.0
	for i in 30: await create_timer(.05).timeout; haut=maxf(haut,e.force_fumee)
	await create_timer(3.0).timeout
	_dire(haut>.03 and haut<.15 and e.force_fumee==0.0,"fumee %.2f au demarrage, %.2f au ralenti"%[haut,e.force_fumee])
	_dire(e.force_poussiere==0.0 and e._ombre.visible,"sur le beton : pas de poussiere, ombre visible")
	b.moto.placer(Vector3(-5.6,0,-6.4),0.0); Input.action_press("gaz"); haut=0.0
	for i in 40: await create_timer(.05).timeout; haut=maxf(haut,e.force_poussiere)
	_dire(haut>.4,"sur le sable : poussiere %.2f"%haut)
	r.changer_effet("poussiere",false); r.changer_effet("fumee",false); r.changer_effet("contact",false); await process_frame; await process_frame
	_dire(e.force_poussiere==0.0 and e.force_fumee==0.0 and not e._ombre.visible,"trois boutons : tout s'eteint")
	Input.action_release("gaz"); r.choisir_details(ReglagesJoueur.Details.ELEVE); b.placer_au_depart(); b.moteur.couper(); b.moteur.demarrer()


func _graphismes(b) -> void:
	var r=ReglagesJoueur.actuels(); var v=b.visuel; var rouge
	for m in v.aspect._matieres: if m.resource_name=="rouge": rouge=m
	_dire(rouge.clearcoat_enabled and b.reflets.visible and not r.effet("retroviseurs"),"mode normal : avec les reflets")
	r.choisir_details(ReglagesJoueur.Details.ULTRA); await process_frame
	_dire(rouge.clearcoat_enabled and b.reflets.visible and v.aspect._verre.metallic_specular>.8 and b.reflets._sondes.size()>4,"tout : vernis, vitre et %d reflets"%b.reflets._sondes.size())
	var S=v.retroviseurs; var pris=func(): return S._glaces[0].get_surface_override_material(S._surface)!=null
	_dire(not pris.call(),"vue arriere : retroviseurs au repos"); v.vue_guidon(true); await process_frame; await process_frame; _dire(pris.call(),"vue guidon : retroviseurs vivants")
	r.changer_effet("retroviseurs",false); await process_frame; await process_frame; _dire(not pris.call() and r.effet("reflets") and r.details==4,"un effet eteint, les autres restent"); v.vue_guidon(false)
	r.choisir_details(ReglagesJoueur.Details.BASE); await process_frame; _dire(not rouge.clearcoat_enabled and is_equal_approx(rouge.roughness,.26),"tout eteint : matieres du modele"); var fin=v.dessin_de("Selle"); var simple=fin.lod_bias; r.choisir_details(ReglagesJoueur.Details.ELEVE); await process_frame; _dire(simple<1.0 and fin.lod_bias==1.0,"Base : scooter plus simple, Élevé : toutes ses formes")
