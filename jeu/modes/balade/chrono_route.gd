class_name ChronoRoute
extends RefCounted
## Le chrono d'une vraie route : un temps à chaque kilomètre. Ne connaît ni l'écran ni la route : on lui donne les mètres.
## Le temps part quand le scooter avance, et continue pendant les chutes.

enum Etat { ATTENTE, PRET, COURSE, FINI }

const KILOMETRE := 1000.0
const SAUT_MAX := 60.0                   # m d'un coup : il a coupé d'un bout de route à un autre

var etat := Etat.ATTENTE
var longueur := 5000.0
var temps := 0.0
var passages: Array[float] = []          # temps total à chaque kilomètre, puis à l'arrivée
var pointe := 0.0                        # km/h
var chutes := 0
var debutant := false                    # vrai si l'aide a servi, même un instant
var coupe := false                       # raccourci : le temps ne compte pas

var _metres := 0.0


func preparer(longueur_: float) -> void:
	etat = Etat.PRET
	longueur = longueur_
	temps = 0.0
	passages.clear()
	pointe = 0.0
	chutes = 0
	debutant = false
	coupe = false
	_metres = 0.0


## Un pas de temps. « metres » : depuis le départ, le long de la route. Vrai quand un kilomètre vient d'être passé.
func avancer(dt: float, metres: float, vitesse: float, aide: bool) -> bool:
	if etat == Etat.PRET and vitesse > 0.0:
		etat = Etat.COURSE
		_metres = metres
	if etat != Etat.COURSE:
		return false
	debutant = debutant or aide
	pointe = maxf(pointe, vitesse * 3.6)
	if metres - _metres > SAUT_MAX:
		coupe = true
		etat = Etat.ATTENTE
		return false
	var passe := false
	var borne := KILOMETRE * (passages.size() + 1)
	if borne > longueur - KILOMETRE / 2.0:            # la route fait 5 001 m : le dernier kilomètre va jusqu'au bout
		borne = longueur
	if metres >= borne:
		passages.append(temps + dt * clampf(inverse_lerp(_metres, metres, borne), 0.0, 1.0))      # plus fin qu'un calcul
		passe = true
	temps += dt
	_metres = metres
	if passe and borne >= longueur:
		temps = passages[-1]
		etat = Etat.FINI
	return passe


func compter_chute() -> void:
	if etat == Etat.COURSE:
		chutes += 1


## km/h
func moyenne() -> float:
	return longueur / temps * 3.6 if temps > 0.0 else 0.0


## Ce qu'on garde d'un record.
func resume(pieces: Array[String]) -> Dictionary:
	return {"temps": temps, "passages": passages.duplicate(), "pointe": pointe, "moyenne": moyenne(), "chutes": chutes, "pieces": pieces.duplicate()}


## Le temps de chaque kilomètre tout seul.
static func par_kilometre(passages_: Array) -> Array[float]:
	var liste: Array[float] = []
	for i in passages_.size():
		liste.append(passages_[i] - (passages_[i - 1] if i > 0 else 0.0))
	return liste


## 5:03,27
static func ecrire(secondes: float) -> String:
	var centiemes := roundi(secondes * 100.0)
	return "%d:%02d,%02d" % [centiemes / 6000, centiemes / 100 % 60, centiemes % 100]


## +3,20 s ou −1,05 s
static func ecrire_ecart(secondes: float) -> String:
	secondes = snappedf(secondes, 0.01)
	return (("" if secondes == 0.0 else "+" if secondes > 0.0 else "−") + "%.2f s" % absf(secondes)).replace(".", ",")
