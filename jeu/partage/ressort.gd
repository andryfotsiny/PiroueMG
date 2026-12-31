class_name Ressort
extends RefCounted
## Un ressort avec un amortisseur : il va vers la valeur voulue, dépasse un peu, puis se calme.
## Le calcul est exact : le résultat est le même à 30 ou à 60 images par seconde.

var valeur := 0.0
var elan := 0.0                 # par seconde

var _rythme: float              # battements par seconde
var _amorti: float              # 0 = se balance sans fin, 1 = ne dépasse pas


func _init(rythme: float, amorti: float) -> void:
	_rythme = rythme
	_amorti = clampf(amorti, 0.05, 0.99)


func avancer(voulue: float, dt: float) -> float:
	var w := TAU * _rythme
	var tourne := w * sqrt(1.0 - _amorti * _amorti)
	var reste := exp(-_amorti * w * dt)
	var ecart := valeur - voulue
	var c := cos(tourne * dt)
	var s := sin(tourne * dt) / tourne
	valeur = voulue + reste * (ecart * c + (elan + _amorti * w * ecart) * s)
	elan = reste * (elan * c - (_amorti * w * elan + w * w * ecart) * s)
	return valeur


## 0 au début, 1 à plein effet, en proportion entre les deux.
static func effet(mesure: float, bornes: Vector2) -> float:
	return clampf(inverse_lerp(bornes.x, bornes.y, mesure), 0.0, 1.0)


## Un coup : la valeur part, puis revient.
func pousser(coup: float) -> void:
	elan += coup


func poser(ou: float) -> void:
	valeur = ou
	elan = 0.0
