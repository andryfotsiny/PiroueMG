class_name ReglagesJoueur
extends Resource
## Les choix du joueur, gardés dans le téléphone d'une partie à l'autre.

enum Details { BASE, MOYEN, ELEVE, ULTRA, AU_CHOIX }
enum Resolution { TRES_BASSE = -1, BASSE, MOYENNE, ELEVEE }      # -1 : ajoutée après, les réglages déjà enregistrés gardent leur sens
enum ImagesMax { SOIXANTE, CENT_VINGT }
enum Taille { PETITS, NORMAUX, GRANDS }
enum Sensibilite { DOUCE, NORMALE, VIVE }
enum Hauteur { BASSE, NORMALE, HAUTE }
enum Distance { PROCHE, NORMALE, LOIN }
enum Vibration { NON, PETITE, FORTE }
enum Mouvement { NON, DOUX, FORT }
enum Niveau { DEBUTANT, REALISTE }
enum Herbe { NON, PEU, NORMALE }
enum Carte { AUTO, COMPLETE, RONDE, NON }

signal camera_changee                            # à part de « changed » : un curseur peut bouger sans tout refaire

const FICHIER := "user://reglages.tres"
const NOM_PILOTE := "Pilote"
const NETTETE := {Resolution.TRES_BASSE: 0.5, Resolution.BASSE: 0.7, Resolution.MOYENNE: 0.85, Resolution.ELEVEE: 1.0}      # Resolution -> part de la taille de l'écran calculée en 3D. Le texte reste net
const NOMS_RESOLUTION := {Resolution.TRES_BASSE: "Très basse", Resolution.BASSE: "Basse", Resolution.MOYENNE: "Moyenne", Resolution.ELEVEE: "Élevée"}
const NOMS_DETAILS: Array[String] = ["Base", "Moyen", "Élevé", "Ultra"]
const EFFETS := {                                # effet -> nom dans le menu, poids mesuré sur le S22 (moyen : 8 à 12 %)
	"ombres": ["Ombres du soleil", "moyen"],
	"ombres_douces": ["Ombres douces", "moyen"],
	"ombres_decor": ["Ombres du décor", "moyen"],        # seulement la RN7 ; seulement Ultra
	"route_usee": ["Route usée", "léger"],               # seulement la RN7
	"plantes": ["Plantes fournies", "moyen"],            # seulement la RN7
	"reflets": ["Reflets du scooter", "moyen"],
	"modele": ["Scooter détaillé", "moyen"],
	"retroviseurs": ["Rétroviseurs vivants", "léger"],
	"lueurs": ["Lueur des lampes", "moyen"],
	"fumee": ["Fumée du pot", "léger"],             # ces trois-là : mesurés ensemble
	"poussiere": ["Poussière sur le sable", "léger"],
	"contact": ["Ombre sous les roues", "léger"],
	"relief": ["Relief des murs", "léger"],
	"lissage": ["Bords lisses", "léger"],
}
const EFFETS_MOYENS := ["ombres", "fumee", "poussiere", "contact", "relief", "lissage"]
const EFFETS_ELEVES := EFFETS_MOYENS + ["ombres_douces", "route_usee", "plantes", "reflets", "modele"]      # Ultra a tout, Base n'a rien
const ECHELLE_BOUTONS := [0.85, 1.0, 1.3]
const ANGLE_GYROSCOPE := [38.0, 27.0, 18.0]      # degrés à pencher pour tourner à fond
const COURBE_VOLANT := [1.45, 1.0, 0.7]          # sous 1 : il tourne plus dès le début du geste. À fond, c'est pareil
const PART_HERBE := [0.0, 0.4, 1.0]
const DISPOSITION := 2                           # change quand les places par défaut changent beaucoup
const OPACITE_MIN := 0.15                        # les touches restent toujours un peu visibles
const OUVERTURE_VUE := 8.0                       # degrés en plus ou en moins au bout du curseur

@export var details := Details.ELEVE
@export var resolution := Resolution.ELEVEE
@export var images_max := ImagesMax.CENT_VINGT
@export var avertir := true                      # demande avant de baisser un réglage, si le jeu ralentit ou si le téléphone chauffe
@export var mode_graphique := -1                        # ancien réglage, lu une fois puis oublié (reprendre_ancien_mode)
@export var effets: Dictionary[String, bool] = {}       # seulement pour AU_CHOIX
@export var herbe := Herbe.NORMALE                      # pareil
@export_range(0.0, 1.0) var volume := 0.8
@export_range(0.0, 1.0) var volume_moteur := 1.0
@export_range(0.0, 1.0) var volume_vent := 1.0
@export_range(0.0, 1.0) var volume_chocs := 1.0
@export var taille_boutons := Taille.NORMAUX
@export_range(0.0, 1.0) var transparence_boutons := 0.0     # 0 : normal, 1 : presque invisible
@export var touches_cachees: Array[String] = []
@export var disposition := 0                     # les places gardées valent pour cette disposition
@export var gaucher := false                     # gaz à gauche, direction à droite
@export var places: Dictionary[String, Vector2] = {}      # touche déplacée -> son milieu, en part de l'écran
@export var tailles: Dictionary[String, float] = {}      # touche -> taille (1 = normale)
@export var soir := false:                       # balade à la nuit tombante ; prévient l'ambiance et le scooter
	set(v):
		soir = v
		emit_changed()
