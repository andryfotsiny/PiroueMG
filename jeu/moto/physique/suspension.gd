class_name Suspension
extends RefCounted
## Les bosses de la route et ce qu'elles font aux pneus. La moto est posée sur un ressort au-dessus de chaque roue :
## quand la route descend sous une roue, le pneu appuie moins et tient moins.
## Les bosses sont petites et inventées au hasard : on n'a aucune mesure de celles de la RN7. Tout est estimé.

const G := 9.81
const PETITE := Vector2(3.0, 0.004)      # longueur et hauteur, en m, d'une petite bosse sur le goudron
const GRANDE := Vector2(12.0, 0.010)     # et d'une longue
const TERRE := 2.5                       # la terre : bosses plus hautes
const BATTEMENTS := 2.2                  # par seconde, comme à l'image
const AMORTI := 0.38
const APPUI_MINI := 0.4
const RACCROCHE := 0.5                   # par seconde : un pneu allégé met du temps à bien coller de nouveau
const VITESSE_MIN := 2.0                 # m/s

var ecart := 1.26                       # m entre les roues, donné par la moto
var rugosite := 1.0                      # 1 = goudron
var appui := 1.0                         # part du poids sur les pneus : moins de 1 = ils tiennent moins
var _bruit := FastNoiseLite.new()
var _sol := Vector2.ZERO
var _caisse := Vector2.ZERO
var _elan := Vector2.ZERO


func _init() -> void:
	_bruit.frequency = 1.0
	_bruit.seed = 7


static func rugosite_de(sol: float) -> float:
	return TERRE if is_equal_approx(sol, Pneus.SOLS["terre"]) else 1.0


## Hauteur du sol sous la roue avant et la roue arrière, en m, après « chemin » mètres.
func bosses(chemin: float) -> Vector2:
	return Vector2(_bosse(chemin), _bosse(chemin - ecart)) * rugosite


func _bosse(x: float) -> float:
	return _bruit.get_noise_2d(x / PETITE.x, 0.0) * PETITE.y + _bruit.get_noise_2d(x / GRANDE.x, 50.0) * GRANDE.y


## tenue : 1 = amortisseurs d'origine, moins = le pneu garde mieux le contact.
func avancer(chemin: float, vitesse: float, sol: float, tenue: float, dt: float) -> void:
	rugosite = move_toward(rugosite, rugosite_de(sol), 6.0 * dt)
	var nouveau := bosses(chemin)
	if vitesse < VITESSE_MIN:
		_sol = nouveau
		_caisse = nouveau
		_elan = Vector2.ZERO
		appui = 1.0
		return
	var w := TAU * BATTEMENTS
	var monte := (nouveau - _sol) / dt
	_sol = nouveau
	var pousse := (_sol - _caisse) * w * w + (monte - _elan) * 2.0 * AMORTI * w      # m/s², ce que le ressort ajoute au poids
	_elan += pousse * dt
	_caisse += _elan * dt
	var instant := clampf(1.0 + (pousse.x + pousse.y) / 2.0 / G * tenue, APPUI_MINI, 1.0)
	appui = minf(instant, appui + RACCROCHE * dt)


## Hauteur du scooter sur ses amortisseurs, en m, à cause des bosses.
func hauteur() -> float:
	return (_caisse.x + _caisse.y) / 2.0


func reposer() -> void:
	appui = 1.0
	_sol = Vector2.ZERO
	_caisse = Vector2.ZERO
	_elan = Vector2.ZERO
