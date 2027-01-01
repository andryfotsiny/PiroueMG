class_name Sol
extends RefCounted
## Ce qu'il y a sous les roues, et ce que ça change pour la conduite. Toutes les valeurs sont estimées.

# nom -> [adhérence, en part du goudron sec (0,9) ; résistance au roulement, en part du poids ; hauteur des bosses, 1 = goudron ;
#         guidon qui flotte, de 0 à 1]
const TOUS := {
	"goudron": [1.0, 0.018, 1.0, 0.0],
	"terre": [0.56, 0.035, 2.5, 0.0],
	"gravier": [0.50, 0.055, 2.2, 0.4],
	"herbe": [0.44, 0.075, 3.0, 0.2],
	"sable": [0.39, 0.23, 1.5, 1.0],
	"boue": [0.33, 0.25, 2.0, 0.8],
}

static var _faits := {}

var nom := "goudron"                     # celui qui compte le plus
var adherence := 1.0
var roule := 0.018
var bosses := 1.0
var flotte := 0.0


static func de(quel: String) -> Sol:
	if not _faits.has(quel):
		var s := Sol.new()
		s.nom = quel
		s.adherence = TOUS[quel][0]
		s.roule = TOUS[quel][1]
		s.bosses = TOUS[quel][2]
		s.flotte = TOUS[quel][3]
		_faits[quel] = s
	return _faits[quel]


## Entre deux sols : 0 = le premier, 1 = le deuxième. On ne passe jamais d'un coup de l'un à l'autre.
static func entre(a: String, b: String, part: float) -> Sol:
	if part <= 0.0 or a == b:
		return de(a)
	if part >= 1.0:
		return de(b)
	var x := de(a)
	var y := de(b)
	var s := Sol.new()
	s.nom = a if part < 0.5 else b
	s.adherence = lerpf(x.adherence, y.adherence, part)
	s.roule = lerpf(x.roule, y.roule, part)
	s.bosses = lerpf(x.bosses, y.bosses, part)
	s.flotte = lerpf(x.flotte, y.flotte, part)
	return s
