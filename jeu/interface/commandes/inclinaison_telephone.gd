class_name InclinaisonTelephone
## Conduire en penchant le téléphone comme un volant (option « Gyroscope »).
## On lit la direction du bas donnée par les capteurs : contrairement au gyroscope seul, elle ne dérive pas.

const REPOS_DEG := 1.5                   # petit jeu quand le téléphone est droit


## -1 (droite) .. +1 (gauche). angle_max_deg : inclinaison qui donne le guidon à fond.
static func direction(angle_max_deg: float) -> float:
	var bas := Input.get_gravity()
	if bas.is_zero_approx():             # téléphone sans ce capteur
		bas = Input.get_accelerometer()
	if bas.is_zero_approx():             # PC : aucun capteur
		return 0.0
	var angle := rad_to_deg(asin(clampf(bas.x / bas.length(), -1.0, 1.0)))     # + = côté droit plus bas
	var utile := maxf(absf(angle) - REPOS_DEG, 0.0) / (angle_max_deg - REPOS_DEG)
	return -signf(angle) * minf(utile, 1.0)
