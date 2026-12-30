class_name PageAmeliorer
extends Control
## L'écran du garage, posé par-dessus le scooter : l'amélioration choisie en haut à gauche, les performances à droite,
## les familles et les cartes en bas. Pendant un essai, il ne reste que le compteur et les performances.
## La page ne touche pas à la moto : elle demande un essai, ou annonce que le montage a changé.

signal essai_demande(montage: Array[String], nom: String)
signal arret_demande
signal montage_change
signal quitter

const LARGEUR_TITRE := 430.0

var choisie := ""
var cartes := {}                         # amélioration -> carte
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
var _mon_scooter: Button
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
	montrer_essai(false)
	choisir_famille(_familles.keys()[0])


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
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 12)
	_fiche_piece.add_child(boutons)
	_monter = _bouton("", _changer_montage)
	_monter.add_theme_stylebox_override("normal", StyleMenu.boite(StyleMenu.ROSE, 14))
	_monter.add_theme_stylebox_override("hover", StyleMenu.boite(StyleMenu.ROSE, 14))
	_essayer = _bouton("Essayer", _demander_essai)
	for b: Button in [_monter, _essayer]:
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
	var km := StyleMenu.etiquette("%s roulés" % ReglagesJoueur.texte_distance(_reglages.distance_totale), 21)
	km.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(km)
	tete.add_child(_bouton("Retour", func() -> void: quitter.emit(), 130))
	droite.add_child(performances)
	_mon_scooter = _bouton("Essayer mon scooter", func() -> void:
		essai_demande.emit(_reglages.pieces_montees, "Mon scooter"))
	droite.add_child(_mon_scooter)
	return droite


func _creer_bas() -> void:
	_bas.add_theme_constant_override("separation", 8)
	var familles := HBoxContainer.new()
	familles.alignment = BoxContainer.ALIGNMENT_CENTER
	familles.add_theme_constant_override("separation", 4)
	_bas.add_child(familles)
	var groupe := ButtonGroup.new()
	for nom: String in Ameliorations.donnees()["categories"]:
		if Ameliorations.de_la_categorie(nom).is_empty():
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
	(_familles[nom] as Button).set_pressed_no_signal(true)
	for ancienne: Node in _rangee.get_children():
		_rangee.remove_child(ancienne)
		ancienne.queue_free()
	cartes.clear()
	for a: Dictionary in Ameliorations.de_la_categorie(nom):
		var carte := CartePiece.new(a)
		carte.pressed.connect(choisir.bind(a["id"]))
		_rangee.add_child(carte)
		cartes[a["id"]] = carte
	choisir(cartes.keys()[0])


func choisir(id: String) -> void:
	choisie = id
	resultat.text = ""
	resultat.visible = false
	_actualiser()


func _actualiser() -> void:
	var montees := _reglages.pieces_montees
	for id: String in cartes:
		var km: float = Ameliorations.trouver(id)["km"]
		var ferme := _reglages.distance_totale < km * 1000.0
		(cartes[id] as CartePiece).montrer(id == choisie, id in montees, "%d km" % int(km) if ferme else "")
	var a := Ameliorations.trouver(choisie)
	var autres := Ameliorations.autres_effets(a)
	_famille.text = _categorie.capitalize()
	_nom.text = a["nom"]
	_texte.text = a["fiche"] + ("" if autres == "" else " Effet : %s." % autres)
	var deja := choisie in montees
	var manque := "" if deja else Ameliorations.manque(montees, choisie, _reglages.distance_totale)
	_monter.text = "Enlever" if deja else "Monter"
	_monter.disabled = manque != ""
	if manque != "":
		_texte.text += "\n%s pour la monter." % manque if "km" in manque else "\n%s." % manque
	performances.montrer(Ameliorations.appliquer(_base, Ameliorations.enlever(montees, choisie)),
			Ameliorations.appliquer(_base, Ameliorations.monter(montees, choisie)))


func _demander_essai() -> void:
	essai_demande.emit(Ameliorations.monter(_reglages.pieces_montees, choisie), Ameliorations.trouver(choisie)["nom"])


func _changer_montage() -> void:
	var montees := _reglages.pieces_montees
	_reglages.pieces_montees = Ameliorations.enlever(montees, choisie) if choisie in montees \
			else Ameliorations.monter(montees, choisie)
	_reglages.enregistrer()
	_actualiser()
	montage_change.emit()


## Pendant l'essai, les cartes laissent la place au scooter et au compteur.
func montrer_essai(oui: bool, nom := "") -> void:
	_nom_essai.text = nom
	_compteur.visible = oui
	_fiche_piece.visible = not oui
	resultat.visible = resultat.text != ""
	_mon_scooter.visible = not oui
	_bas.visible = not oui


func montrer_compteur(kmh: float, tours: float, secondes: float, freine: bool) -> void:
	_vitesse.text = str(roundi(kmh))
	_detail.text = "km/h     %d tours\n%s s" % [roundi(tours / 50.0) * 50, ("%.1f" % secondes).replace(".", ",")]
	_arreter.disabled = freine