@export var hauteur_camera := Hauteur.NORMALE:    # vue derrière le scooter
	set(v):
		hauteur_camera = v
		camera_changee.emit()
@export var distance_camera := Distance.PROCHE:   # vue derrière le scooter
	set(v):
		distance_camera = v
		camera_changee.emit()
@export var vibration := Vibration.FORTE:         # l'image tremble un peu quand on roule vite
	set(v):
		vibration = v
		camera_changee.emit()
@export_range(0.0, 1.0) var angle_de_vue := 0.5:  # 0 étroit, 1 large
	set(v):
		angle_de_vue = v
		camera_changee.emit()
@export var mouvement_camera := Mouvement.FORT:   # freinage, accélération, virages, bosses
	set(v):
		mouvement_camera = v
		camera_changee.emit()
@export var niveau := Niveau.REALISTE:            # débutant : elle glisse sans tomber
	set(v):
		niveau = v
		emit_changed()
@export var avec_abs := false:                    # niveau Réaliste ; Débutant l'a toujours. ABS du vrai G6 : inconnu
	set(v):
		avec_abs = v
		emit_changed()
@export var ralenti := true                       # le jeu ralentit un court moment quand le pilote est éjecté
@export var mesures := false:                    # test : chiffres à l'écran et fichier CSV
	set(v):
		mesures = v
		emit_changed()
@export var carte := Carte.AUTO                  # auto : complète en balade, ronde pendant le chrono
@export var montrer_images := true               # les images par seconde, en haut à droite
@export var gyroscope := false                   # tourner en penchant le téléphone
@export var sensibilite := Sensibilite.NORMALE
@export var nom_pilote := NOM_PILOTE
@export var distance_totale := 0.0               # mètres, toutes les balades ensemble
@export var essence := 6.0                       # litres dans le réservoir
@export var longueur_piste := 500                # m : 300 ou 500, choisi sur la piste
@export var records_rn7: Dictionary[int, Dictionary] = {}      # niveau -> le meilleur temps (ChronoRoute.resume)
@export var pieces_montees: Array[String] = []   # améliorations choisies au garage
@export var metres_pieces: Dictionary[String, float] = {}      # mètres faits par chaque pièce, montée ou en test
@export var montages: Dictionary[int, Array] = {}       # montages gardés : numéro -> pièces

# L'essai sur la route : ce montage remplace le vrai jusqu'au retour au garage ou au menu. Jamais enregistré.
var en_essai := false
var pieces_essai: Array[String] = []
var piece_regardee := ""                         # le garage se rouvre sur elle

static var _actuels: ReglagesJoueur


static func actuels() -> ReglagesJoueur:
	if _actuels == null:
		if ResourceLoader.exists(FICHIER):
			_actuels = ResourceLoader.load(FICHIER) as ReglagesJoueur
		if _actuels == null:                     # premier lancement, ou fichier abîmé
			_actuels = ReglagesJoueur.new()
		_actuels.reprendre_ancien_mode()
		_actuels.separer_freins()
		_actuels.oublier_vieilles_places()
		_actuels.pieces_montees = Ameliorations.nettoyer(_actuels.pieces_montees)
	return _actuels


## Avant, un seul réglage : 0 Fluide, 1 Équilibré, 2 Beau, 3 au choix. « Image nette » était un effet, c'est maintenant la résolution.
func reprendre_ancien_mode() -> void:
	if mode_graphique >= 0:
		details = [Details.BASE, Details.ELEVE, Details.ULTRA, Details.AU_CHOIX][mini(mode_graphique, 3)]
		var nette: bool = mode_graphique in [1, 2] or mode_graphique == 3 and effets.get("nettete", true)
		resolution = Resolution.ELEVEE if nette else Resolution.BASSE
		mode_graphique = -1
	effets.erase("nettete")


## Les places choisies avec l'ancienne disposition tomberaient sur d'autres touches : on les oublie une fois. Les tailles restent.
func oublier_vieilles_places() -> void:
	if disposition < DISPOSITION:
		places.clear()
		disposition = DISPOSITION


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


func opacite_touches() -> float:
	return lerpf(1.0, OPACITE_MIN, transparence_boutons)


func commencer_essai(pieces: Array[String], piece: String) -> void:
	pieces_essai = pieces.duplicate()
	piece_regardee = piece
	en_essai = true


## Le scooter comme il roule en ce moment.
func pieces_en_route() -> Array[String]:
	return pieces_essai if en_essai else pieces_montees


func distance_piece(id: String) -> float:
	return metres_pieces.get(Ameliorations.meme_piece(id), 0.0)


