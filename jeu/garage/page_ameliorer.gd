class_name PageAmeliorer
extends Control
## L'écran du garage, posé par-dessus le scooter : l'amélioration choisie en haut à gauche, les performances à droite,
## les familles et les cartes en bas. Pendant un essai, il ne reste que le compteur et les performances.
## La page ne touche pas à la moto : elle demande un essai, ou annonce que le montage a changé.

signal essai_demande(montage: Array[String], nom: String)
signal depart_demande(montage: Array[String], piece: String)      # partir rouler avec ce montage
signal arret_demande
signal montage_change
signal piece_regardee(id: String)        # vide : rien à montrer à côté du scooter
signal quitter

const LARGEUR_TITRE := 430.0
const MONTAGES := "montages"             # la dernière famille : les scooters gardés
const NOMBRE_MONTAGES := 3
const GARDER := "Garder ce montage"

var choisie := ""
var cartes := {}                         # amélioration -> carte
var materiel := ListeMateriel.new()
var performances := PanneauPerformances.new()
var resultat := StyleMenu.etiquette("", 22, StyleMenu.VERT)

var _base: ReglagesMoto
var _reglages := ReglagesJoueur.actuels()
var _categorie := ""
var _familles := {}                      # famille -> bouton
var _fiche_piece := VBoxContainer.new()
var _bas := VBoxContainer.new()
var _compteur := VBoxContainer.new()
var _rangee := HBoxContainer.new()
var _famille := StyleMenu.etiquette("", 20)
var _nom := StyleMenu.etiquette("", 44, StyleMenu.TEXTE, true)
var _texte := StyleMenu.etiquette("", 21)
var _essayer: Button
var _monter: Button
var _autre: Button                       # échappement : ses cotes ; montage : le garder
var _options := ChoixEchappement.new()
var _cotes := FicheCotes.new()
var _numero := 0                         # montage choisi : 0 = scooter d'origine
var _banc: Button
var _voir_materiel: Button
var _en_test: Array[String] = []         # le montage au banc, pendant l'essai
var _arreter: Button
var _nom_essai := StyleMenu.etiquette("", 32, StyleMenu.TEXTE, true)
var _vitesse := StyleMenu.etiquette("0", 150, StyleMenu.TEXTE, true)
var _detail := StyleMenu.etiquette("", 28)


func _init(base: ReglagesMoto) -> void:
	_base = base
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_ombres()
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote: String in ["left", "right"]:
		marges.add_theme_constant_override("margin_" + cote, 70)      # place pour la caméra du téléphone
	for cote: String in ["top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 18)
	add_child(marges)
	var colonne := VBoxContainer.new()
	marges.add_child(colonne)
	var haut := HBoxContainer.new()
	haut.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonne.add_child(haut)
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size.x = LARGEUR_TITRE
	haut.add_child(gauche)
	gauche.add_child(_fiche_piece)
	gauche.add_child(_compteur)
	_creer_fiche()
	_creer_compteur()
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(vide)
	haut.add_child(_creer_droite())
	colonne.add_child(_bas)
	_creer_bas()
	for boite: Node in find_children("*", "Container", true, false):
		if boite != performances:                    # le doigt traverse et tourne autour du scooter
			(boite as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(materiel)
	materiel.choisi.connect(func(_bouton: String) -> void: _garder_essai())
	montrer_essai(false)
	choisir_famille(_familles.keys()[0])


## Retour d'un essai sur la route : la page se rouvre sur la pièce essayée.
func rouvrir(id: String) -> void:
	if not Ameliorations.trouver(id).is_empty():
		choisir_famille(Ameliorations.famille(id))
		choisir(id)


## Un voile sombre à gauche et en bas : le texte reste lisible devant le décor.
func _ombres() -> void:
	for bas: bool in [false, true]:
		var degrade := Gradient.new()
		degrade.set_color(0, Color(0.05, 0.04, 0.045, 0.80))
		degrade.set_color(1, Color(0.05, 0.04, 0.045, 0.0))
		var image := GradientTexture2D.new()
		image.gradient = degrade
		image.width = 64
		image.height = 64
		image.fill_from = Vector2(0, 1) if bas else Vector2.ZERO
		image.fill_to = Vector2.ZERO if bas else Vector2(1, 0)
		var voile := TextureRect.new()
		voile.texture = image
		voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		voile.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if bas else Control.PRESET_LEFT_WIDE)
		if bas:
			voile.offset_top = -300
		else:
			voile.offset_right = 640
		add_child(voile)


func _creer_fiche() -> void:
	_fiche_piece.add_theme_constant_override("separation", 6)
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.ROSE, 7))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_child(_famille)
	_fiche_piece.add_child(badge)
	for l: Label in [_nom, _texte, resultat]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fiche_piece.add_child(l)
	_nom.add_theme_constant_override("line_spacing", -8)
	_fiche_piece.add_child(_options)
	_fiche_piece.move_child(_options, resultat.get_index())
	_options.change.connect(choisir)
	_options.refuse.connect(_annoncer)
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 12)
	_fiche_piece.add_child(boutons)
	_monter = _bouton("", _changer_montage)
	_monter.add_theme_stylebox_override("normal", StyleMenu.boite(StyleMenu.ROSE, 14))
	_monter.add_theme_stylebox_override("hover", StyleMenu.boite(StyleMenu.ROSE, 14))
	_essayer = _bouton("Essayer", func() -> void: depart_demande.emit(_montage_regarde(), "" if _categorie == MONTAGES else choisie))
	_autre = _bouton("", _faire_autre)
	for b: Button in [_monter, _essayer, _autre]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boutons.add_child(b)


