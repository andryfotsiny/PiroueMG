class_name CourbeMoteur
## La force du moteur selon le régime. Chaque moto a sa courbe dans ses réglages (reglages_moto.gd).
##
## Couple maximal : 10,8 N·m à 6500 tours, lu sur un seul site. La forme de la courbe est celle d'un petit
## moteur 4 temps à 4 soupapes, qui tire encore à 9000 tours (9,7 kW au plus). Une pièce peut donner plus ou moins de force en bas (départ) et en haut (vitesse).

const FIN_BAS := 3500.0                  # en dessous : « en bas »
const MILIEU := 5200.0                   # ici, une pièce ne change rien
const DEBUT_HAUT := 7000.0               # au-dessus : « en haut »


static func tours_en_roulant(r: ReglagesMoto, vitesse: float, gaz: float, plafond: float) -> float:
	var effort := clampf(1.0 - vitesse / plafond, 0.0, 1.0)
	return r.tours_depart + maxf(vitesse, 0.0) * 3.6 * r.tours_par_kmh + r.tours_effort * gaz * effort


## Ce que les pièces changent à ce régime : 1 = comme le moteur d'origine. La conduite s'en sert.
static func facteur(r: ReglagesMoto, tours: float) -> float:
	if tours < MILIEU:
		return lerpf(r.force_en_bas, 1.0, smoothstep(FIN_BAS, MILIEU, tours))
	return lerpf(1.0, r.force_en_haut, smoothstep(MILIEU, DEBUT_HAUT, tours))


## N·m à plein gaz.
static func couple(r: ReglagesMoto, tours: float) -> float:
	var i := 0
	while i < r.courbe_tours.size() - 2 and tours > r.courbe_tours[i + 1]:
		i += 1
	var place := clampf((tours - r.courbe_tours[i]) / (r.courbe_tours[i + 1] - r.courbe_tours[i]), 0.0, 1.0)
	return r.couple_max * lerpf(r.courbe_parts[i], r.courbe_parts[i + 1], place) * facteur(r, tours)


## Chevaux au moteur (pas à la roue).
static func chevaux(newtons_metres: float, tours: float) -> float:
	return newtons_metres * tours * TAU / 60.0 / 735.5
