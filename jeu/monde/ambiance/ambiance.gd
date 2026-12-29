class_name Ambiance
extends Node3D
## Ciel, brouillard et soleil.


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_density = 0.0012
	env.fog_light_color = Color(0.72, 0.8, 0.88)
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)

	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -30, 0)
	add_child(soleil)
