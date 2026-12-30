class_name SonClignotant
extends AudioStreamPlayer3D
## Le « clic » quand le clignotant s'allume et le « clac » quand il s'éteint, sous le compteur.
## Sons fabriqués par outils/creer_sons.py, pas encore ceux du vrai G6.

const CLIC := preload("res://moto/moteur/sons/clignotant_clic.wav")
const CLAC := preload("res://moto/moteur/sons/clignotant_clac.wav")


func _ready() -> void:
	unit_size = 3.0
	volume_db = -8.0
	max_db = -8.0


func battre(allume: bool) -> void:
	stream = CLIC if allume else CLAC
	play()
