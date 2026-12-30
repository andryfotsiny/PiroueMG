class_name ReglagesJoueur
extends Resource
## Les choix du joueur, gardés dans le téléphone d'une partie à l'autre.

enum Mode { ETEINT, NORMAL, TOUT, AU_CHOIX }
enum Taille { PETITS, NORMAUX, GRANDS }
enum Sensibilite { DOUCE, NORMALE, VIVE }

const FICHIER := "user://reglages.tres"
const NOM_PILOTE := "Pilote"
const NETTETE_BASSE := 0.7                       # part de la taille de l'écran calculée en 3D, image nette éteinte
const EFFETS := {                                # effet -> nom dans le menu, poids mesuré sur le S22
	"ombres": ["Ombres du soleil", "léger"],
	"reflets": ["Reflets du scooter", "moyen"],
	"retroviseurs": ["Rétroviseurs vivants", "léger"],
	"lueurs": ["Lueur des lampes", "léger"],
	"fumee": ["Fumée du pot", "léger"],             # ces trois-là : mesurés ensemble
	"poussiere": ["Poussière sur le sable", "léger"],
	"contact": ["Ombre sous les roues", "léger"],
	"relief": ["Relief des murs", "léger"],
	"lissage": ["Bords lisses", "léger"],
	"nettete": ["Image nette", "lourd"],
}
const EFFETS_NORMAUX := ["ombres", "reflets", "fumee", "poussiere", "contact", "relief", "lissage", "nettete"]
const ECHELLE_BOUTONS := [0.85, 1.0, 1.3]
const ANGLE_GYROSCOPE := [38.0, 27.0, 18.0]      # degrés à pencher pour tourner à fond

@export var mode_graphique := Mode.NORMAL
@export var effets: Dictionary[String, bool] = {}       # seulement pour le mode AU_CHOIX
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
@export var pieces_montees: Array[String] = []   # améliorations choisies au garage

static var _actuels: ReglagesJoueur


static func actuels() -> ReglagesJoueur:
	if _actuels == null:
		if ResourceLoader.exists(FICHIER):
			_actuels = ResourceLoader.load(FICHIER) as ReglagesJoueur
		if _actuels == null:                     # premier lancement, ou fichier abîmé
			_actuels = ReglagesJoueur.new()
		_actuels.separer_freins()
	return _actuels


## Avant, une seule touche FREIN serrait les deux. Sa place choisie va au frein du même côté de l'écran.
func separer_freins() -> void:
	if places.has("frein"):
		var nom := "frein_arriere" if places["frein"].x < 0.5 else "frein_avant"
		places.erase("frein_arriere")                # l'ancien petit bouton FREIN AR. était en bas à droite
		places[nom] = places["frein"]
		if tailles.has("frein"):
			tailles[nom] = tailles["frein"]
	places.erase("frein")
	tailles.erase("frein")


func enregistrer() -> void:
	var erreur := ResourceSaver.save(self, FICHIER)
	if erreur != OK:
		push_warning("Réglages non enregistrés : %s" % error_string(erreur))


func appliquer(ecran: Viewport) -> void:
	ecran.scaling_3d_scale = 1.0 if effet("nettete") else NETTETE_BASSE
	ecran.msaa_3d = Viewport.MSAA_2X if effet("lissage") else Viewport.MSAA_DISABLED
	Materiaux.choisir_relief(effet("relief"))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.0)


func effet(nom: String) -> bool:
	match mode_graphique:
		Mode.ETEINT: return false
		Mode.TOUT: return true
		Mode.NORMAL: return nom in EFFETS_NORMAUX
	return effets.get(nom, nom in EFFETS_NORMAUX)


func choisir_mode(mode: int) -> void:
	mode_graphique = mode as Mode
	emit_changed()


## Les autres effets gardent leur état, et le mode devient « au choix ».
func changer_effet(nom: String, oui: bool) -> void:
	var etats: Dictionary[String, bool] = {}
	for autre: String in EFFETS:
		etats[autre] = effet(autre)
	etats[nom] = oui
	effets = etats
	mode_graphique = Mode.AU_CHOIX
	emit_changed()


func echelle_boutons() -> float:
	return ECHELLE_BOUTONS[taille_boutons]


func angle_gyroscope() -> float:
	return ANGLE_GYROSCOPE[sensibilite]


static func texte_distance(metres: float) -> String:
	if metres < 1000.0:
		return "%d m" % int(metres)
	return ("%.2f km" % (metres / 1000.0)).replace(".", ",")
