class_name SonRoues
extends AudioStreamPlayer3D
## Le bruit des pneus sur la route, des plaquettes de frein, du vent, du pneu qui glisse et de la béquille qui frotte. Il écoute la moto et ne change rien.
## Sons fabriqués par outils/creer_sons.py, pas encore ceux du vrai G6.

const PNEUS := preload("res://moto/moteur/sons/pneus.wav")
const FREINS := preload("res://moto/moteur/sons/freins.wav")
const VENT := preload("res://moto/moteur/sons/vent.wav")
const CRISSE := preload("res://moto/moteur/sons/crisse.wav")
const FROTTE := preload("res://moto/moteur/sons/frotte.wav")
const VOLUME_DB := -7.0
const VITESSE_FORTE := 14.0              # m/s (50 km/h) : le bruit des pneus vaut 1
const PNEUS_PLUS_VITE := 0.7             # en plus quand on atteint VITESSE_VENT
const VITESSE_VENT := 29.0               # m/s (105 km/h) : le vent souffle à pleine force
const FORCE_VENT := 2.0
const VENT_BAISSE := 0.75                # couché derrière le guidon, on l'entend moins
const PART_FREIN_ARRIERE := 0.6          # l'arrière seul frotte moins fort
const RAYON := 0.24                      # m : le bruit du frein change un peu à chaque tour de roue

var force_pneus := 0.0                   # 0 .. 1
var force_freins := 0.0
var force_vent := 0.0
var force_crisse := 0.0
var force_frotte := 0.0
var _voix: Array[AudioStreamPlaybackPolyphonic] = []      # une par bruit
var _numeros: Array[int] = []
var _vent := AudioStreamPlayer3D.new()   # à part : le joueur règle son volume
var _angle := 0.0

@onready var _moto: MotoPhysique = get_parent()


func _ready() -> void:
	_vent.bus = &"Vent"
	add_child(_vent)
	for lecteur: AudioStreamPlayer3D in [self, _vent]:
		lecteur.unit_size = 5.0
		lecteur.volume_db = VOLUME_DB
		lecteur.max_db = VOLUME_DB + 1.0
		var voix := AudioStreamPolyphonic.new()
		voix.polyphony = 5
		lecteur.stream = voix
		lecteur.play()
	for boucle: AudioStreamWAV in [PNEUS, FREINS, VENT, CRISSE, FROTTE]:
		if boucle.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			boucle.loop_end = roundi(boucle.get_length() * boucle.mix_rate)
			boucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_voix.append((_vent if boucle == VENT else self).get_stream_playback() as AudioStreamPlaybackPolyphonic)
		_numeros.append(_voix[-1].play_stream(boucle, 0.0, -80.0))


func _process(dt: float) -> void:
	var allure := absf(_moto.vitesse)
	var vite := clampf(allure / VITESSE_FORTE, 0.0, 1.0)
	_angle = fposmod(_angle + allure / RAYON * dt, TAU)
	var tres_vite := clampf((allure - VITESSE_FORTE) / (VITESSE_VENT - VITESSE_FORTE), 0.0, 1.3)
	force_pneus = vite + PNEUS_PLUS_VITE * tres_vite if not _moto.a_terre else 0.0      # couchée, elle ne roule plus
	var glisse := 0.0 if _moto.a_terre else maxf(smoothstep(0.05, 0.5, _moto.pneus.glisse), maxf(_moto.freins.bloque.x, _moto.freins.bloque.y * 0.8) * smoothstep(1.0, 4.0, allure))
	var goudron := smoothstep(0.7, 0.95, _moto.sol)
	force_crisse = 0.9 * glisse * goudron
	force_pneus += glisse * (1.0 - goudron)                     # sur la terre, ça ne crisse pas : ça racle
	force_frotte = 1.1 * _moto.frottement() * smoothstep(0.5, 6.0, allure) * lerpf(0.4, 1.0, goudron)
	force_vent = FORCE_VENT * pow(minf(allure / VITESSE_VENT, 1.2), 2.2) * lerpf(1.0, VENT_BAISSE, _moto.part_boule)
	var serre := maxf(_moto.serrage.x, _moto.serrage.y * PART_FREIN_ARRIERE)
	force_freins = serre * smoothstep(0.1, 1.2, allure) * lerpf(0.5, 1.0, vite) * (1.0 + 0.12 * sin(_angle))
	_regler(0, force_pneus, lerpf(0.75, 1.2, vite) + 0.25 * tres_vite)
	_regler(1, force_freins, lerpf(0.8, 1.1, vite))
	_regler(3, force_crisse, lerpf(0.85, 1.15, _moto.pneus.glisse))
	_regler(4, force_frotte, lerpf(0.8, 1.15, vite))
	_regler(2, force_vent, lerpf(0.8, 1.25, minf(allure / VITESSE_VENT, 1.2)))


func _regler(voix: int, force: float, hauteur: float) -> void:
	_voix[voix].set_stream_volume(_numeros[voix], linear_to_db(maxf(force, 0.0001)))
	_voix[voix].set_stream_pitch_scale(_numeros[voix], hauteur)
