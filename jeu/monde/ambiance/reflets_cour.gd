class_name RefletsCour
extends Node3D
## Des « photos » de la cour prises une seule fois, tous les quelques mètres. Le scooter et le casque les reflètent.
## Seuls les objets de la couche SCOOTER les utilisent : les murs et le sol restent mats, donc rapides.

const DECOR := 1                         # couches de dessin
const SCOOTER := 2
const ECART := 4.0                       # m entre deux photos
const TAILLE := Vector3(9, 8, 9)
const HAUTEUR := 1.0

var _sondes: Array[ReflectionProbe] = []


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
	_sondes.append(sonde)


func allumer(oui: bool) -> void:
	visible = oui


## Le jour et le soir ne donnent pas les mêmes reflets. Bouger une sonde un tout petit peu la fait recommencer.
func refaire() -> void:
	for sonde: ReflectionProbe in _sondes:
		sonde.position.y = HAUTEUR + (0.002 if is_equal_approx(sonde.position.y, HAUTEUR) else 0.0)


## Met un dessin et tout ce qu'il contient sur la couche du scooter.
static func ranger(racine: Node) -> void:
	for dessin: VisualInstance3D in racine.find_children("*", "GeometryInstance3D", true, false):
		dessin.layers = SCOOTER
