class_name FicheResultats
extends CanvasLayer
## Les résultats d'une course, à côté du scooter d'origine. Elle ne calcule rien : elle compare deux chronos.

signal choisi(bouton: String)
signal fermee

const RECOMMENCER := "Recommencer"
const GARAGE := "Aller au garage"
const FERMER := "Fermer"
const LARGEURS: Array[float] = [300.0, 180.0, 180.0, 180.0]

var _titre := StyleMenu.etiquette("RÉSULTATS", 38, StyleMenu.TEXTE, true)
var _montage := StyleMenu.etiquette("", 20, StyleMenu.TEXTE_DOUX)
var _grille := GridContainer.new()
var _note := StyleMenu.etiquette("", 18, StyleMenu.TEXTE_DOUX)


func _init() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	var voile := ColorRect.new()
	voile.color = Color(0, 0, 0, 0.6)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.FOND, 24))
	centre.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	cadre.add_child(colonne)
	colonne.add_child(_titre)
	for texte: Label in [_montage, _note]:
		texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texte.custom_minimum_size.x = 900.0
	colonne.add_child(_montage)
	_grille.columns = 4
	_grille.add_theme_constant_override("h_separation", 20)
	_grille.add_theme_constant_override("v_separation", 4)
	colonne.add_child(_grille)
	colonne.add_child(_note)
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 12)
	colonne.add_child(boutons)
	for nom: String in [RECOMMENCER, GARAGE, FERMER]:
		var b := StyleMenu.bouton(nom, _appuyer.bind(nom))
		b.add_theme_font_size_override("font_size", 23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boutons.add_child(b)


func ouvrir(toi: ChronoCourse, origine: ChronoCourse, pieces: Array[String], reaction: float) -> void:
	_vider()
	_titre.text = "RÉSULTATS : %d m" % int(toi.longueur)
	_montage.text = "Ton scooter est d'origine." if pieces.is_empty() else "Ton montage : %s." % _noms(pieces)
	_ligne(["", "TOI", "ORIGINE", "ÉCART"], StyleMenu.TEXTE_DOUX, 20)
	for v: int in ChronoCourse.VITESSES:
		_comparer("0 à %d km/h" % v, toi.a_vitesse.get(v, -1.0), origine.a_vitesse.get(v, -1.0), "%.2f s", false)
	for d: int in ChronoCourse.BORNES:
		if d <= toi.longueur:
			_comparer("%d m" % d, toi.a_distance.get(d, -1.0), origine.a_distance.get(d, -1.0), "%.2f s", false)
	_comparer("Vitesse max", toi.pointe, origine.pointe, "%.0f km/h", true)
	var frein := "Freinage" if toi.freinage < 0.0 else "Freinage de %d à 0" % roundi(toi.freine_de)
	_comparer(frein, toi.freinage, origine.freinage if toi.freinage >= 0.0 else -1.0, "%.1f m", false)
	_note.text = "Réaction au feu : %s, pas comptée dans les temps. Origine : calculée par le jeu, gaz à fond, pilote assis. Valeurs du jeu, pas de vraies mesures." % _ecrire(reaction, "%.2f s")
	if toi.freinage < 0.0:
		_note.text += " Freinage pas mesuré : serre les freins après l'arrivée, jusqu'à l'arrêt."
	visible = true


func _vider() -> void:
	for ancien: Node in _grille.get_children():
		_grille.remove_child(ancien)
		ancien.queue_free()


func _noms(pieces: Array) -> String:
	return ", ".join(pieces.map(func(id: String) -> String: return Ameliorations.trouver(id)["nom"].get_slice(" (", 0)))


func fermer() -> void:
	if visible:
		visible = false
		fermee.emit()


func _appuyer(nom: String) -> void:
	fermer()
	if nom != FERMER:
		choisi.emit(nom)


## Vert : mieux que l'origine. Rouge : moins bien.
func _comparer(nom: String, toi: float, origine: float, forme: String, plus_haut_est_mieux: bool) -> void:
	var ecart := "—"
	var couleur := StyleMenu.TEXTE_DOUX
	if toi >= 0.0 and origine >= 0.0:
		var pas := 1.0 if forme.begins_with("%.0f") else 0.1 if forme.begins_with("%.1f") else 0.01
		var difference := snappedf(toi, pas) - snappedf(origine, pas)         # l'écart des chiffres affichés
		ecart = _ecrire(absf(difference), forme)
		if absf(difference) >= pas / 2.0:
			ecart = ("+" if difference > 0.0 else "−") + ecart
			couleur = StyleMenu.VERT if (difference > 0.0) == plus_haut_est_mieux else StyleMenu.ROUGE
	_ligne([nom, _ecrire(toi, forme), _ecrire(origine, forme), ecart], StyleMenu.TEXTE, 25, couleur)


func _ecrire(valeur: float, forme: String) -> String:
	return "—" if valeur < 0.0 else (forme % valeur).replace(".", ",")


func _ligne(textes: Array[String], couleur: Color, taille: int, derniere := StyleMenu.TEXTE_DOUX) -> void:
	for i in 4:
		var l := StyleMenu.etiquette(textes[i], taille, derniere if i == 3 else couleur)
		l.custom_minimum_size.x = LARGEURS[i]
		if i > 0:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_grille.add_child(l)
