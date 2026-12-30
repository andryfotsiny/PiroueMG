class_name ChronoCourse
extends RefCounted
## Mesure une course : temps, vitesses et freinage. Ne connaît ni l'écran ni le feu : on lui donne les mètres et la vitesse.
## Le temps part quand le scooter bouge, comme sur une vraie piste. La réaction du pilote est comptée à part.

enum Etat { ATTENTE, COURSE, FREINAGE, FINI }

const BORNES: Array[int] = [100, 300, 500]          # m
const VITESSES: Array[int] = [60, 80]               # km/h
const FREINAGE_MIN := 30.0                          # km/h : plus lentement, le freinage ne dit rien
const PAS := 1.0 / 60.0

var etat := Etat.ATTENTE
var longueur := 500.0
var temps := 0.0
var a_vitesse: Dictionary[int, float] = {}           # km/h -> secondes
var a_distance: Dictionary[int, float] = {}          # m -> secondes
var pointe := 0.0                                    # km/h, jusqu'à l'arrivée
var freine_de := 0.0                                 # km/h au début du freinage
var freinage := -1.0                                 # m pour s'arrêter, -1 = pas mesuré

var _metres := 0.0
var _vitesse := 0.0
var _debut_frein := -1.0


func partir(longueur_: float) -> void:
	longueur = longueur_
	etat = Etat.COURSE
	temps = 0.0
	a_vitesse.clear()
	a_distance.clear()
	pointe = 0.0
	freine_de = 0.0
	freinage = -1.0
	_metres = 0.0
	_vitesse = 0.0
	_debut_frein = -1.0


## Un pas de temps. « metres » : depuis le départ. Répond la borne passée à l'instant, ou 0.
func avancer(dt: float, metres: float, vitesse: float, frein: bool) -> int:
	var passee := 0
	if etat == Etat.COURSE:
		pointe = maxf(pointe, vitesse * 3.6)
		for v: int in VITESSES:
			if not a_vitesse.has(v) and vitesse * 3.6 >= v:
				a_vitesse[v] = temps + dt * _part(_vitesse * 3.6, vitesse * 3.6, v)
		for d: int in BORNES:
			if d <= longueur and not a_distance.has(d) and metres >= d:
				a_distance[d] = temps + dt * _part(_metres, metres, d)
				passee = d
		temps += dt
		if metres >= longueur:
			temps = a_distance[int(longueur)]
			etat = Etat.FREINAGE
	elif etat == Etat.FREINAGE:
		if not frein and vitesse > 0.0:              # frein lâché : on recommencera au prochain appui
			_debut_frein = -1.0
		elif frein and _debut_frein < 0.0 and vitesse > 0.0:
			_debut_frein = metres
			freine_de = vitesse * 3.6
		if vitesse <= 0.0:
			if _debut_frein >= 0.0 and freine_de >= FREINAGE_MIN:
				freinage = metres - _debut_frein
			etat = Etat.FINI
	_metres = metres
	_vitesse = vitesse
	return passee


## Le mur du fond a arrêté le scooter : la distance de freinage ne veut rien dire.
func oublier_freinage() -> void:
	freinage = -1.0


## Où se trouve la valeur entre deux pas, de 0 à 1. Le temps est ainsi plus fin qu'une image.
static func _part(avant: float, apres: float, valeur: float) -> float:
	return clampf(inverse_lerp(avant, apres, valeur), 0.0, 1.0) if apres > avant else 0.0


## La même course faite par le calcul, avec la physique du jeu : gaz à fond, pilote assis, tout droit.
## Le freinage part de « freine_de_ » km/h avec les deux freins, pour comparer à vitesse égale.
static func calculer(reglages: ReglagesMoto, longueur_: float, freine_de_: float) -> ChronoCourse:
	var c := ChronoCourse.new()
	c.partir(longueur_)
	var moto := MotoPhysique.new()                   # jamais posée dans le monde : seulement ses forces
	moto.reglages = reglages
	moto.moteur_tourne = true
	moto.gaz = 1.0
	var metres := 0.0
	while c.etat == Etat.COURSE and c.temps < 120.0:
		moto.avancer_vitesse(PAS)
		metres += moto.vitesse * PAS
		if moto.vitesse > 0.0:
			c.avancer(PAS, metres, moto.vitesse, false)
	if freine_de_ >= FREINAGE_MIN:
		moto.gaz = 0.0
		moto.frein = true
		moto.vitesse = freine_de_ / 3.6
		c.freine_de = freine_de_
		c.freinage = 0.0
		while moto.vitesse > 0.0:
			moto.avancer_vitesse(PAS)
			c.freinage += moto.vitesse * PAS
	moto.free()
	return c
