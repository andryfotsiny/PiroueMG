class_name PageCamera
extends PanneauMenu
## Caméra : sa hauteur derrière le scooter, et la vibration quand on roule vite. S'applique tout de suite.

var _reglages := ReglagesJoueur.actuels()


func _init() -> void:
	super("CAMÉRA")


func _ready() -> void:
	ajouter_ligne("Hauteur", choix(["Basse", "Normale", "Haute"], _reglages.hauteur_camera,
			func(i: int) -> void: _reglages.hauteur_camera = i as ReglagesJoueur.Hauteur))
	ajouter_ligne("Vibration", choix(["Non", "Petite", "Forte"], _reglages.vibration,
			func(i: int) -> void: _reglages.vibration = i as ReglagesJoueur.Vibration))
	contenu.add_child(StyleMenu.etiquette(
			"Plus la caméra est basse, plus la route semble aller vite.", 22, StyleMenu.TEXTE_DOUX))
