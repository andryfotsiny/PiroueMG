class_name PanneauPerformances
extends PanelContainer
## À droite de l'écran : performances et fiche technique, avant et après l'amélioration choisie.

const LARGEUR := 330.0
const VITESSE_BARRE := 110.0             # km/h : barre pleine
const TEMPS_BARRE := 4.0                 # s de 0 à 60 : barre pleine
const ARRET_BARRE := 11.0                # m : barre pleine
const WATTS_PAR_CHEVAL := 735.5

var _barres: Array[BarreComparaison] = []
var _fiche: Array[Label] = []
var _technique: Array[Control] = []      # le bas du panneau : au repos ...
var _direct: Array[Control] = []         # ... et pendant un essai
var _mesures: Array[Label] = []


func _init() -> void:
	custom_minimum_size.x = LARGEUR
	add_theme_stylebox_override("panel", StyleMenu.boite(Color(0.08, 0.065, 0.07, 0.78), 16))


func _ready() -> void:
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 4)
	add_child(colonne)
	colonne.add_child(StyleMenu.etiquette("PERFORMANCES", 21))
	for nom: String in ["Vitesse", "0 à 60 km/h", "Arrêt à 50 km/h"]:
		var barre := BarreComparaison.new(nom)
		_barres.append(barre)
		colonne.add_child(barre)
	_technique = _creer_cases(colonne, "FICHE TECHNIQUE", ["Cylindrée", "Poids", "Puissance (roue)", "Moteur"], _fiche)
	_direct = _creer_cases(colonne, "EN DIRECT (estimé)",
			["Couple", "Puissance (moteur)", "Accélération", "Consommation", "Température", "État du moteur"], _mesures)
	raccourcir(false)


## Un titre et des cases sur deux colonnes. Les valeurs à remplir vont dans « valeurs ».
func _creer_cases(colonne: Control, texte: String, noms: Array[String], valeurs: Array[Label]) -> Array[Control]:
	var titre := StyleMenu.etiquette(texte, 21)
	colonne.add_child(titre)
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 2)
	colonne.add_child(grille)
	for nom: String in noms:
		var case := VBoxContainer.new()
		case.add_theme_constant_override("separation", -4)
		case.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		case.add_child(StyleMenu.etiquette(nom, 16, StyleMenu.TEXTE_DOUX))
		var valeur := StyleMenu.etiquette("1 cylindre, 4 temps", 17)
		case.add_child(valeur)
		valeurs.append(valeur)
		grille.add_child(case)
	return [titre, grille]


## Pendant un essai, les mesures en direct prennent la place de la fiche technique.
func raccourcir(oui: bool) -> void:
	for partie: Control in _technique:
		partie.visible = not oui
	for partie: Control in _direct:
		partie.visible = oui


func montrer_direct(textes: Array[String], trop_chaud: bool) -> void:
	for i in textes.size():
		_mesures[i].text = textes[i].replace(".", ",").replace("-", "−")
	_mesures[-1].add_theme_color_override("font_color", StyleMenu.ROSE if trop_chaud else StyleMenu.TEXTE)


func montrer(avant: ReglagesMoto, apres: ReglagesMoto) -> void:
	var a := BancEssai.mesurer(avant)
	var b := BancEssai.mesurer(apres)
	_barres[0].montrer(Vector2(a["vitesse"], b["vitesse"]) / VITESSE_BARRE, _texte("%.0f", a["vitesse"], b["vitesse"], "km/h"))
	_barres[1].montrer(Vector2(TEMPS_BARRE / a["temps"], TEMPS_BARRE / b["temps"]), _texte("%.1f", a["temps"], b["temps"], "s"))
	_barres[2].montrer(Vector2(ARRET_BARRE / a["arret"], ARRET_BARRE / b["arret"]), _texte("%.1f", a["arret"], b["arret"], "m"))
	_ecrire(0, "%.0f", avant.cylindree, apres.cylindree, "cm³")
	_ecrire(1, "%.1f", -avant.poids, -apres.poids, "kg")
	_ecrire(2, "%.1f", avant.puissance / WATTS_PAR_CHEVAL, apres.puissance / WATTS_PAR_CHEVAL, "ch")


## Vert quand la nouvelle valeur est meilleure. Le poids arrive en négatif : moins lourd, c'est mieux.
func _ecrire(i: int, forme: String, avant: float, apres: float, unite: String) -> void:
	_fiche[i].text = _texte(forme, absf(avant), absf(apres), unite)
	_fiche[i].add_theme_color_override("font_color", StyleMenu.VERT if apres > avant else StyleMenu.TEXTE)


func _texte(forme: String, avant: float, apres: float, unite: String) -> String:
	var textes := [forme % avant, forme % apres]
	var texte: String = textes[0] if textes[0] == textes[1] else "%s → %s" % textes
	return texte.replace(".", ",") + " " + unite
