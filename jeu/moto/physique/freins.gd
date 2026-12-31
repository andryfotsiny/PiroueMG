class_name Freins
extends RefCounted
## Deux freins, deux roues. Freiner envoie le poids sur l'avant : la roue avant tient plus, l'arrière moins.
## Une roue qui reçoit plus de frein que ce que son pneu tient se bloque. Toutes les valeurs sont estimées.

const G := 9.81
const FORCE := Vector2(7.5, 3.75)        # m/s², avant et arrière, levier à fond ; multiplié par reglages.serrage
const PREMIER_APPUI := 0.7               # part du levier serrée tout de suite ...
const DUREE_PREMIER := 0.25              # s
const DUREE_FIN := 1.0                   # s : ... puis on serre de plus en plus fort si on garde l'appui
const DUREE_BLOCAGE := 0.12              # s
const GLISSANT := 0.8                    # une roue bloquée freine moins
const VITESSE_MIN := 2.0                 # m/s : plus lentement, un blocage ne compte plus
const PART_ABS := 0.95                   # l'ABS relâche juste avant le blocage
const COUPLE := 0.5                      # niveau Débutant : un levier serre aussi l'autre frein, à moitié
const TRAVERS_MINI := 0.25               # part gardée pour freiner, même très penché

var bloque := Vector2.ZERO               # avant et arrière, 0 = elle roule, 1 = bloquée
var _transfert := 0.0                    # m/s² qui poussent le poids vers l'avant, avec le retard de la fourche


## Les leviers, de 0 à 1.
static func serrer(leviers: Vector2, voulu: Vector2, dt: float) -> Vector2:
	for i in 2:
		var duree := DUREE_PREMIER / PREMIER_APPUI if voulu[i] == 0.0 or leviers[i] < PREMIER_APPUI else DUREE_FIN / (1.0 - PREMIER_APPUI)
		leviers[i] = move_toward(leviers[i], voulu[i], dt / duree)
	return leviers


## Rend le freinage en m/s². « en_travers » : ce que le virage prend déjà aux pneus.
func avancer(leviers: Vector2, r: ReglagesMoto, adherence: float, en_travers: float, vitesse: float, avec_abs: bool, couples: bool, dt: float) -> float:
	if couples:
		leviers = Vector2(maxf(leviers.x, leviers.y * COUPLE), maxf(leviers.y, leviers.x * COUPLE))
	var avant := clampf(MotoPhysique.PART_AVANT + _transfert * MotoPhysique.HAUTEUR_POIDS / (r.empattement * G), 0.0, 1.0)
	var poids := Vector2(avant, 1.0 - avant)
	var tout := adherence * G
	var en_long := sqrt(maxf(tout * tout - en_travers * en_travers, pow(TRAVERS_MINI * tout, 2.0)))
	var total := 0.0
	for i in 2:
		var force := leviers[i] * FORCE[i] * r.serrage
		var tient := en_long * poids[i]
		if avec_abs:
			force = minf(force, tient * PART_ABS)
		var trop := force > tient and vitesse > VITESSE_MIN
		bloque[i] = move_toward(bloque[i], float(trop), dt / DUREE_BLOCAGE)
		total += lerpf(minf(force, tient), minf(force, tout * poids[i] * GLISSANT), bloque[i])
	_transfert = lerpf(_transfert, total, 1.0 - exp(-10.0 * dt))
	return total


func relacher() -> void:
	bloque = Vector2.ZERO
	_transfert = 0.0
