class_name SonRoues
extends AudioStreamPlayer3D
## Le bruit des pneus sur le béton et des plaquettes de frein. Il écoute la moto et ne change rien.
## Sons fabriqués par outils/creer_sons.py, pas encore ceux du vrai G6.

const PNEUS := preload("res://moto/moteur/sons/pneus.wav")
const FREINS := preload("res://moto/moteur/sons/freins.wav")
const VOLUME_DB := -7.0
const VITESSE_FORTE := 14.0              # m/s : les pneus font leur bruit le plus fort (50 km/h)
const PART_FREIN_ARRIERE := 0.6          # l'arrière seul frotte moins fort
const RAYON := 0.24                      # m : le bruit du frein change un peu à chaque tour de roue

var force_pneus := 0.0                   # 0 .. 1
var force_freins := 0.0
var _numeros: Array[int] = []
var _angle := 0.0

@onready var _moto: MotoPhysique = get_parent()


func _ready() -> void:
	unit_size = 5.0
	volume_db = VOLUME_DB
	max_db = VOLUME_DB + 1.0
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = 2
	stream = voix
	play()
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	for boucle: AudioStreamWAV in [PNEUS, FREINS]:
		if boucle.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			boucle.loop_end = roundi(boucle.get_length() * boucle.mix_rate)
			boucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_numeros.append(lecture.play_stream(boucle, 0.0, -80.0))


func _process(dt: float) -> void:
	var allure := absf(_moto.vitesse)
	var vite := clampf(allure / VITESSE_FORTE, 0.0, 1.0)
	_angle = fposmod(_angle + allure / RAYON * dt, TAU)
	force_pneus = vite
	var serre := maxf(_moto.serrage.x, _moto.serrage.y * PART_FREIN_ARRIERE)
	force_freins = serre * smoothstep(0.1, 1.2, allure) * lerpf(0.5, 1.0, vite) * (1.0 + 0.12 * sin(_angle))
	_regler(0, force_pneus, lerpf(0.75, 1.2, vite))
	_regler(1, force_freins, lerpf(0.8, 1.1, vite))


func _regler(voix: int, force: float, hauteur: float) -> void:
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	lecture.set_stream_volume(_numeros[voix], linear_to_db(maxf(force, 0.0001)))
	lecture.set_stream_pitch_scale(_numeros[voix], hauteur)
