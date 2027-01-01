class_name EffetsScooter
extends Node3D
## Les petits détails autour du scooter : fumée du pot, poussière sur le sable, ombre sous les roues, étincelles de la béquille.
## Il regarde la moto et le moteur, et ne change rien à la conduite.

const HAUTEUR_OMBRE := 0.027             # m : juste au-dessus du sable
const ROUE_ARRIERE := Vector3(0, 0.05, 0.66)
const DUREE_DEPART := 1.2                # s : petite vapeur juste après le démarrage, puis plus rien (moteur 4 temps)
const TOURS_MINI := 1000.0
# Transparence de la fumée : ralenti, plein gaz, démarrage. Très légère (estimé : aucune image du vrai pot qui fume).
const FUMEE := [0.0, 0.0, 0.12]
const FUMEE_JOUR := Color(0.86, 0.87, 0.90)
const POUSSIERE_JOUR := Color(0.76, 0.66, 0.52)
const PART_SOIR := 0.22                  # le soir, fumée et poussière sont sombres elles aussi
const BAISSE := 0.35                     # par seconde
const ETINCELLES := Color(3.0, 1.7, 0.55)
const VITESSE_ETINCELLES := 5.0          # m/s
const PLUS_COUCHE := 1.5                 # part de la poussière d'une roue (estimé)
const NUAGE_ROUE := Vector2(0.06, 1.0)   # rayon d'où elle sort (m), grosseur
const NUAGE_COUCHE := Vector2(0.45, 2.2)
# La poussière de chaque sol : couleur, et force (estimé). Pas dans la liste = pas de poussière : goudron, boue.
const POUSSIERES := {
	"terre": [Color(0.72, 0.47, 0.31), 1.0],           # la terre rouge du bord de la RN7
	"gravier": [Color(0.70, 0.67, 0.62), 0.5],
	"herbe": [Color(0.80, 0.72, 0.50), 0.18],
	"sable": [Color(0.90, 0.80, 0.60), 1.3],
}
const PLUS_VITE := Vector2(0.6, 1.2)     # lentement, puis à VITESSE_NUAGE : plus on va vite, plus il y en a
const VITESSE_NUAGE := 20.0              # m/s
const ASPIREE := 0.80                     # part de la vitesse du scooter : l'air derrière lui tire la poussière
const NUAGE_VITE := Vector2(0.24, 2.4)   # rayon et grosseur à VITESSE_NUAGE
const CHANGE_COULEUR := 5.0              # par seconde
const VITESSE_POUSSIERE := Vector2(0.8, 3.5)       # m/s : début, puis le plus fort

var zones: Array[Dictionary] = []        # {"contour": PackedVector2Array (x, z), "force": 0..1}
var force_fumee := 0.0
var force_poussiere := 0.0

var _fumee := CPUParticles3D.new()
var _poussiere := CPUParticles3D.new()
var _etincelles := CPUParticles3D.new()
var _ombre := MeshInstance3D.new()
var _avec_fumee := true
var _avec_poussiere := true
var _avec_ombre := true
var _soir := false
var _teinte := POUSSIERE_JOUR
var _tourne_depuis := 0.0

@onready var _moto: MotoPhysique = get_parent()
@onready var _moteur: MoteurScooter = get_node("../Moteur")
@onready var _visuel: MotoVisuel = get_node("../Visuel")


