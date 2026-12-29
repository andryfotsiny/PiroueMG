class_name Ambiance
extends Node3D
## Ciel, brouillard et soleil.

## Vidéos filmées le 29 décembre vers 12 h 05 : position du soleil calculée pour Fianarantsoa.
## Il est presque au zénith, donc les ombres sont courtes.
const SOLEIL_HAUTEUR_DEG := 86.7
const SOLEIL_DIRECTION_DEG := 235.6      # 0 = nord, 90 = est, 180 = sud


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.sky.sky_material.sky_top_color = Color(0.25, 0.47, 0.75)
	env.sky.sky_material.sky_horizon_color = Color(0.66, 0.79, 0.93)
	env.sky.sky_material.sky_cover = load("res://monde/decor/lieu/textures/ciel.png")
	# Lumière d'ambiance neutre : avec celle du ciel, les murs devenaient bleus.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.97, 0.98, 1.0)
	env.ambient_light_energy = 0.66
	env.fog_enabled = true
	env.fog_sky_affect = 0.0          # sinon le brouillard cache les nuages
	env.fog_density = 0.0008
	env.fog_light_color = Color(0.72, 0.8, 0.88)
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)

	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-SOLEIL_HAUTEUR_DEG, -SOLEIL_DIRECTION_DEG + 180.0, 0)
	soleil.light_color = Color(1.0, 0.98, 0.95)
	soleil.light_energy = 0.85
	soleil.shadow_enabled = true
	# Une seule carte d'ombres : la cour est petite, deux coûtaient plus cher sans être plus belles.
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 24.0
	soleil.shadow_blur = 1.6
	add_child(soleil)
