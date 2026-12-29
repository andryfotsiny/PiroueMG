class_name PiloteAuto
extends RefCounted
## Conduit la moto toute seule le long de la route. Sert aux essais (option --demo).

const POINTS_DEVANT := 12
const VITESSE := 16.0      # m/s


func conduire(moto: MotoPhysique, route: DonneesRoute) -> void:
	# Vise un point un peu plus loin sur la route (méthode « pure pursuit »).
	var i := route.plus_proche(moto.position)
	var v := route.points[mini(i + POINTS_DEVANT, route.points.size() - 1)] - moto.position
	var cap_voulu := atan2(-v.x, -v.z)
	moto.direction = clampf(wrapf(cap_voulu - moto.cap, -PI, PI) * 2.5, -1.0, 1.0)
	moto.gaz = moto.vitesse < VITESSE
	moto.frein = false
