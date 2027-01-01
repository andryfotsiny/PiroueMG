class_name SonChoc
extends AudioStreamPlayer3D
## Le bruit quand le scooter ou le pilote tape quelque chose. Plus le coup est fort, plus il est fort et grave.
## Sons fabriqués par outils/creer_sons.py, pas de vrais enregistrements.

const CHOC := preload("res://moto/moteur/sons/choc.wav")
const CORPS := preload("res://moto/moteur/sons/corps.wav")
const CASSE := preload("res://moto/moteur/sons/casse.wav")
const FORCES := Vector2(0.8, 12.0)       # m/s perdus dans le coup : le plus faible qu'on entend, le plus fort (estimé)
const VOLUMES := Vector2(-24.0, -5.0)     # dB
const REPOS := 0.10                      # s entre deux bruits du même objet, sauf si le suivant est bien plus fort

var dernier := {}                        # nom -> [force, depuis] : sert aussi aux essais


func _ready() -> void:
	bus = &"Chocs"
	unit_size = 8.0
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = 6
	stream = voix
	play()


func _process(dt: float) -> void:
	for nom: String in dernier:
		dernier[nom][1] += dt


## force : m/s perdus dans le coup.
func cogner(force: float) -> void:
	_jouer("scooter", CHOC, force)


## Un plastique casse.
func casser(force: float) -> void:
	_jouer("casse", CASSE, force)


func cogner_corps(force: float) -> void:
	_jouer("pilote", CORPS, force)


func _jouer(nom: String, son: AudioStream, force: float) -> void:
	if force < FORCES.x:
		return
	if dernier.has(nom) and dernier[nom][1] < REPOS and force < dernier[nom][0] * 1.5:
		return
	dernier[nom] = [force, 0.0]
	var part := sqrt(clampf(inverse_lerp(FORCES.x, FORCES.y, force), 0.0, 1.0))
	(get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(son, 0.0, lerpf(VOLUMES.x, VOLUMES.y, part), lerpf(1.25, 0.9, part) * randf_range(0.94, 1.06))
