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
const AVANT_BLOQUE := 1.7                # par seconde : roue avant bloquée, on tombe vite
const ARRIERE_BLOQUE := 0.4
const TOUT_DROIT := 0.15                 # part de l'adhérence prise par le virage
const GLISSE_TOUT_DROIT := 0.35
const ZIGZAG_DEG := 3.5                  # l'arrière bloqué balance
const FREIN_COUTE := 1.5                 # m/s² perdus en glissant

var glisse := 0.0
var demande := 0.0                       # 1 = juste la limite
var _temps := 0.0
var derive := 0.0                        # radians, + = le nez vers la gauche


## m/s² que les pneus donnent pour tourner, quand « en_long » sert déjà à freiner ou à pousser.
func reste_pour_tourner(en_long: float, adherence: float) -> float:
	var tout := adherence * G * lerpf(1.0, PART_GLISSANT, glisse)
	return sqrt(maxf(tout * tout - en_long * en_long, pow(COTE_MINI * tout, 2.0)))


func avancer(en_long: float, en_travers: float, adherence: float, vitesse: float, aide: bool, bloque: Vector2, dt: float) -> void:
	demande = Vector2(en_long, en_travers).length() / (adherence * G)
	_temps += dt
	var travers := absf(en_travers) / (adherence * G)
	var montee := 0.0                    # par seconde
	if vitesse > VITESSE_MIN:
		if demande > 1.0:
			montee += GLISSE_DEBUT + GLISSE_VITE * (demande - 1.0)
		montee += AVANT_BLOQUE * bloque.x + (ARRIERE_BLOQUE + GLISSE_VITE * travers) * bloque.y
	var au_plus := GLISSE_AIDEE if aide else 1.0
	if bloque.x == 0.0 and demande <= 1.0 and travers < TOUT_DROIT:      # l'arrière seul, tout droit : ça dérape sans tomber
		au_plus = maxf(minf(au_plus, GLISSE_TOUT_DROIT), glisse - REPREND * dt)
	glisse = clampf(glisse + (montee if montee > 0.0 else -REPREND) * dt, 0.0, au_plus)
	var voulue := deg_to_rad(DERIVE_DEG) * glisse * clampf(en_travers / 3.0, -1.0, 1.0)
	voulue += deg_to_rad(ZIGZAG_DEG) * bloque.y * sin(_temps * 5.0)
	derive = lerpf(derive, voulue, 1.0 - exp(-8.0 * dt))


func reposer() -> void:
	glisse = 0.0
	demande = 0.0
	derive = 0.0