## Ajoute des mètres au scooter et à chaque pièce qui a roulé. Le pot d'origine compte aussi.
func compter(metres: float) -> void:
	distance_totale += metres
	var pieces := pieces_en_route().duplicate()
	if Echappements.monte(pieces) == Echappements.ORIGINE:
		pieces.append(Echappements.ORIGINE)
	for id: String in pieces:
		metres_pieces[Ameliorations.meme_piece(id)] = distance_piece(id) + metres


## Les pièces d'un montage gardé (1 à 3). Le numéro 0 est le scooter d'origine.
func montage(numero: int) -> Array[String]:
	var pieces: Array[String] = []
	pieces.assign(montages.get(numero, []))
	return Ameliorations.nettoyer(pieces)


## Garde ce temps s'il est meilleur. Rend le record d'avant, vide s'il n'y en avait pas.
func proposer_record_rn7(niveau_: int, resultat: Dictionary) -> Dictionary:
	var ancien: Dictionary = records_rn7.get(niveau_, {})
	if ancien.is_empty() or float(resultat["temps"]) < float(ancien["temps"]):
		records_rn7[niveau_] = resultat
		enregistrer()
	return ancien


func enregistrer() -> void:
	var erreur := ResourceSaver.save(self, FICHIER)
	if erreur != OK:
		push_warning("Réglages non enregistrés : %s" % error_string(erreur))


func appliquer(ecran: Viewport) -> void:
	ecran.scaling_3d_scale = NETTETE[resolution]
	Engine.max_fps = 60 if images_max == ImagesMax.SOIXANTE else 0      # 0 : autant que l'écran
	ecran.msaa_3d = Viewport.MSAA_2X if effet("lissage") else Viewport.MSAA_DISABLED
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if effet("ombres_douces") else RenderingServer.SHADOW_QUALITY_HARD)
	Materiaux.choisir_relief(effet("relief"))
	_regler_son("Master", volume)
	_regler_son("Moteur", volume_moteur)
	_regler_son("Vent", volume_vent)
	_regler_son("Chocs", volume_chocs)


## Les voies du son sont dans default_bus_layout.tres. Les autres bruits passent directement dans « Master ».
func _regler_son(voie: String, part: float) -> void:
	var i := AudioServer.get_bus_index(voie)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(part, 0.0001)))
	AudioServer.set_bus_mute(i, part <= 0.0)


func effet(nom: String) -> bool:
	match details:
		Details.BASE: return false
		Details.MOYEN: return nom in EFFETS_MOYENS
		Details.ELEVE: return nom in EFFETS_ELEVES
		Details.ULTRA: return true
	return effets.get(nom, nom in EFFETS_ELEVES)


## Sans ombres, sans relief et de jour : calculer le soleil en chaque point de l'écran ne montre rien de plus.
func lumiere_simple() -> bool:
	return not effet("ombres") and not effet("relief") and not soir


func choisir_details(niveau_: int) -> void:
	details = niveau_ as Details
	emit_changed()


func peut_baisser_resolution() -> bool:
	return resolution > Resolution.TRES_BASSE


## « Au choix » : le joueur a tout réglé lui-même, on n'y touche pas.
func peut_baisser_details() -> bool:
	return details > Details.BASE and details != Details.AU_CHOIX


func peut_baisser() -> bool:
	return peut_baisser_resolution() or peut_baisser_details()


## Un cran de moins pour la résolution et pour les détails, quand c'est possible.
func baisser() -> void:
	if peut_baisser_resolution():
		resolution = (resolution - 1) as Resolution
	if peut_baisser_details():
		choisir_details(details - 1)


## La quantité d'herbe des détails choisis.
func herbe_choisie() -> Herbe:
	match details:
		Details.BASE: return Herbe.PEU
		Details.AU_CHOIX: return herbe
	return Herbe.NORMALE


func part_herbe() -> float:
	return PART_HERBE[herbe_choisie()]


func changer_herbe(combien: Herbe) -> void:
	_passer_au_choix()
	herbe = combien
	emit_changed()


func changer_effet(nom: String, oui: bool) -> void:
	_passer_au_choix()
	effets[nom] = oui
	emit_changed()


## Les autres effets et l'herbe gardent leur état, et les détails deviennent « au choix ».
func _passer_au_choix() -> void:
	var etats: Dictionary[String, bool] = {}
	for autre: String in EFFETS:
		etats[autre] = effet(autre)
	herbe = herbe_choisie()
	effets = etats
	details = Details.AU_CHOIX


func echelle_boutons() -> float:
	return ECHELLE_BOUTONS[taille_boutons]


func courbe_volant() -> float:
	return COURBE_VOLANT[sensibilite]


## Degrés à ajouter à l'image.
func ouverture_vue() -> float:
	return (angle_de_vue - 0.5) * 2.0 * OUVERTURE_VUE


func angle_gyroscope() -> float:
	return ANGLE_GYROSCOPE[sensibilite]


static func texte_distance(metres: float) -> String:
	if metres < 1000.0:
		return "%d m" % int(metres)
	return ("%.2f km" % (metres / 1000.0)).replace(".", ",")
