class_name MotoVisuel
extends Node3D
## Le dessin du scooter et du pilote. C'est lui qui penche.
##
## Le modèle est construit dans Blender par outils/blender/creer_moto.py, aux dimensions du Kymco G6.
## Repère : x à droite, y en haut, avant = -z, origine au sol entre les deux roues.

const MODELE := preload("res://moto/visuel/scooter_g6.glb")
const RAYON_ROUE := 0.229          # pneus 110/70-12

# Mêmes valeurs que dans creer_moto.py.
const DECALAGE := 0.055            # m : recule le modèle pour que le zéro soit au milieu des roues
const HAUT_COLONNE := Vector3(0, 1.01, -0.36)
const AXE_DIRECTION := Vector3(0, 0.78, 0.325)       # le guidon tourne autour de cet axe
const COUDE := Vector3(0.27, 1.08, -0.06)
const MAIN := Vector3(0.30, 1.02, -0.35)

var _vitesse := 0.0
var _direction: Node3D             # guidon, fourche, roue avant et mains
var _corps: MeshInstance3D         # tête et buste, invisibles dans la vue guidon
var _roues: Array[Node3D] = []
var _avant_bras: Array[Node3D] = []
var _chiffres := Label3D.new()     # la vitesse sur l'écran du compteur


func _ready() -> void:
	var modele := MODELE.instantiate()
	modele.position.z = DECALAGE
	add_child(modele)
	_direction = modele.get_node("Direction")
	_corps = modele.get_node("Corps")
	_roues = [modele.get_node("RoueArriere"), modele.get_node("Direction/RoueAvant")]
	_avant_bras = [modele.get_node("AvantBrasGauche"), modele.get_node("AvantBrasDroit")]
	_poser_chiffres()
	tourner_guidon(0.0)


func _process(dt: float) -> void:
	for roue: Node3D in _roues:
		roue.rotate_x(-_vitesse / RAYON_ROUE * dt)


## Mètres par seconde, négatif en marche arrière.
func rouler(vitesse: float) -> void:
	_vitesse = vitesse
	_chiffres.text = str(roundi(absf(vitesse) * 3.6))


## Écran du compteur : même plan incliné que dans creer_moto.py (sur_ecran).
func _poser_chiffres() -> void:
	_chiffres.text = "0"
	_chiffres.font_size = 96
	_chiffres.pixel_size = 0.00036
	_chiffres.outline_size = 0
	_chiffres.modulate = Color("20241c")
	var vers_haut := Vector3(0, 0.0385, -0.088).normalized()
	_chiffres.basis = Basis(Vector3.RIGHT, vers_haut, Vector3.RIGHT.cross(vers_haut))
	_chiffres.position = Vector3(0, 1.1115, -0.3415) - HAUT_COLONNE
	_direction.add_child(_chiffres)


## Tourne le guidon et la roue avant. Les avant-bras suivent les mains.
func tourner_guidon(radians: float) -> void:
	_direction.basis = Basis(AXE_DIRECTION.normalized(), radians)
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var coude := Vector3(x * COUDE.x, COUDE.y, COUDE.z)
		var main := HAUT_COLONNE + _direction.basis * (Vector3(x * MAIN.x, MAIN.y, MAIN.z) - HAUT_COLONNE)
		var bras := Basis.looking_at(main - coude)
		bras.z *= coude.distance_to(main) / COUDE.distance_to(MAIN)
		_avant_bras[i].transform = Transform3D(bras, coude)


## Dans la vue guidon, on est dans la tête du pilote : on ne garde que son ombre.
func vue_guidon(active: bool) -> void:
	_corps.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if active
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func pencher(radians: float) -> void:
	rotation.z = radians
