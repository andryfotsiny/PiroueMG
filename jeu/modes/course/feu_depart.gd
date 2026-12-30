class_name FeuDepart
extends Control
## Le feu de départ : trois lampes rouges s'allument une par une, puis tout passe au vert après une attente au hasard.
## Dessiné en haut de l'écran, et sur un poteau au bord de la piste.

signal vert

const SON_ROUGE := preload("res://modes/course/sons/bip_rouge.wav")
const SON_VERT := preload("res://modes/course/sons/bip_vert.wav")
const ENTRE_ROUGES := 0.8                        # s
const ATTENTE := Vector2(0.7, 2.2)               # s avant le vert : au hasard, on ne peut pas deviner
const RESTE_VERT := 1.6
const RAYON := 24.0
const ECART := 66.0
const ROUGE := Color("ff3524")
const VERT := Color("3ee070")
const ETEINTE := Color("2c2426")

var en_marche := false                           # du premier rouge jusqu'au vert

var _temps := 0.0
var _attente := 0.0
var _rouges := 0
var _est_vert := false
var _son := AudioStreamPlayer.new()
var _lampes: Array[StandardMaterial3D] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(ECART * 3.0, 68)
	visible = false
	_son.volume_db = -8.0
	add_child(_son)


func lancer() -> void:
	en_marche = true
	visible = true
	_est_vert = false
	_rouges = 0
	_temps = 0.0
	_attente = randf_range(ATTENTE.x, ATTENTE.y)
	_montrer()


func eteindre() -> void:
	en_marche = false
	visible = false
	_est_vert = false
	_rouges = 0
	_montrer()


## Appelé par la course : en pause, le feu s'arrête aussi.
func avancer(dt: float) -> void:
	if not visible:
		return
	_temps += dt
	if _est_vert:
		if _temps > RESTE_VERT:
			eteindre()
	elif _rouges < 3:
		if _temps >= ENTRE_ROUGES * (_rouges + 1):
			_rouges += 1
			_sonner(SON_ROUGE)
			_montrer()
	elif _temps >= ENTRE_ROUGES * 3.0 + _attente:
		_est_vert = true
		en_marche = false
		_temps = 0.0
		_sonner(SON_VERT)
		_montrer()
		vert.emit()


func _sonner(son: AudioStream) -> void:
	_son.stream = son
	_son.play()


func _couleur(i: int) -> Color:
	return VERT if _est_vert else ROUGE if i < _rouges else ETEINTE


func _montrer() -> void:
	queue_redraw()
	for i in _lampes.size():
		var c := _couleur(i)
		_lampes[i].albedo_color = c
		_lampes[i].emission_enabled = c != ETEINTE
		_lampes[i].emission = c


func _draw() -> void:
	var fond := Rect2(size.x / 2.0 - ECART * 1.5, 0, ECART * 3.0, 68)
	draw_style_box(StyleMenu.boite(Color(StyleMenu.FOND, 0.85)), fond)
	for i in 3:
		draw_circle(Vector2(size.x / 2.0 + (i - 1) * ECART, 34), RAYON, _couleur(i), true, -1.0, true)


## Le même feu, sur un poteau au bord de la piste.
func creer_poteau(lieu: Vector3) -> Node3D:
	var poteau := Node3D.new()
	poteau.position = lieu
	var m := MaillageColore.new()
	Piste3D.boite(m, Vector3(0, 1.1, 0), Vector3(0.1, 2.2, 0.1), Piste3D.PIEDS)
	Piste3D.boite(m, Vector3(0, 2.75, 0), Vector3(0.44, 1.2, 0.2), Piste3D.NOIR)
	var corps := MeshInstance3D.new()
	corps.mesh = m.maillage({"uni": Materiaux.sommets(0.8)})
	poteau.add_child(corps)
	var disque := CylinderMesh.new()
	disque.top_radius = 0.14
	disque.bottom_radius = 0.14
	disque.height = 0.04
	disque.radial_segments = 16
	disque.rings = 1
	for i in 3:
		var matiere := StandardMaterial3D.new()
		_lampes.append(matiere)
		var lampe := MeshInstance3D.new()
		lampe.mesh = disque
		lampe.material_override = matiere
		lampe.rotation.x = PI / 2.0
		lampe.position = Vector3(0, 3.12 - 0.37 * i, 0.11)
		lampe.visibility_range_end = 60.0
		poteau.add_child(lampe)
	_montrer()
	return poteau
