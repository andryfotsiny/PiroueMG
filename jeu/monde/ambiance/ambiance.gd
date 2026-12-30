class_name Ambiance
extends Node3D
## Ciel, brouillard et soleil, le jour ou le soir.

## Vidéos filmées le 29 décembre vers 12 h 05 : position du soleil calculée pour Fianarantsoa.
## Il est presque au zénith, donc les ombres sont courtes.
const SOLEIL_HAUTEUR_DEG := 86.7
const SOLEIL_DIRECTION_DEG := 235.6      # 0 = nord, 90 = est, 180 = sud


## Le soir : couleurs estimées, aucune vidéo de la cour n'a été filmée à cette heure.
## Le soleil est couché : une faible lumière bleue partout, sans ombres.
const JOUR := {"haut": Color(0.25, 0.47, 0.75), "horizon": Color(0.66, 0.79, 0.93), "nuages": Color.WHITE,
	"ambiance": Color(0.97, 0.98, 1.0), "force_ambiance": 0.66, "brume": Color(0.72, 0.8, 0.88)}
const SOIR := {"haut": Color(0.02, 0.035, 0.09), "horizon": Color(0.16, 0.13, 0.19), "nuages": Color(0.10, 0.10, 0.15),
	"ambiance": Color(0.50, 0.60, 0.95), "force_ambiance": 0.20, "brume": Color(0.05, 0.06, 0.10)}

var _ciel := ProceduralSkyMaterial.new()
var _soleil := DirectionalLight3D.new()
var _env := Environment.new()


## Ombres du soleil et lueur autour des lampes, selon le menu Graphismes.
func choisir_effets(ombres: bool, lueurs: bool) -> void:
	_soleil.shadow_enabled = ombres
	_env.glow_enabled = lueurs


## Moins de brume quand on doit voir loin.
func choisir_brume(densite: float) -> void:
	_env.fog_density = densite


func choisir_soir(oui: bool) -> void:
	var c: Dictionary = SOIR if oui else JOUR
	_ciel.sky_top_color = c["haut"]
	_ciel.sky_horizon_color = c["horizon"]
	_ciel.ground_horizon_color = c["horizon"]
	_ciel.ground_bottom_color = Color(0.2, 0.169, 0.133) * (0.15 if oui else 1.0)
	_ciel.sky_cover_modulate = c["nuages"]
	_env.ambient_light_color = c["ambiance"]
	_env.ambient_light_energy = c["force_ambiance"]
	_env.fog_light_color = c["brume"]
	_soleil.visible = not oui            # le téléphone a déjà le phare à calculer


func _ready() -> void:
	var env := _env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _ciel
	_ciel.sky_cover = load("res://monde/decor/lieu/textures/ciel.png")
	# Lumière d'ambiance neutre : avec celle du ciel, les murs devenaient bleus.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0          # sinon le brouillard cache les nuages
	env.fog_density = 0.0008
	env.glow_intensity = 1.1
	env.glow_strength = 1.15
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)

	var soleil := _soleil
	soleil.rotation_degrees = Vector3(-SOLEIL_HAUTEUR_DEG, -SOLEIL_DIRECTION_DEG + 180.0, 0)
	# Une seule carte d'ombres : la cour est petite, deux coûtaient plus cher sans être plus belles.
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 24.0
	soleil.shadow_blur = 0.9          # ombre nette : le soleil est haut et le ciel clair
	soleil.shadow_enabled = true
	soleil.light_color = Color(1.0, 0.98, 0.95)
	soleil.light_energy = 0.85
	add_child(soleil)
	choisir_soir(false)
