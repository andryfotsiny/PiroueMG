class_name PiloteAuto
extends RefCounted
## Conduit la moto toute seule le long de la route. Sert aux essais (option --demo).

const TEMPS_DEVANT := 0.9    # s : sur la route la moto met du temps à se pencher, il faut regarder plus loin
const PART_VITESSE := 0.64   # part de la vitesse où le guidon ne tourne presque plus


func conduire(moto: MotoPhysique, route: DonneesRoute) -> void:
	# Vise un point un peu plus loin sur la route (méthode « pure pursuit »).
	var devant := clampf(moto.vitesse * moto.vitesse * 0.047, 1.1, 12.0)      # mètres
	if not moto.reglages.vitesse_bridee:
		devant = maxf(devant, moto.vitesse * TEMPS_DEVANT)
	var i := route.plus_proche(moto.position)
	var dernier := route.points.size() - 1
	while i < dernier and route.points[i].distance_to(moto.position) < devant:
		i += 1
	var v := route.points[i] - moto.position
	var cap_voulu := atan2(-v.x, -v.z)
	var virage := 2.0 * sin(wrapf(cap_voulu - moto.cap, -PI, PI)) * moto.vitesse / maxf(v.length(), 0.5)      # rad/s
	moto.direction = clampf(virage / maxf(absf(moto.lacet_a_fond()), 0.05), -1.0, 1.0)
	var arrivee := route.points[dernier].distance_to(moto.position) < 1.5
	moto.gaz = float(not arrivee and moto.vitesse < moto.reglages.vitesse_guidon * PART_VITESSE)
	moto.frein = arrivee
