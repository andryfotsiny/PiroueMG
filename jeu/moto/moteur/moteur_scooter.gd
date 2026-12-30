class_name MoteurScooter
extends Node
## Le moteur du G6 : tours par minute et essence. Moteur éteint, la moto n'accélère pas.
## Le compteur affiche ces valeurs, et son_moteur.gd en fait le bruit.
##
## Le G6 n'a pas de vitesses à passer : une courroie (CVT) garde le moteur dans les tours utiles
## pendant l'accélération, puis les tours suivent la vitesse.

signal tours_changes(tours_par_minute: float)
signal essence_changee(litres: float)
signal demarre                           # le démarreur commence à tourner

const LITRES_RESERVE := 1.5              # manuel : il reste une barre
const TOURS_A_L_ARRET_GAZ := 2400.0      # la courroie commence à tirer
const TOURS_PAR_KMH := 55.0              # tours ajoutés par km/h : 3500 à 20 km/h, 7300 à 90 km/h
const TOURS_EFFORT := 1300.0             # en plus, à plein gaz, tant que la vitesse monte
const MONTEE := 6.0                      # vitesse de montée des tours ...
const DESCENTE := 2.5                    # ... et de descente, plus lente (mesurée sur le vrai)
const DUREE_DEMARREUR := 0.5             # secondes avant que le moteur prenne
const TOURS_DEMARREUR := 300.0
const TOURS_FREIN := 5500.0              # plein gaz, frein serré : l'embrayage patine
const ARRET := 5.0                       # vitesse de descente des tours quand on coupe
const VITESSE_POUR_COUPER := 0.5         # m/s : on ne coupe pas le moteur en roulant
const LITRES_HEURE_RALENTI := 0.35
const LITRES_HEURE_PLEIN_GAZ := 2.8

var tours := 0.0
var allume := false
var _depuis := 0.0                       # secondes depuis le coup de démarreur
var essence := 6.0                       # litres

@onready var _moto: MotoPhysique = get_parent()


func _physics_process(dt: float) -> void:
	_depuis += dt
	var a_pris := allume and _depuis > DUREE_DEMARREUR
	_moto.moteur_tourne = a_pris
	var voulus := 0.0
	if allume:
		voulus = _tours_voulus() if a_pris else TOURS_DEMARREUR
	var rapidite := MONTEE if voulus > tours else DESCENTE if allume else ARRET
	tours = lerpf(tours, voulus, 1.0 - exp(-rapidite * dt))
	tours_changes.emit(tours)

	if allume:
		essence -= lerpf(LITRES_HEURE_RALENTI, LITRES_HEURE_PLEIN_GAZ, gaz_utile()) * _moto.reglages.consommation * dt / 3600.0
	if essence <= 0.0:                   # pas encore de station-service : le plein se fait tout seul
		essence = _moto.reglages.reservoir
	essence_changee.emit(essence)


## Le pilote serre le frein et appuie sur le démarreur.
func demarrer() -> void:
	if not allume:
		allume = true
		_depuis = 0.0
		demarre.emit()


func couper() -> void:
	if absf(_moto.vitesse) < VITESSE_POUR_COUPER:
		allume = false


## Le gaz que le moteur reçoit vraiment, de 0 à 1.
func gaz_utile() -> float:
	return _moto.gaz if allume and not _moto.recul else 0.0


func _tours_voulus() -> float:
	var r := _moto.reglages
	var kmh := maxf(_moto.vitesse, 0.0) * 3.6            # en marche arrière, le pilote pousse avec les pieds
	var roule := TOURS_A_L_ARRET_GAZ + kmh * TOURS_PAR_KMH
	var gaz := gaz_utile()
	if gaz <= 0.0:                                       # sous 12 km/h l'embrayage lâche : ralenti
		return lerpf(r.tours_ralenti, roule * 0.85, smoothstep(8.0, 16.0, kmh))
	if _moto.frein:                                      # les tours montent, mais la moto reste retenue
		return lerpf(r.tours_ralenti, TOURS_FREIN, gaz)
	var effort := clampf(1.0 - _moto.vitesse / _moto.plafond(), 0.0, 1.0)
	return minf(roule + TOURS_EFFORT * gaz * effort, r.tours_max)
