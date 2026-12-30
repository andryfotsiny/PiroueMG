class_name BancEssai
extends RefCounted
## Le chronomètre du banc d'essai : 0 à 60 km/h et vitesse de pointe.
## « mesurer » fait le même essai d'un coup, sans dessin, avec la vraie conduite du jeu : mêmes chiffres qu'en direct.

const PAS := 1.0 / 60.0
const SOIXANTE := 60.0 / 3.6             # m/s
const CINQUANTE := 50.0 / 3.6
const STABLE := 0.05                     # m/s gagnés en une seconde : en dessous, elle ne monte plus
const DUREE_MAX := 45.0

var chrono := 0.0
var temps_60 := 0.0                      # 0 tant que 60 km/h n'est pas atteint
var pointe := 0.0                        # m/s
var fini := false
var _avant := 0.0                        # vitesse une seconde plus tôt
var _prochain := 1.0


func noter(vitesse: float, dt: float) -> void:
	chrono += dt
	pointe = maxf(pointe, vitesse)
	if temps_60 == 0.0 and vitesse >= SOIXANTE:
		temps_60 = chrono
	if chrono >= _prochain:
		fini = chrono > 3.0 and vitesse - _avant < STABLE or chrono >= DUREE_MAX
		_avant = vitesse
		_prochain += 1.0


## {"vitesse": km/h, "temps": s de 0 à 60 (0 = jamais), "arret": m depuis 50 km/h}
static func mesurer(reglages: ReglagesMoto) -> Dictionary:
	var moto := MotoPhysique.new()
	moto.reglages = reglages
	moto.moteur_tourne = true
	moto.gaz = 1.0
	var essai := BancEssai.new()
	while not essai.fini:
		moto.avancer_vitesse(PAS)
		essai.noter(moto.vitesse, PAS)
	moto.gaz = 0.0
	moto.frein = true
	moto.vitesse = CINQUANTE
	var arret := 0.0
	while moto.vitesse > 0.0:
		moto.avancer_vitesse(PAS)
		arret += moto.vitesse * PAS
	moto.free()
	return {"vitesse": essai.pointe * 3.6, "temps": essai.temps_60, "arret": arret}