func _ready() -> void:
	_preparer(_fumee, 14, 0.8, Vector2(0.04, 0.22))
	_fumee.spread = 14.0
	_fumee.gravity = Vector3(0, 0.22, 0)
	_fumee.initial_velocity_min = 0.6
	_fumee.initial_velocity_max = 1.2
	_preparer(_poussiere, 60, 1.1, Vector2(0.16, 0.60))
	_poussiere.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_poussiere.emission_sphere_radius = 0.06
	_poussiere.direction = Vector3(0, 0.7, 1)
	_poussiere.spread = 32.0
	_poussiere.gravity = Vector3(0, -0.15, 0)
	_poussiere.initial_velocity_min = 0.6
	_poussiere.initial_velocity_max = 1.5
	_preparer(_etincelles, 46, 0.45, Vector2(0.03, 0.03))
	_etincelles.color = ETINCELLES
	_etincelles.direction = Vector3(0, 0.45, 1)
	_etincelles.spread = 22.0
	_etincelles.gravity = Vector3(0, -7.0, 0)
	_etincelles.initial_velocity_min = 2.0
	_etincelles.initial_velocity_max = 5.5
	((_etincelles.mesh as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var plan := PlaneMesh.new()
	plan.size = Vector2(0.80, 2.4)
	_ombre.mesh = plan
	var m := ShaderMaterial.new()
	m.shader = preload("res://moto/visuel/ombre_roues.gdshader")
	m.render_priority = 1                # dessinée après le sable
	_ombre.material_override = m
	_ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ombre.position.y = HAUTEUR_OMBRE
	add_child(_ombre)


func choisir_effets(fumee: bool, poussiere: bool, ombre: bool, soir: bool) -> void:
	_avec_fumee = fumee
	_avec_poussiere = poussiere
	_avec_ombre = ombre
	_soir = soir


func _process(dt: float) -> void:
	_ombre.visible = _avec_ombre and not _moto.a_terre          # par terre, il n'est plus sur ses roues
	_tourne_depuis = _tourne_depuis + dt if _moteur.tours > TOURS_MINI else 0.0
	force_fumee = 0.0
	if _avec_fumee and _tourne_depuis > 0.0:
		force_fumee = lerpf(FUMEE[0], FUMEE[1], _moteur.gaz_utile())
		force_fumee = maxf(force_fumee, FUMEE[2] * (1.0 - _tourne_depuis / DUREE_DEPART))
	var dessin := _moto.pose_dessinee()
	var sortie := _visuel.sortie_du_pot()
	_fumee.global_transform = sortie
	_regler(_fumee, force_fumee, FUMEE_JOUR, dt)

	var cote := -signf(_moto.inclinaison)                        # penchée à gauche, c'est la gauche qui touche
	_etincelles.global_transform = Transform3D(dessin.basis, dessin * (MotoChoisie.fiche.bequille_frotte * Vector3(cote, 1, 1)))
	if _moto.a_terre:
		_etincelles.global_transform = _place_du_contact()
	_etincelles.emitting = _moto.frottement() > 0.3 and _moto.vitesse > VITESSE_ETINCELLES and _moto.sol.adherence > 0.9

	var roue := dessin * ROUE_ARRIERE
	force_poussiere = 0.0
	var ici: Array = POUSSIERES.get(_moto.sol.nom, [_teinte, 0.0])
	if not _moto.sol_du_lieu.is_valid():                         # la cour : ses bacs de sable sont dessinés par zones
		ici = [POUSSIERE_JOUR, _terre_sous(roue)]
	elif not _moto.a_terre:
		ici = [ici[0], float(ici[1]) * lerpf(PLUS_VITE.x, PLUS_VITE.y, minf(absf(_moto.vitesse) / VITESSE_NUAGE, 1.0))]
	_teinte = _teinte.lerp(ici[0], minf(CHANGE_COULEUR * dt, 1.0)) if _poussiere.color.a > 0.02 else ici[0]
	if _avec_poussiere:
		force_poussiere = float(ici[1]) * smoothstep(VITESSE_POUSSIERE.x, VITESSE_POUSSIERE.y, absf(_moto.vitesse))
	_poussiere.global_transform = Transform3D(dessin.basis, roue)
	if _moto.a_terre:                                            # couché sur la terre, il en soulève plus qu'une roue
		_poussiere.global_transform = _place_du_contact()
		force_poussiere *= _moto.frottement() * PLUS_COUCHE
	var nuage := NUAGE_COUCHE if _moto.a_terre else NUAGE_ROUE
	var aspire := 0.0
	if _moto.sol_du_lieu.is_valid() and not _moto.a_terre:
		aspire = absf(_moto.vitesse) * ASPIREE
		nuage = NUAGE_ROUE.lerp(NUAGE_VITE, minf(absf(_moto.vitesse) / VITESSE_NUAGE, 1.0))
	_poussiere.direction = Vector3(0, 0.7, 1) if aspire < 1.5 else Vector3(0, 0.11, -1)
	_poussiere.spread = 32.0 if aspire < 1.5 else 7.0
	_poussiere.initial_velocity_min = maxf(0.6, aspire * 0.8)
	_poussiere.initial_velocity_max = maxf(1.5, aspire * 1.1)
	_poussiere.emission_sphere_radius = nuage.x
	_poussiere.scale_amount_min = 0.8 * nuage.y
	_poussiere.scale_amount_max = 1.2 * nuage.y
	_regler(_poussiere, minf(force_poussiere * 0.6, 0.9), _teinte, dt)


## Là où le scooter couché touche le sol, tourné vers où il va : ce qui sort part derrière.
func _place_du_contact() -> Transform3D:
	var va := _moto.scooter_tombe.linear_velocity
	va.y = 0.0
	return Transform3D(Basis.looking_at(va) if va.length() > 0.2 else _moto.global_basis, _moto.scooter_tombe.contact)


## 0 sur le béton, 1 sur le sable.
func _terre_sous(lieu: Vector3) -> float:
	var force := 0.0
	for zone: Dictionary in zones:
		if Geometry2D.is_point_in_polygon(Vector2(lieu.x, lieu.z), zone["contour"]):
			force = maxf(force, zone["force"])
	return force


func _regler(nuage: CPUParticles3D, transparence: float, couleur: Color, dt: float) -> void:
	# La couleur vaut pour tout le nuage : elle baisse doucement, sinon ce qui flotte disparaît d'un coup.
	nuage.emitting = transparence > 0.01
	transparence = maxf(transparence, nuage.color.a - BAISSE * dt)
	nuage.color = Color(couleur * PART_SOIR if _soir else couleur, transparence)


## Petits ronds flous qui grossissent et s'effacent. Ils restent sur place quand le scooter avance.
func _preparer(nuage: CPUParticles3D, nombre: int, duree: float, tailles: Vector2) -> void:
	nuage.amount = nombre
	nuage.lifetime = duree
	nuage.emitting = false
	nuage.color = Color(1, 1, 1, 0)
	nuage.local_coords = false
	nuage.direction = Vector3(0, 0.25, 1)
	nuage.damping_min = 0.5
	nuage.damping_max = 0.9
	nuage.scale_amount_min = 0.8
	nuage.scale_amount_max = 1.2
	var grossit := Curve.new()
	grossit.add_point(Vector2(0, tailles.x / tailles.y))
	grossit.add_point(Vector2(1, 1))
	nuage.scale_amount_curve = grossit
	var efface := Gradient.new()
	efface.set_color(0, Color(1, 1, 1, 0.75))
	efface.set_color(1, Color(1, 1, 1, 0))
	efface.add_point(0.35, Color(1, 1, 1, 0.5))
	nuage.color_ramp = efface
	var rond := Gradient.new()
	rond.set_color(0, Color.WHITE)
	rond.set_color(1, Color(1, 1, 1, 0))
	rond.add_point(0.4, Color(1, 1, 1, 0.45))
	var image := GradientTexture2D.new()
	image.gradient = rond
	image.width = 64
	image.height = 64
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = image
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * tailles.y
	carre.material = m
	nuage.mesh = carre
	nuage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nuage.top_level = true               # placé à chaque image, là où le scooter est dessiné
	nuage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(nuage)
