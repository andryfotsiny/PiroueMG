class_name SonMoteur
extends AudioStreamPlayer3D
## Le bruit du vrai G6 de Michel, placé à l'endroit du moteur. Il écoute moteur_scooter.gd et ne change rien.
##
## Quatre boucles à des tours différents (outils/decouper_sons.py) jouent ensemble. On n'entend que les deux
## plus proches des tours actuels, jouées un peu plus vite ou un peu plus lentement pour tomber juste.
## Toutes avancent d'une explosion en même temps : ne jamais limiter leur vitesse, sinon elles se décalent.

const TOURS: Array[float] = [2000.0, 3000.0, 5000.0, 7200.0]
const BOUCLES: Array[AudioStreamWAV] = [
	preload("res://moto/moteur/sons/moteur_2000.wav"), preload("res://moto/moteur/sons/moteur_3000.wav"),
	preload("res://moto/moteur/sons/moteur_5000.wav"), preload("res://moto/moteur/sons/moteur_7200.wav")]
## Le premier son du jeu, calculé (outils/creer_son_gros_calibre.py) : mêmes tours, même longueur, même départ.
const GROS: Array[AudioStreamWAV] = [
	preload("res://moto/moteur/sons/gros_2000.wav"), preload("res://moto/moteur/sons/gros_3000.wav"),
	preload("res://moto/moteur/sons/gros_5000.wav"), preload("res://moto/moteur/sons/gros_7200.wav")]
const DEMARREUR := preload("res://moto/moteur/sons/demarreur.wav")
const VOLUME_DB := -3.0
const BRUIT_MAX_DB := 3.5                # un pot très bruyant s'en approche sans le dépasser : au-delà, le son grésille
const SANS_GAZ := 0.7                    # force du son quand on lâche le gaz ...
const RALENTI := 0.85                    # ... et au ralenti
const TOURS_SILENCE := 1100.0            # en dessous, le moteur n'a pas encore pris

var _numeros: Array[int] = []            # une voix par boucle
var _gros: Array[int] = []               # vide tant qu'aucun pot n'en a besoin
var _force := 0.0

@onready var _moteur: MoteurScooter = get_node("../Moteur")
@onready var _moto: MotoPhysique = get_parent()


func _ready() -> void:
	bus = &"Moteur"
	unit_size = 5.0                      # m : à cette distance, le son a sa force normale
	attenuation_filter_cutoff_hz = 20500.0
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = TOURS.size() * 3 + 2          # les huit boucles, les quatre anciennes qui s'arrêtent, le démarreur
	stream = voix
	play()
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	_moteur.demarre.connect(func() -> void: lecture.play_stream(DEMARREUR))
	_numeros = _lancer(BOUCLES, lecture)


func _lancer(boucles: Array[AudioStreamWAV], lecture: AudioStreamPlaybackPolyphonic) -> Array[int]:
	var numeros: Array[int] = []
	for boucle: AudioStreamWAV in boucles:
		if boucle.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			boucle.loop_end = roundi(boucle.get_length() * boucle.mix_rate)
			boucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
		numeros.append(lecture.play_stream(boucle, 0.0, -80.0))
	return numeros


## Les huit boucles doivent partir ensemble : quand un pot demande le gros son, on relance tout.
func _preparer_gros_son(lecture: AudioStreamPlaybackPolyphonic) -> void:
	for numero: int in _numeros:
		lecture.stop_stream(numero)
	_numeros = _lancer(BOUCLES, lecture)
	_gros = _lancer(GROS, lecture)


func _process(dt: float) -> void:
	var tours := _moteur.tours
	var gaz := _moteur.gaz_utile()
	var voulue := lerpf(SANS_GAZ, 1.0, sqrt(gaz)) if gaz > 0.0 or tours > 2600.0 else RALENTI
	if tours < TOURS_SILENCE:
		voulue = 0.0
	_force = lerpf(_force, voulue, 1.0 - exp(-10.0 * dt))
	volume_db = VOLUME_DB + BRUIT_MAX_DB * tanh(_moto.reglages.bruit_db / BRUIT_MAX_DB)
	max_db = volume_db + 1.0             # même tout près, le son reste calme
	var parts := melange(tours)
	var grave := _moto.reglages.grave        # pot sport : les quatre boucles restent ensemble
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	var gros := _moto.reglages.gros_son
	if gros > 0.0 and _gros.is_empty():
		_preparer_gros_son(lecture)
	for i in TOURS.size():
		var vitesse := maxf(tours / TOURS[i] * grave, 0.01)
		_regler(lecture, _numeros[i], parts[i] * cos(gros * PI / 2.0), vitesse)
		if not _gros.is_empty():
			_regler(lecture, _gros[i], parts[i] * sin(gros * PI / 2.0), vitesse)


func _regler(lecture: AudioStreamPlaybackPolyphonic, numero: int, part: float, vitesse: float) -> void:
	lecture.set_stream_volume(numero, linear_to_db(maxf(part * _force, 0.0001)))
	lecture.set_stream_pitch_scale(numero, vitesse)


## Force de chaque boucle pour ces tours. La somme des carrés vaut 1 : le volume ne saute pas.
static func melange(tours: float) -> Array[float]:
	var parts: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var i := 0
	while i < TOURS.size() - 2 and tours > TOURS[i + 1]:
		i += 1
	var place := clampf(log(maxf(tours, 1.0) / TOURS[i]) / log(TOURS[i + 1] / TOURS[i]), 0.0, 1.0)
	parts[i] = cos(place * PI / 2.0)
	parts[i + 1] = sin(place * PI / 2.0)
	return parts
