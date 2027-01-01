class_name MoteurScooter
extends Node
## Le moteur du G6 : tours par minute, essence, couple et température. Moteur éteint, la moto n'accélère pas.
## Le compteur affiche ces valeurs, et son_moteur.gd en fait le bruit.
##
## Le G6 n'a pas de vitesses à passer : une courroie (CVT) garde le moteur dans les tours utiles
## pendant l'accélération, puis les tours suivent la vitesse.

signal tours_changes(tours_par_minute: float)
signal essence_changee(litres: float)
signal demarre                           # le démarreur commence à tourner

const LITRES_RESERVE := 1.5              # manuel : il reste une barre
const MONTEE := 6.0                      # vitesse de montée des tours ...
const DESCENTE := 2.5                    # ... et de descente, plus lente (mesurée sur le vrai)
const DUREE_DEMARREUR := 0.5             # secondes avant que le moteur prenne
const TOURS_DEMARREUR := 300.0
const TOURS_FREIN := 5500.0              # plein gaz, frein serré : l'embrayage patine
const ARRET := 5.0                       # vitesse de descente des tours quand on coupe
const VITESSE_POUR_COUPER := 0.5         # m/s : on ne coupe pas le moteur en roulant
const LITRES_HEURE_RALENTI := 0.35
const LITRES_HEURE_PLEIN_GAZ := 2.8
# Température du cylindre, refroidi par air : tout est estimé
const AIR_AMBIANT := 25.0                # °C
const CHAUFFE_RALENTI := 60.0            # °C de plus que l'air, au ralenti
const CHAUFFE_PLEIN_GAZ := 50.0          # °C encore en plus, à plein gaz et 7000 tours
const DUREE_CHAUFFE := 50.0              # s
const DUREE_REFROIDIT := 150.0           # s, moteur éteint
const FROID := 60.0                      # °C : en dessous, le moteur est encore froid
const CHAUD := 138.0                     # °C : au-dessus, il chauffe trop

var tours := 0.0
var allume := false
var _depuis := 0.0                       # secondes depuis le coup de démarreur
var essence := 6.0                       # litres
var temperature := AIR_AMBIANT           # °C (estimé)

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

	essence -= litres_par_heure() * dt / 3600.0
	_chauffer(dt)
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


## Une chute l'arrête, à toute vitesse.
func caler() -> void:
	allume = false


## Le gaz que le moteur reçoit vraiment, de 0 à 1.
func gaz_utile() -> float:
	return _moto.gaz if allume and not _moto.recul else 0.0


## N·m donnés en ce moment (estimé).
func couple() -> float:
	return CourbeMoteur.couple(_moto.reglages, tours) * gaz_utile() if _moto.moteur_tourne else 0.0


func litres_par_heure() -> float:
	return lerpf(LITRES_HEURE_RALENTI, LITRES_HEURE_PLEIN_GAZ, gaz_utile()) * _moto.reglages.consommation if allume else 0.0


func etat() -> String:
	if not _moto.moteur_tourne:
		return "Éteint"
	return "Froid" if temperature < FROID else "Trop chaud" if temperature > CHAUD else "Normal"


## Plus le moteur donne de force, plus il chauffe. Un gros piston chauffe donc un peu plus.
func _chauffer(dt: float) -> void:
	var voulue := AIR_AMBIANT
	if _moto.moteur_tourne:
		voulue += CHAUFFE_RALENTI + CHAUFFE_PLEIN_GAZ * couple() / 10.8 * tours / 7000.0
	temperature = lerpf(temperature, voulue, 1.0 - exp(-dt / (DUREE_CHAUFFE if allume else DUREE_REFROIDIT)))


func _tours_voulus() -> float:
	var r := _moto.reglages
	var kmh := maxf(_moto.vitesse, 0.0) * 3.6            # en marche arrière, le pilote pousse avec les pieds
	var gaz := gaz_utile()
	if gaz <= 0.0:                                       # sous 12 km/h l'embrayage lâche : ralenti
		var roule := CourbeMoteur.tours_en_roulant(_moto.reglages, _moto.vitesse, 0.0, _moto.plafond())
		return lerpf(r.tours_ralenti, roule * 0.85, smoothstep(8.0, 16.0, kmh))
	if _moto.frein:                                      # les tours montent, mais la moto reste retenue
		return lerpf(r.tours_ralenti, TOURS_FREIN, gaz)
	return minf(CourbeMoteur.tours_en_roulant(_moto.reglages, _moto.vitesse, gaz, _moto.plafond()), r.tours_max)
