class_name Pneus
extends RefCounted
## Ce que les pneus peuvent tenir. Une seule adhérence sert à freiner ET à tourner : ce que le frein prend, le virage ne l'a plus.
## Trop demander fait glisser. La glisse monte de 0 à 1 ; à 1, un scooter sans aide tombe. Toutes les valeurs sont estimées.

const G := 9.81
const SOLS := {"goudron": 1.0, "terre": 0.56, "mouille": 0.61}     # part de l'adhérence sur goudron sec : 0,9 ; 0,5 ; 0,55
const VITESSE_MIN := 4.0                 # m/s : plus lentement, le pilote rattrape avec le pied
const GLISSE_DEBUT := 0.3                # par seconde, dès que la limite est passée
const GLISSE_VITE := 2.5                 # par seconde, pour chaque fois la limite en trop
const REPREND := 1.6                     # par seconde : le pneu raccroche quand on demande moins
const PART_GLISSANT := 0.85              # un pneu qui glisse tient moins
const COTE_MINI := 0.2                   # part gardée pour tourner, même en freinant à fond
const GLISSE_AIDEE := 0.5                # niveau Débutant : la glisse s'arrête là
const DERIVE_DEG := 14.0                 # l'arrière sort du virage, au plus
const FREIN_COUTE := 1.5                 # m/s² perdus en glissant

var glisse := 0.0
var demande := 0.0                       # 1 = juste la limite
var derive := 0.0                        # radians, + = le nez vers la gauche


## m/s² que les pneus donnent pour tourner, quand « en_long » sert déjà à freiner ou à pousser.
func reste_pour_tourner(en_long: float, adherence: float) -> float:
	var tout := adherence * G * lerpf(1.0, PART_GLISSANT, glisse)
	return sqrt(maxf(tout * tout - en_long * en_long, pow(COTE_MINI * tout, 2.0)))


## Le plus que l'aide laisse au frein, pour garder le virage déjà pris.
func reste_pour_freiner(en_travers: float, adherence: float) -> float:
	var tout := adherence * G
	return sqrt(maxf(tout * tout - en_travers * en_travers, pow(0.25 * tout, 2.0)))


func avancer(en_long: float, en_travers: float, adherence: float, vitesse: float, aide: bool, dt: float) -> void:
	demande = Vector2(en_long, en_travers).length() / (adherence * G)
	if vitesse > VITESSE_MIN and demande > 1.0:
		glisse += (GLISSE_DEBUT + GLISSE_VITE * (demande - 1.0)) * dt
	else:
		glisse -= REPREND * dt
	glisse = clampf(glisse, 0.0, GLISSE_AIDEE if aide else 1.0)
	var voulue := deg_to_rad(DERIVE_DEG) * glisse * clampf(en_travers / 3.0, -1.0, 1.0)
	derive = lerpf(derive, voulue, 1.0 - exp(-8.0 * dt))


func reposer() -> void:
	glisse = 0.0
	demande = 0.0
	derive = 0.0
