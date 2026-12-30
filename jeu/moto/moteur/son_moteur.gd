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
const DEMARREUR := preload("res://moto/moteur/sons/demarreur.wav")
const VOLUME_DB := -3.0
const SANS_GAZ := 0.7                    # force du son quand on lâche le gaz ...
const RALENTI := 0.85                    # ... et au ralenti
const TOURS_SILENCE := 1100.0            # en dessous, le moteur n'a pas encore pris

var _numeros: Array[int] = []            # une voix par boucle
var _force := 0.0

@onready var _moteur: MoteurScooter = get_node("../Moteur")
@onready var _moto: MotoPhysique = get_parent()


func _ready() -> void:
	unit_size = 5.0                      # m : à cette distance, le son a sa force normale
	volume_db = VOLUME_DB
	max_db = VOLUME_DB + 1.0             # même tout près, le son reste calme
	attenuation_filter_cutoff_hz = 20500.0
	var voix := AudioStreamPolyphonic.new()
	voix.polyphony = TOURS.size() + 2
	stream = voix
	play()
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	_moteur.demarre.connect(func() -> void: lecture.play_stream(DEMARREUR))
	for boucle: AudioStreamWAV in BOUCLES:
		if boucle.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			boucle.loop_end = roundi(boucle.get_length() * boucle.mix_rate)
			boucle.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_numeros.append(lecture.play_stream(boucle, 0.0, -80.0))


func _process(dt: float) -> void:
	var tours := _moteur.tours
	var gaz := _moteur.gaz_utile()
	var voulue := lerpf(SANS_GAZ, 1.0, sqrt(gaz)) if gaz > 0.0 or tours > 2600.0 else RALENTI
	if tours < TOURS_SILENCE:
		voulue = 0.0
	_force = lerpf(_force, voulue, 1.0 - exp(-10.0 * dt))
	var parts := melange(tours)
	var grave := _moto.reglages.grave        # pot sport : les quatre boucles restent ensemble
	var lecture := get_stream_playback() as AudioStreamPlaybackPolyphonic
	for i in TOURS.size():
		lecture.set_stream_volume(_numeros[i], linear_to_db(maxf(parts[i] * _force, 0.0001)))
		lecture.set_stream_pitch_scale(_numeros[i], maxf(tours / TOURS[i] * grave, 0.01))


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
