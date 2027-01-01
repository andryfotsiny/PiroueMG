class_name Ralenti
extends Node
## Le pilote est éjecté : le jeu ralentit un court moment, puis revient doucement à sa vitesse.
## Godot fait toujours autant de calculs par vraie seconde, chacun plus court : rien ne saccade.

const LENT := 0.35                       # part de la vitesse normale (estimé)
const DUREE := 1.5                       # vraies secondes, retour compris
const RETOUR := 0.5                      # s : la fin, où il accélère

var _reste := 0.0


func commencer() -> void:
	_reste = DUREE
	Engine.time_scale = LENT


func arreter() -> void:
	if _reste > 0.0:
		_reste = 0.0
		Engine.time_scale = 1.0


func en_cours() -> bool:
	return _reste > 0.0


func _process(dt: float) -> void:
	if _reste <= 0.0:
		return
	_reste -= dt / Engine.time_scale
	Engine.time_scale = (1.0 if _reste <= 0.0 else lerpf(1.0, LENT, smoothstep(0.0, RETOUR, _reste)))


## On quitte la balade en plein ralenti : le menu n'est pas au ralenti.
func _exit_tree() -> void:
	arreter()
