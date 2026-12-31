class_name PageConduite
extends PanneauMenu
## Le niveau de conduite, puis la caméra : sa hauteur derrière le scooter, ses mouvements, et la vibration quand on roule vite. S'applique tout de suite.

var _reglages := ReglagesJoueur.actuels()


func _init() -> void:
	super("NIVEAU ET CAMÉRA")


func _ready() -> void:
	ajouter_ligne("Niveau", choix(["Débutant", "Réaliste"], _reglages.niveau,
			func(i: int) -> void: _reglages.niveau = i as ReglagesJoueur.Niveau))
	contenu.add_child(StyleMenu.etiquette(
			"Débutant : il tombe seulement dans un choc fort, et l'ABS est toujours mis.", 22, StyleMenu.TEXTE_DOUX))
	ajouter_ligne("ABS (en Réaliste)", choix(["Non", "Oui"], int(_reglages.avec_abs),
			func(i: int) -> void: _reglages.avec_abs = i == 1))
	contenu.add_theme_constant_override("separation", 12)
	ajouter_ligne("Distance caméra", choix(["Proche", "Normale", "Loin"], _reglages.distance_camera,
			func(i: int) -> void: _reglages.distance_camera = i as ReglagesJoueur.Distance))
	ajouter_ligne("Hauteur caméra", choix(["Basse", "Normale", "Haute"], _reglages.hauteur_camera,
			func(i: int) -> void: _reglages.hauteur_camera = i as ReglagesJoueur.Hauteur))
	ajouter_ligne("Mouvement caméra", choix(["Non", "Doux", "Fort"], _reglages.mouvement_camera,
			func(i: int) -> void: _reglages.mouvement_camera = i as ReglagesJoueur.Mouvement))
	ajouter_ligne("Vibration", choix(["Non", "Petite", "Forte"], _reglages.vibration,
			func(i: int) -> void: _reglages.vibration = i as ReglagesJoueur.Vibration))
	contenu.add_child(StyleMenu.etiquette(
			"Mal au cœur ? Choisis Doux ou Non. Caméra basse : la route semble aller plus vite.", 22, StyleMenu.TEXTE_DOUX))
