extends Node3D
## Scène principale : lit route.json, construit le sol, la route, la moto,
## la caméra et l'interface. Tout est créé par le code (pas de dessin à la souris),
## ce qui est plus facile à lire et à modifier quand on vient de Python.
##
## Repère de Godot : x = est, y = haut, z = SUD (donc nord = -z).
## Un point de route (x, y_nord) devient donc Vector3(x, 0, -y_nord).

const ROUTE_JSON := "res://donnees/route.json"
const MotoScript := preload("res://scripts/moto.gd")
const ToucheScript := preload("res://scripts/touch_controls.gd")

var points: Array = []      # Vector3
var reel: Array = []        # bool : true = GPS, false = inventé
var largeur := 6.0

var moto: Node3D
var camera: Camera3D
var sol: MeshInstance3D
var cap_camera := 0.0
var label_vitesse: Label
var label_route: Label
var idx_proche := 0
var temps := 0.0

# Options de test (en ligne de commande, après "--") :
#   --demo               pilote automatique
#   --capture=fichier    enregistre une image puis quitte
#   --apres=secondes     délai avant la capture (défaut 6)
var option_capture := ""
var option_apres := 6.0


func _ready() -> void:
	_definir_actions()
	_charger_route()
	_creer_decor()
	_creer_route_3d()
	_creer_bornes()
	_creer_moto()
	_creer_camera()
	_creer_interface()
	_lire_options()


# ---------- Contrôles ----------