func _creer_compteur() -> void:
	_compteur.add_theme_constant_override("separation", -10)
	_compteur.add_child(_nom_essai)
	_compteur.add_child(_vitesse)
	_compteur.add_child(_detail)
	var espace := Control.new()
	espace.custom_minimum_size.y = 34
	_compteur.add_child(espace)
	_arreter = _bouton("Arrêter", func() -> void: arret_demande.emit())
	_compteur.add_child(_arreter)


func _creer_droite() -> Control:
	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 8)
	var tete := HBoxContainer.new()
	droite.add_child(tete)
	tete.add_theme_constant_override("separation", 8)
	var km := StyleMenu.etiquette("%s" % ReglagesJoueur.texte_distance(_reglages.distance_totale), 19)
	km.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(km)
	_voir_materiel = _bouton("Matériel", montrer_materiel, 128)
	tete.add_child(_voir_materiel)
	tete.add_child(_bouton("Retour", func() -> void: quitter.emit(), 100))
	droite.add_child(performances)
	droite.add_child(_cotes)
	_banc = _bouton("Banc d'essai", _demander_essai)
	droite.add_child(_banc)
	return droite


func _creer_bas() -> void:
	_bas.add_theme_constant_override("separation", 8)
	var familles := HBoxContainer.new()
	familles.alignment = BoxContainer.ALIGNMENT_CENTER
	familles.add_theme_constant_override("separation", 4)
	_bas.add_child(familles)
	var groupe := ButtonGroup.new()
	for nom: String in Ameliorations.donnees()["categories"] + [MONTAGES]:
		if nom != MONTAGES and Ameliorations.de_la_categorie(nom).is_empty():
			continue
		var b := _bouton(nom.capitalize(), choisir_famille.bind(nom))
		b.custom_minimum_size.y = 50
		b.toggle_mode = true
		b.button_group = groupe
		b.add_theme_stylebox_override("normal", StyleMenu.boite(Color(1, 1, 1, 0.0), 12))
		for etat: String in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.TEXTE, 12))
			b.add_theme_color_override("font_%s_color" % etat, StyleMenu.ROSE)
		familles.add_child(b)
		_familles[nom] = b
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	_bas.add_child(ligne)
	_rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	_rangee.add_theme_constant_override("separation", 8)
	_rangee.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(_fleche(-1))
	ligne.add_child(_rangee)
	ligne.add_child(_fleche(1))


func _bouton(texte: String, action: Callable, largeur := 0.0) -> Button:
	var b := StyleMenu.bouton(texte, action, largeur)
	b.custom_minimum_size.y = 58
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", StyleMenu.boite(Color(0.25, 0.21, 0.22, 0.9), 12))
	b.add_theme_stylebox_override("disabled", StyleMenu.boite(Color(0.16, 0.13, 0.14, 0.85), 12))
	return b


