class_name RefletsCour
extends Node3D
## Des « photos » de la cour prises une seule fois, tous les quelques mètres. Le scooter et le casque les reflètent.
## Seuls les objets de la couche SCOOTER les utilisent : les murs et le sol restent mats, donc rapides.

const DECOR := 1                         # couches de dessin
const SCOOTER := 2
const ECART := 4.0                       # m entre deux photos
const TAILLE := Vector3(9, 8, 9)
const HAUTEUR := 1.0

var suit_le_scooter := false              # longue route : le décor loin du scooter n'est pas chargé, la photo se prend près de lui
var _sondes: Array[ReflectionProbe] = []
var _decale := false


func installer(chemin: PackedVector3Array) -> void:
	var dernier := Vector3.INF
	for p: Vector3 in chemin:
		if dernier != Vector3.INF and p.distance_to(dernier) < ECART:
			continue
		dernier = p
		installer_seule(p, TAILLE)


## Une seule photo, pour un lieu ouvert ou un petit endroit.
func installer_seule(lieu: Vector3, taille: Vector3) -> void:
	var sonde := ReflectionProbe.new()
	sonde.size = taille
	sonde.blend_distance = 2.0
	sonde.update_mode = ReflectionProbe.UPDATE_ONCE
	sonde.cull_mask = DECOR
	sonde.reflection_mask = SCOOTER
	sonde.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	sonde.max_distance = 60.0
	add_child(sonde)
	sonde.position = lieu + Vector3(0, HAUTEUR, 0)
	sonde.set_meta("lieu", lieu)
	_sondes.append(sonde)


func allumer(oui: bool) -> void:
	visible = oui


## Le jour et le soir ne donnent pas les mêmes reflets. Bouger une sonde un tout petit peu la fait recommencer.
func refaire(scooter: Vector3) -> void:
	_decale = not _decale
	for sonde: ReflectionProbe in _sondes:
		var lieu: Vector3 = scooter if suit_le_scooter else sonde.get_meta("lieu")
		sonde.position = lieu + Vector3(0, HAUTEUR + (0.002 if _decale else 0.0), 0)


## Met un dessin et tout ce qu'il contient sur la couche du scooter.
static func ranger(racine: Node) -> void:
	for dessin: VisualInstance3D in racine.find_children("*", "GeometryInstance3D", true, false):
		dessin.layers = SCOOTER
