class_name Ambiance
extends Node3D
## Ciel, brouillard et soleil.


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	# Lumière d'ambiance neutre : avec celle du ciel, les murs devenaient bleus.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.98, 0.95)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_density = 0.0008
	env.fog_light_color = Color(0.72, 0.8, 0.88)
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)

	var soleil := DirectionalLight3D.new()
	# Vidéos filmées le 29 décembre vers 12 h 05 : à Madagascar, le soleil est presque au zénith.
	soleil.rotation_degrees = Vector3(-84, 50, 0)
	soleil.light_energy = 0.55
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	soleil.directional_shadow_max_distance = 40.0
	add_child(soleil)
