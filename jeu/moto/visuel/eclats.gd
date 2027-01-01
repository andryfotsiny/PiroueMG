class_name Eclats
extends MultiMeshInstance3D
## Les petits éclats de plastique d'un gros choc. Un seul dessin pour tous : ils restent par terre, et les plus vieux resservent.

const NOMBRE := 64
const TAILLES := Vector2(0.03, 0.08)     # m (estimé)
const POIDS := 9.81
const REBOND := 0.3
const FREIN_SOL := 0.45                  # part de la vitesse gardée à chaque rebond
const ARRET := 0.35                      # m/s
const AU_SOL := 0.006                    # m
const MURS := 1                          # couche des maisons, poteaux et murs

var hauteur := Callable()                # (lieu) -> m. Vide = tout est plat
var _elans: Array[Vector3] = []
var _axes: Array[Vector3] = []
var _vole: Array[bool] = []
var _places: Array[Transform3D] = []
var _suivant := 0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _morceau()
	multimesh.instance_count = NOMBRE
	multimesh.visible_instance_count = 0
	for i in NOMBRE:
		_elans.append(Vector3.ZERO)
		_axes.append(Vector3.UP)
		_vole.append(false)
		_places.append(Transform3D.IDENTITY)
	set_process(false)


## Une petite plaque cassée, un peu pliée.
func _morceau() -> ArrayMesh:
	var bord := [Vector3(-0.5, 0.05, -0.2), Vector3(0.1, 0.0, -0.45), Vector3(0.55, 0.08, 0.05), Vector3(0.05, 0.0, 0.30), Vector3(-0.35, 0.10, 0.35)]
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	outil.set_smooth_group(-1)
	for i in bord.size():
		for p: Vector3 in [Vector3(0, 0.16, 0), bord[i], bord[(i + 1) % bord.size()]]:
			outil.add_vertex(p)
	outil.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.5
	outil.set_material(m)
	return outil.commit()


func jeter(nombre: int, lieu: Vector3, normale: Vector3, elan: Vector3, couleurs: Array[Color]) -> void:
	for k in nombre:
		var i := _suivant
		_suivant = (_suivant + 1) % NOMBRE
		var hasard := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))
		_elans[i] = elan * randf_range(0.2, 0.7) + normale * randf_range(0.5, 2.5) + hasard * 0.9 + Vector3.UP * randf_range(0.8, 2.4)
		_axes[i] = hasard * 6.0
		_vole[i] = true
		_places[i] = Transform3D(Basis.from_euler(hasard).scaled(Vector3.ONE * randf_range(TAILLES.x, TAILLES.y)), lieu + normale * 0.05)
		multimesh.set_instance_color(i, couleurs.pick_random())
		multimesh.set_instance_transform(i, _places[i])
		multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, i + 1)
	set_process(true)


func ramasser() -> void:
	_vole.fill(false)
	_suivant = 0
	multimesh.visible_instance_count = 0


func en_vol() -> int:
	return _vole.count(true)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var reste := false
	var espace := get_world_3d().direct_space_state
	for i in NOMBRE:
		if not _vole[i]:
			continue
		var place := _places[i]
		_elans[i].y -= POIDS * dt
		var vers := place.origin + _elans[i] * dt
		var mur := espace.intersect_ray(PhysicsRayQueryParameters3D.create(place.origin, vers, MURS))
		if not mur.is_empty():
			vers = mur["position"] + (mur["normal"] as Vector3) * 0.02
			_elans[i] = _elans[i].bounce(mur["normal"]) * REBOND
		var sol: float = (hauteur.call(vers) if hauteur.is_valid() else 0.0) + AU_SOL
		place.origin = vers
		place.basis = Basis(_axes[i].normalized(), _axes[i].length() * dt) * place.basis
		if vers.y < sol:
			place.origin.y = sol
			_elans[i] = Vector3(_elans[i].x * FREIN_SOL, absf(_elans[i].y) * REBOND, _elans[i].z * FREIN_SOL)
			_axes[i] *= 0.6
			if _elans[i].length() < ARRET:                       # il finit à plat
				_vole[i] = false
				place.basis = Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * place.basis.get_scale().x)
		reste = reste or _vole[i]
		_places[i] = place
		multimesh.set_instance_transform(i, place)
	if not reste:
		set_process(false)
