class_name Klaxon
extends AudioStreamPlayer3D
## Le klaxon sonne tant qu'on appuie. Il n'a pas besoin du moteur (manuel, page 3-9).
## Son fabriqué par outils/creer_sons.py, pas encore celui du vrai G6.

const SON := preload("res://moto/moteur/sons/klaxon.wav")
const VOLUME_DB := -6.0
const COUPURE := 0.03                 # s pour monter et pour s'éteindre : sinon on entend un claquement

var appuye := false
var _force := 0.0


func _ready() -> void:
	unit_size = 6.0
	max_db = VOLUME_DB
	var son := SON.duplicate() as AudioStreamWAV
	son.loop_end = roundi(son.get_length() * son.mix_rate)
	son.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream = son


func _process(dt: float) -> void:
	_force = move_toward(_force, 1.0 if appuye else 0.0, dt / COUPURE)
	volume_db = VOLUME_DB + linear_to_db(maxf(_force, 0.0001))
	if _force == 0.0 and playing:
		stop()


func appuyer(oui: bool) -> void:
	if oui and not appuye and not playing:
		play()
	appuye = oui