## Passe à la famille d'avant ou d'après.
func _fleche(sens: int) -> Button:
	var b := _bouton("‹" if sens < 0 else "›", func() -> void:
		var noms := _familles.keys()
		choisir_famille(noms[posmod(noms.find(_categorie) + sens, noms.size())]), 46)
	b.add_theme_font_size_override("font_size", 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func choisir_famille(nom: String) -> void:
	_categorie = nom
	for autre: String in _familles:                  # sans signal, Godot n'éteint pas les autres tout seul
		(_familles[autre] as Button).set_pressed_no_signal(autre == nom)
	for ancienne: Node in _rangee.get_children():
		_rangee.remove_child(ancienne)
		ancienne.queue_free()
	cartes.clear()
	if nom == MONTAGES:
		for i in NOMBRE_MONTAGES + 1:
			_ajouter_carte(str(i), {"piece": "montage", "nom": _nom_montage(i)}, _choisir_montage.bind(i))
		_choisir_montage(0)
		return
	for a: Dictionary in Ameliorations.de_la_categorie(nom):
		_ajouter_carte(a["id"], a, _toucher_carte.bind(a["id"]))
	_toucher_carte(cartes.keys()[0])


func _ajouter_carte(id: String, a: Dictionary, action: Callable) -> void:
	var carte := CartePiece.new(a)
	carte.pressed.connect(action)
	_rangee.add_child(carte)
	cartes[id] = carte


## Un échappement déjà monté s'ouvre avec les options choisies, pas avec celles du carton.
func _toucher_carte(id: String) -> void:
	for montee: String in _reglages.pieces_montees:
		if Echappements.est_un(montee) and Echappements.de_base(montee) == id:
			id = montee
	choisir(id)


func choisir(id: String) -> void:
	choisie = id
	_actualiser()
	_annoncer("")


func _annoncer(texte: String) -> void:
	resultat.text = texte
	resultat.visible = texte != ""
	_texte.visible = texte == "" or not _options.visible     # les options prennent de la place : l'un ou l'autre


func cotes_visibles() -> bool:
	return _cotes.visible


## Les cotes prennent la place des performances.
func _montrer_cotes(oui: bool) -> void:
	_cotes.visible = oui
	performances.visible = not oui
	_banc.visible = not oui and _bas.visible


func _actualiser() -> void:
	if _categorie == MONTAGES:
		_actualiser_montage()
		return
	_actualiser_piece()


func _actualiser_piece() -> void:
	var montees := _reglages.pieces_montees
	for id: String in cartes:
		var raison := Ameliorations.manque(montees, id, _reglages.distance_totale)
		(cartes[id] as CartePiece).montrer(id == _carte_de(choisie), _est_montee(id), "" if raison == "" else raison.get_slice(" roul", 0).trim_prefix("Il faut ") if "km" in raison else "bloquée")
	var apres := Ameliorations.appliquer(_base, Ameliorations.monter(montees, choisie))
	var pot := Echappements.est_un(choisie)
	var a := Echappements.amelioration(choisie, apres.cylindree) if pot else Ameliorations.trouver(choisie)
	piece_regardee.emit(choisie if pot else "")
	_options.montrer(choisie if pot else "", montees)
	_autre.visible = pot
	_autre.text = "Cotes"
	_montrer_cotes(_cotes.visible and pot)
	if pot:
		_cotes.montrer(a["nom"], Echappements.cotes(choisie), a["etiquette"])
	var autres := Ameliorations.autres_effets(a)
	_famille.text = _categorie.capitalize() + (" · " + a["marque"] if a.has("marque") and a["marque"] != a["carte"] else "") + " · " + ReglagesJoueur.texte_distance(_reglages.distance_piece(choisie))
	_nom.text = a["carte"] if pot else a["nom"]
	_texte.text = a["fiche"] + ("" if autres == "" else " Effet : %s." % autres)
	var deja := choisie in montees or (choisie == Echappements.ORIGINE and _est_montee(choisie))
	var manque := "" if deja else Ameliorations.manque(montees, choisie, _reglages.distance_totale)
	_monter.text = "Enlever" if deja else "Monter"
	_monter.disabled = manque != ""
	_essayer.disabled = manque != ""
	_banc.disabled = manque != ""
	if choisie == Echappements.ORIGINE:
		_monter.text = "Monté" if deja else "Remettre"
		_monter.disabled = deja
	if manque != "":
		_texte.text += "\n%s pour la monter." % manque if "km" in manque else "\n%s." % manque
	performances.montrer(Ameliorations.appliquer(_base, Ameliorations.enlever(montees, choisie)),
			apres)


## La carte d'un échappement est celle de son modèle, quelles que soient ses options.
func _carte_de(id: String) -> String:
	return Echappements.de_base(id) if Echappements.est_un(id) else id


func _est_montee(carte: String) -> bool:
	var montees := _reglages.pieces_montees
	if carte == Echappements.ORIGINE:
		return not montees.any(Echappements.est_un)
	return montees.any(func(id: String) -> bool: return _carte_de(id) == carte)


func _nom_montage(i: int) -> String:
	return "Montage %d" % i if i > 0 else "Origine"


func _choisir_montage(i: int) -> void:
	_numero = i
	_actualiser()
	_annoncer("")


## Un montage gardé, comparé au scooter d'origine. Vide, il montre le scooter comme il est maintenant.
func _actualiser_montage() -> void:
	var montees := _reglages.pieces_montees
	var garde := _numero == 0 or _reglages.montages.has(_numero)
	var pieces := _reglages.montage(_numero) if garde else montees
	for i in cartes.size():
		var plein := i == 0 or _reglages.montages.has(i)
		(cartes[str(i)] as CartePiece).montrer(i == _numero, plein and Ameliorations.memes(_reglages.montage(i), montees), "" if plein else "vide")
	piece_regardee.emit("")
	_options.montrer("", montees)
	_montrer_cotes(false)
	_famille.text = "Montages"
	_nom.text = _nom_montage(_numero)
	var noms := pieces.map(func(id: String) -> String: return Ameliorations.trouver(id)["nom"].get_slice(" (", 0))
	_texte.text = "Aucune pièce changée : le scooter comme il sort du magasin." if noms.is_empty() else ", ".join(noms) + "."
	if not garde:
		_texte.text = "Vide. « Garder ici » garde ton scooter comme il est maintenant."
	_monter.text = "Revenir à l'origine" if _numero == 0 else "Monter"
	_monter.disabled = not garde or Ameliorations.memes(pieces, montees)
	_essayer.disabled = false
	_banc.disabled = false
	_autre.visible = _numero > 0
	_autre.text = "Garder ici"
	performances.montrer(_base, Ameliorations.appliquer(_base, pieces))


## Le troisième bouton. Remplacer un montage déjà gardé demande un deuxième appui.
func _faire_autre() -> void:
	if _categorie != MONTAGES:
		_montrer_cotes(not _cotes.visible)
		return
	if _reglages.montages.has(_numero) and _autre.text != "Remplacer ?":
		_autre.text = "Remplacer ?"
		return
	_reglages.montages[_numero] = _reglages.pieces_montees.duplicate()
	_reglages.enregistrer()
	_actualiser()
	_annoncer("Gardé dans %s." % _nom_montage(_numero))


## Mon scooter, avec la pièce ou le montage regardé.
func _montage_regarde() -> Array[String]:
	if _categorie == MONTAGES:
		return _reglages.montage(_numero) if _numero == 0 or _reglages.montages.has(_numero) else _reglages.pieces_montees
	return Ameliorations.monter(_reglages.pieces_montees, choisie)


func _demander_essai() -> void:
	_en_test = _montage_regarde()
	var nom: String = _nom_montage(_numero) if _categorie == MONTAGES else Ameliorations.trouver(choisie)["nom"]
	essai_demande.emit(_en_test, "Mon scooter" if Ameliorations.memes(_en_test, _reglages.pieces_montees) else nom)


## Au repos, la pièce regardée n'est pas encore sur le scooter : la liste montre seulement ce qui est monté.
func montrer_materiel() -> void:
	var montees := _reglages.pieces_montees
	var pieces := _en_test if _compteur.visible else montees
	var boutons: Array[String] = []
	if not Ameliorations.memes(pieces, montees):
		boutons.append(GARDER)
	materiel.ouvrir(pieces, montees, boutons)


func _garder_essai() -> void:
	_reglages.pieces_montees = _en_test.duplicate()
	_reglages.enregistrer()


func _changer_montage() -> void:
	var montees := _reglages.pieces_montees
	var parties: Array[String] = []
	if _categorie == MONTAGES:
		_reglages.pieces_montees = _reglages.montage(_numero)
	elif choisie in montees:
		_reglages.pieces_montees = Ameliorations.enlever(montees, choisie)
		for id: String in montees:
			if id != choisie and id not in _reglages.pieces_montees:
				parties.append(Ameliorations.trouver(id)["nom"])
	else:
		_reglages.pieces_montees = Ameliorations.monter(montees, choisie)
	_reglages.enregistrer()
	_actualiser()
	_annoncer("" if parties.is_empty() else "Enlevé aussi : %s." % ", ".join(parties))
	montage_change.emit()


## Pendant l'essai, les cartes laissent la place au scooter et au compteur.
func montrer_essai(oui: bool, nom := "") -> void:
	_nom_essai.text = nom
	_compteur.visible = oui
	_fiche_piece.visible = not oui
	_annoncer(resultat.text)
	_bas.visible = not oui
	if not oui and choisie != "" and is_inside_tree() and not cartes.is_empty():      # le montage a pu être gardé pendant l'essai
		_actualiser()
	_montrer_cotes(false)
	performances.raccourcir(oui)


func montrer_compteur(kmh: float, tours: float, conseil: String, freine: bool) -> void:
	_vitesse.text = str(roundi(kmh))
	_detail.text = "km/h     %d tours\n%s" % [roundi(tours / 50.0) * 50, conseil]
	_arreter.disabled = freine
