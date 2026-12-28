extends Node3D
## La moto : un petit modèle physique "maison" (pas de vrai moteur physique).
## En Python, ce serait une classe avec vitesse, cap et une méthode update(dt).
## Ici _physics_process(dt) est appelée 60 fois par seconde par Godot.

const V_MAX := 25.0        # m/s  (25 m/s = 90 km/h)
const ACCEL := 9.0         # m/s²
const FREIN := 18.0        # m/s²
const EMPATTEMENT := 1.4   # m, distance entre les roues
const G := 9.81

var vitesse := 0.0         # m/s
var cap := 0.0             # direction en radians (0 = vers -Z ; positif = vers la gauche)
var braquage := 0.0        # -1 (droite) .. +1 (gauche), lissé
var inclinaison := 0.0     # penchée de la moto, en radians
var corps: Node3D          # tout le visuel : c'est lui qui penche

# Pilote automatique : uniquement pour les tests (option --demo)
var pilote_auto := false
var route: Array = []      # points Vector3 de la route, utilisés par le pilote auto


func _ready() -> void:
	corps = Node3D.new()
	corps.name = "Corps"
	add_child(corps)
	_construire_modele()


func _physics_process(dt: float) -> void:
	var gaz := Input.is_action_pressed("gaz")
	var frein := Input.is_action_pressed("frein")
	var direction := Input.get_axis("droite", "gauche")   # +1 = gauche

	if pilote_auto:
		direction = _direction_auto()
		gaz = vitesse < 16.0
		frein = false

	braquage = move_toward(braquage, direction, 4.0 * dt)

	if gaz:
		vitesse += ACCEL * dt
	if frein:
		vitesse -= FREIN * dt
	if not gaz and not frein:
		vitesse -= vitesse * 0.15 * dt   # la moto ralentit toute seule
	vitesse = clampf(vitesse, 0.0, V_MAX)

	# Plus on va vite, moins le guidon tourne (sinon on tombe).
	var angle_guidon := braquage * lerpf(0.5, 0.03, vitesse / V_MAX)
	var vitesse_lacet := vitesse * tan(angle_guidon) / EMPATTEMENT   # rad/s
	cap += vitesse_lacet * dt

	var avant := Vector3(-sin(cap), 0.0, -cos(cap))
	position += avant * vitesse * dt
	rotation.y = cap

	# Inclinaison réelle d'une moto : tan(angle) = vitesse × vitesse_lacet / g
	var incl_cible := atan(vitesse_lacet * vitesse / G) * 0.8
	incl_cible = clampf(incl_cible, -deg_to_rad(38.0), deg_to_rad(38.0))
	inclinaison = lerpf(inclinaison, incl_cible, 1.0 - exp(-8.0 * dt))
	corps.rotation.z = inclinaison   # tourner autour de l'axe avant-arrière = pencher


func _direction_auto() -> float:
	# Vise un point 12 m devant sur la route (méthode "pure pursuit").
	var meilleur := 0
	var d_min := INF
	for i in route.size():
		var d := position.distance_squared_to(route[i])
		if d < d_min:
			d_min = d
			meilleur = i
	var cible: Vector3 = route[mini(meilleur + 12, route.size() - 1)]
	var v := cible - position
	var cap_voulu := atan2(-v.x, -v.z)
	return clampf(wrapf(cap_voulu - cap, -PI, PI) * 2.5, -1.0, 1.0)


# ---------- Modèle 3D simple fait de formes de base ----------

func _matiere(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	return m


func _piece(mesh: Mesh, couleur: Color, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _matiere(couleur)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	corps.add_child(mi)
	return mi


func _construire_modele() -> void:
	var roue := CylinderMesh.new()
	roue.top_radius = 0.33
	roue.bottom_radius = 0.33
	roue.height = 0.14
	var noir := Color(0.05, 0.05, 0.05)
	_piece(roue, noir, Vector3(0, 0.33, -0.7), Vector3(0, 0, 90))   # roue avant
	_piece(roue, noir, Vector3(0, 0.33, 0.7), Vector3(0, 0, 90))    # roue arrière

	var cadre := BoxMesh.new()
	cadre.size = Vector3(0.22, 0.3, 1.2)
	_piece(cadre, Color(0.15, 0.15, 0.17), Vector3(0, 0.55, 0.05))

	var reservoir := BoxMesh.new()
	reservoir.size = Vector3(0.3, 0.25, 0.5)
	_piece(reservoir, Color(0.9, 0.35, 0.05), Vector3(0, 0.82, -0.2))

	var selle := BoxMesh.new()
	selle.size = Vector3(0.28, 0.1, 0.6)
	_piece(selle, Color(0.08, 0.08, 0.08), Vector3(0, 0.78, 0.45))

	var fourche := BoxMesh.new()
	fourche.size = Vector3(0.07, 0.75, 0.07)
	_piece(fourche, Color(0.7, 0.7, 0.75), Vector3(0, 0.7, -0.62), Vector3(-18, 0, 0))

	var guidon := BoxMesh.new()
	guidon.size = Vector3(0.7, 0.05, 0.05)
	_piece(guidon, Color(0.1, 0.1, 0.1), Vector3(0, 1.05, -0.5))

	var torse := CapsuleMesh.new()
	torse.radius = 0.2
	torse.height = 0.8
	_piece(torse, Color(0.1, 0.3, 0.8), Vector3(0, 1.3, 0.2), Vector3(25, 0, 0))

	var tete := SphereMesh.new()
	tete.radius = 0.17
	tete.height = 0.34
	_piece(tete, Color(0.9, 0.9, 0.9), Vector3(0, 1.82, -0.02))
