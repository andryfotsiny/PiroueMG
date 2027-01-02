class_name Ambiance
extends Node3D
## Ciel, brouillard et soleil, le jour ou le soir. Le jour change avec le lieu : midi dans la cour, après-midi sur la RN7.

## Vidéos filmées le 29 décembre vers 12 h 05 : position du soleil calculée pour Fianarantsoa.
## Il est presque au zénith, donc les ombres sont courtes.
## Le soir : couleurs estimées, aucune vidéo de la cour n'a été filmée à cette heure.
## Le soleil est couché : une faible lumière bleue partout, sans ombres.
const JOUR := {"haut": Color(0.25, 0.47, 0.75), "horizon": Color(0.66, 0.79, 0.93), "nuages": Color.WHITE,
	"ambiance": Color(0.97, 0.98, 1.0), "force_ambiance": 0.66, "brume": Color(0.72, 0.8, 0.88),
	"soleil": Color(1.0, 0.98, 0.95), "force_soleil": 0.85, "hauteur": 86.7, "direction": 235.6, "film": false}      # 0 = nord, 90 = est, 180 = sud
## La RN7 : le même jour vers 15 h 30, place du soleil calculée. Couleurs choisies par Michel sur une planche de trois lumières (estimées).
const APRES_MIDI := {"haut": Color(0.15, 0.36, 0.70), "horizon": Color(0.72, 0.81, 0.90), "nuages": Color(1.0, 0.98, 0.94),
	"ambiance": Color(0.80, 0.85, 1.0), "force_ambiance": 0.48, "brume": Color(0.74, 0.80, 0.87),
	"soleil": Color(1.0, 0.91, 0.80), "force_soleil": 1.5, "hauteur": 40.3, "direction": 257.2, "film": true}
const SOIR := {"haut": Color(0.02, 0.035, 0.09), "horizon": Color(0.16, 0.13, 0.19), "nuages": Color(0.10, 0.10, 0.15),
	"ambiance": Color(0.50, 0.60, 0.95), "force_ambiance": 0.20, "brume": Color(0.05, 0.06, 0.10), "film": false}

const ECLAT_DES_NUAGES := Color(1.12, 1.12, 1.12)
const OMBRE_DES_NUAGES := Color(0.72, 0.78, 0.86)      # leur dessous, estimé
const OMBRE_COURTE := 24.0               # m
const ZONE_FINE := 16.0                  # m : avec le décor, la première zone
const FONDU := 0.8                       # part de la portée où les vraies ombres commencent à s'effacer

var jour := JOUR                         # la lumière de jour de ce lieu, choisie avant choisir_soir
var nuages_en_volume := true             # sur la RN7 : leur lumière est calculée pour son soleil
var _ciel := ProceduralSkyMaterial.new()
var _ciel_rn7: ShaderMaterial
var _soleil := DirectionalLight3D.new()
var _env := Environment.new()


## Ombres du soleil et lueur autour des lampes, selon le menu Graphismes.
## « portee » : m de vraies ombres pour le décor, en deux zones pour garder nette celle du scooter. 0 : le scooter seul.
func choisir_effets(ombres: bool, lueurs: bool, portee := 0.0) -> void:
	_soleil.shadow_enabled = ombres
	_env.glow_enabled = lueurs
	var loin := portee > 0.0
	# Une seule zone d'habitude : la cour est petite, deux coûtaient plus cher sans être plus belles.
	_soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if loin else DirectionalLight3D.SHADOW_ORTHOGONAL
	_soleil.directional_shadow_max_distance = portee if loin else OMBRE_COURTE
	_soleil.directional_shadow_split_1 = ZONE_FINE / portee if loin else 0.1


## Moins de brume quand on doit voir loin.
func choisir_brume(densite: float) -> void:
	_env.fog_density = densite


func choisir_soir(oui: bool) -> void:
	var c: Dictionary = SOIR if oui else jour
	_ciel.sky_top_color = c["haut"]
	_ciel.sky_horizon_color = c["horizon"]
	_ciel.ground_horizon_color = c["horizon"]
	_ciel.ground_bottom_color = Color(0.2, 0.169, 0.133) * (0.15 if oui else 1.0)
	_ciel.sky_cover_modulate = c["nuages"]
	_env.ambient_light_color = c["ambiance"]
	_env.ambient_light_energy = c["force_ambiance"]
	_env.fog_light_color = c["brume"]
	# « film » : les couleurs très claires s'arrondissent au lieu de devenir blanches, et l'image est un peu plus vive.
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if c["film"] else Environment.TONE_MAPPER_LINEAR
	_env.adjustment_enabled = c["film"]
	_env.sky.sky_material = _regler_ciel_rn7(c, oui) if jour["film"] and nuages_en_volume else _ciel
	_soleil.visible = not oui            # le téléphone a déjà le phare à calculer
	if not oui:
		_soleil.rotation_degrees = Vector3(-c["hauteur"], -c["direction"] + 180.0, 0)
		_soleil.light_color = c["soleil"]
		_soleil.light_energy = c["force_soleil"]


func _regler_ciel_rn7(c: Dictionary, soir: bool) -> ShaderMaterial:
	if _ciel_rn7 == null:
		_ciel_rn7 = ShaderMaterial.new()
		_ciel_rn7.shader = load("res://monde/ambiance/ciel_rn7.gdshader")
		_ciel_rn7.set_shader_parameter("nuages", load("res://monde/ambiance/nuages.png"))
	_ciel_rn7.set_shader_parameter("haut", c["haut"])
	_ciel_rn7.set_shader_parameter("horizon", c["horizon"])
	_ciel_rn7.set_shader_parameter("brume", c["brume"])
	_ciel_rn7.set_shader_parameter("clair", c["nuages"] if soir else (c["nuages"] as Color) * ECLAT_DES_NUAGES)
	_ciel_rn7.set_shader_parameter("ombre", (c["nuages"] as Color) * (OMBRE_DES_NUAGES if not soir else Color(0.6, 0.6, 0.6)))
	_ciel_rn7.set_shader_parameter("vers_soleil", soleil_du_jour())
	_ciel_rn7.set_shader_parameter("soleil", Color.BLACK if soir else c["soleil"])
	return _ciel_rn7


## Le soleil et la lumière d'ambiance, pour les matières qui les calculent elles-mêmes (relief_simple.gdshader).
func vers_soleil() -> Vector3:
	return _soleil.global_basis.z


## La même chose, mais toujours pour le jour de ce lieu, même si on commence le soir.
func soleil_du_jour() -> Vector3:
	return Basis.from_euler(Vector3(-deg_to_rad(jour["hauteur"]), deg_to_rad(180.0 - jour["direction"]), 0)).z


func force_soleil() -> Color:
	return _soleil.light_color.srgb_to_linear() * _soleil.light_energy


func force_ambiance() -> Color:
	return _env.ambient_light_color.srgb_to_linear() * _env.ambient_light_energy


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
	env.tonemap_white = 4.0
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.05
	env.glow_intensity = 1.1
	env.glow_strength = 1.15
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)

	var soleil := _soleil
	soleil.shadow_blur = 0.9          # ombre nette : le soleil est haut et le ciel clair
	soleil.directional_shadow_fade_start = FONDU
	choisir_effets(true, false)
	add_child(soleil)
	choisir_soir(false)