func _definir_actions() -> void:
	var touches := {
		"gauche": [KEY_A, KEY_LEFT, KEY_Q],
		"droite": [KEY_D, KEY_RIGHT],
		"gaz": [KEY_W, KEY_UP, KEY_Z],
		"frein": [KEY_S, KEY_DOWN, KEY_SPACE],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in touches[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)


func _lire_options() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			moto.pilote_auto = true
		elif a.begins_with("--capture="):
			option_capture = a.substr(10)
		elif a.begins_with("--apres="):
			option_apres = a.substr(8).to_float()


# ---------- Données ----------

func _charger_route() -> void:
	var ressource := load(ROUTE_JSON)
	var donnees: Dictionary = ressource.data
	largeur = donnees["largeur_route_m"]
	for p in donnees["points"]:
		points.append(Vector3(p["x"], 0.0, -p["y"]))
		reel.append(p["reel"])


# ---------- Décor ----------

func _matiere(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _creer_decor() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.0012
	env.fog_light_color = Color(0.72, 0.8, 0.88)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -30, 0)
	add_child(soleil)

	# Sol plat : un grand carré vert qui suit la moto (on ne voit jamais le bord).
	sol = MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(4000, 4000)
	sol.mesh = plan
	sol.material_override = _matiere(Color(0.28, 0.5, 0.25))
	add_child(sol)


func _creer_route_3d() -> void:
	var n := points.size()
	var nr := 0                       # nombre de points réels
	while nr < n and reel[nr]:
		nr += 1
	var bord := largeur / 2.0 - 0.35
	# Partie réelle (GPS) : asphalte gris foncé, bords blancs
	_ruban(0, nr - 1, 0.0, largeur / 2.0, 0.02, Color(0.2, 0.2, 0.22))
	_ruban(0, nr - 1, bord, 0.1, 0.03, Color(1, 1, 1))
	_ruban(0, nr - 1, -bord, 0.1, 0.03, Color(1, 1, 1))
	# Partie INVENTÉE : asphalte bleuté, bords orange (bien visible)
	_ruban(nr - 1, n - 1, 0.0, largeur / 2.0, 0.02, Color(0.22, 0.24, 0.38))
	_ruban(nr - 1, n - 1, bord, 0.1, 0.03, Color(1.0, 0.55, 0.1))
	_ruban(nr - 1, n - 1, -bord, 0.1, 0.03, Color(1.0, 0.55, 0.1))


func _tangente(i: int) -> Vector3:
	var a: Vector3 = points[maxi(i - 1, 0)]
	var b: Vector3 = points[mini(i + 1, points.size() - 1)]
	return (b - a).normalized()


## Un ruban = une bande plate qui suit la route de i0 à i1.
## decalage : écart latéral du centre (+ = gauche), demi : demi-largeur de la bande.
func _ruban(i0: int, i1: int, decalage: float, demi: float, y: float, couleur: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var g: Array = []   # côté gauche de chaque point
	var d: Array = []   # côté droit
	for i in range(i0, i1 + 1):
		var gauche := Vector3.UP.cross(_tangente(i)).normalized()
		var centre: Vector3 = points[i] + gauche * decalage + Vector3(0, y, 0)
		g.append(centre + gauche * demi)
		d.append(centre - gauche * demi)
	for k in range(g.size() - 1):
		for v in [g[k], g[k + 1], d[k], d[k], g[k + 1], d[k + 1]]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _matiere(couleur)
	add_child(mi)


func _creer_bornes() -> void:
	# Une petite borne tous les 20 m de chaque côté : sans repère, on ne sentirait pas la vitesse.
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.25, 1.0, 0.25)
	var m_reel := _matiere(Color(1, 1, 1))
	var m_inv := _matiere(Color(1.0, 0.55, 0.1))
	for i in range(0, points.size(), 20):
		var gauche := Vector3.UP.cross(_tangente(i)).normalized()
		for cote in [-1.0, 1.0]:
			var b := MeshInstance3D.new()
			b.mesh = mesh
			b.material_override = m_reel if reel[i] else m_inv
			b.position = points[i] + gauche * cote * (largeur / 2.0 + 1.5) + Vector3(0, 0.5, 0)
			add_child(b)


# ---------- Moto, caméra, interface ----------

func _creer_moto() -> void:
	moto = Node3D.new()
	moto.set_script(MotoScript)
	moto.route = points
	moto.position = points[0]
	var v: Vector3 = points[mini(10, points.size() - 1)] - points[0]
	moto.cap = atan2(-v.x, -v.z)
	add_child(moto)


func _creer_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 3000.0
	add_child(camera)
	cap_camera = moto.cap
	_placer_camera(1.0)


func _placer_camera(poids: float) -> void:
	cap_camera = lerp_angle(cap_camera, moto.cap, poids)
	var derriere := Vector3(sin(cap_camera), 0.0, cos(cap_camera))
	camera.position = moto.position + derriere * 6.0 + Vector3(0, 2.6, 0)
	camera.look_at(moto.position + Vector3(0, 1.1, 0))


func _creer_interface() -> void:
	var couche := CanvasLayer.new()
	add_child(couche)

	label_vitesse = Label.new()
	label_vitesse.position = Vector2(30, 20)
	label_vitesse.add_theme_font_size_override("font_size", 44)
	label_vitesse.add_theme_color_override("font_outline_color", Color.BLACK)
	label_vitesse.add_theme_constant_override("outline_size", 8)
	couche.add_child(label_vitesse)

	label_route = Label.new()
	label_route.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label_route.position = Vector2(-200, 20)
	label_route.add_theme_font_size_override("font_size", 30)
	label_route.add_theme_color_override("font_outline_color", Color.BLACK)
	label_route.add_theme_constant_override("outline_size", 8)
	couche.add_child(label_route)

	var touches := Control.new()
	touches.set_script(ToucheScript)
	couche.add_child(touches)


# ---------- Boucle ----------

func _process(dt: float) -> void:
	temps += dt
	_placer_camera(1.0 - exp(-3.0 * dt))
	sol.position = Vector3(moto.position.x, 0.0, moto.position.z)

	# Point de route le plus proche (on cherche autour du dernier trouvé)
	var meilleur := idx_proche
	var d_min := INF
	for i in range(maxi(idx_proche - 5, 0), mini(idx_proche + 40, points.size())):
		var d := moto.position.distance_squared_to(points[i])
		if d < d_min:
			d_min = d
			meilleur = i
	idx_proche = meilleur

	label_vitesse.text = "%d km/h" % int(moto.vitesse * 3.6)
	if reel[idx_proche]:
		label_route.text = "Route réelle (GPS)"
		label_route.add_theme_color_override("font_color", Color(1, 1, 1))
	else:
		label_route.text = "ROUTE INVENTÉE (pas du GPS)"
		label_route.add_theme_color_override("font_color", Color(1.0, 0.65, 0.2))

	if option_capture != "" and temps >= option_apres:
		var fichier := option_capture
		option_capture = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(fichier)
		get_tree().quit()
