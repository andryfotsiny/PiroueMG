class_name ReglagesJoueur
extends Resource
## Les choix du joueur, gardés dans le téléphone d'une partie à l'autre.

enum Qualite { BASSE, MOYENNE, HAUTE }
enum Taille { PETITS, NORMAUX, GRANDS }
enum Sensibilite { DOUCE, NORMALE, VIVE }

const FICHIER := "user://reglages.tres"
const NOM_PILOTE := "Pilote"
const NETTETE := [0.7, 1.0, 1.0]                 # part de la taille de l'écran calculée en 3D
const LISSAGE := [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X]
const OMBRES := [1024, 2048, 2048]               # finesse des ombres, en points
const ECHELLE_BOUTONS := [0.85, 1.0, 1.3]
const ANGLE_GYROSCOPE := [38.0, 27.0, 18.0]      # degrés à pencher pour tourner à fond

@export var qualite := Qualite.MOYENNE
@export_range(0.0, 1.0) var volume := 0.8
@export var taille_boutons := Taille.NORMAUX
@export var gaucher := false                     # gaz à gauche, direction à droite
@export var places: Dictionary[String, Vector2] = {}      # touche déplacée -> son milieu, en part de l'écran
@export var tailles: Dictionary[String, float] = {}      # touche -> taille (1 = normale)
@export var soir := false:                       # balade à la nuit tombante ; prévient l'ambiance et le scooter
	set(v):
		soir = v
		emit_changed()
@export var gyroscope := false                   # tourner en penchant le téléphone
@export var sensibilite := Sensibilite.NORMALE
@export var nom_pilote := NOM_PILOTE
@export var distance_totale := 0.0               # mètres, toutes les balades ensemble
@export var essence := 6.0                       # litres dans le réservoir

static var _actuels: ReglagesJoueur


static func actuels() -> ReglagesJoueur:
	if _actuels == null:
		if ResourceLoader.exists(FICHIER):
			_actuels = ResourceLoader.load(FICHIER) as ReglagesJoueur
		if _actuels == null:                     # premier lancement, ou fichier abîmé
			_actuels = ReglagesJoueur.new()
	return _actuels


func enregistrer() -> void:
	var erreur := ResourceSaver.save(self, FICHIER)
	if erreur != OK:
		push_warning("Réglages non enregistrés : %s" % error_string(erreur))


func appliquer(ecran: Viewport) -> void:
	ecran.scaling_3d_scale = NETTETE[qualite]
	ecran.msaa_3d = LISSAGE[qualite]
	RenderingServer.directional_shadow_atlas_set_size(OMBRES[qualite], true)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.0)


func echelle_boutons() -> float:
	return ECHELLE_BOUTONS[taille_boutons]


func angle_gyroscope() -> float:
	return ANGLE_GYROSCOPE[sensibilite]


static func texte_distance(metres: float) -> String:
	if metres < 1000.0:
		return "%d m" % int(metres)
	return ("%.2f km" % (metres / 1000.0)).replace(".", ",")
