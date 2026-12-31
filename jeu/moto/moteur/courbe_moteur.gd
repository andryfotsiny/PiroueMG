class_name CourbeMoteur
## La courbe de couple du moteur : sa force selon le régime. Valeurs estimées, jamais mesurées sur le vrai G6.
##
## Couple maximal : 10,8 N·m à 6500 tours, lu sur un seul site. La forme de la courbe est celle d'un petit
## moteur 4 temps à 4 soupapes, qui tire encore à 9000 tours (9,7 kW au plus). Une pièce peut donner plus ou moins de force en bas (départ) et en haut (vitesse).

# Moteur et courroie : tours par minute en roulant
const TOURS_A_L_ARRET_GAZ := 2400.0      # la courroie commence à tirer
const TOURS_PAR_KMH := 55.0              # tours ajoutés par km/h : 3500 à 20 km/h, 7300 à 90 km/h
const TOURS_EFFORT := 1300.0             # en plus, à plein gaz, tant que la vitesse monte

const TOURS: Array[float] = [1500.0, 2500.0, 3500.0, 4500.0, 5500.0, 6500.0, 7500.0, 8500.0, 9500.0]
const PARTS: Array[float] = [0.55, 0.72, 0.84, 0.92, 0.98, 1.0, 1.0, 0.98, 0.92]     # part du couple maximal
const FIN_BAS := 3500.0                  # en dessous : « en bas »
const MILIEU := 5200.0                   # ici, une pièce ne change rien
const DEBUT_HAUT := 7000.0               # au-dessus : « en haut »


static func tours_en_roulant(vitesse: float, gaz: float, plafond: float) -> float:
	var effort := clampf(1.0 - vitesse / plafond, 0.0, 1.0)
	return TOURS_A_L_ARRET_GAZ + maxf(vitesse, 0.0) * 3.6 * TOURS_PAR_KMH + TOURS_EFFORT * gaz * effort


## Ce que les pièces changent à ce régime : 1 = comme le moteur d'origine. La conduite s'en sert.
static func facteur(r: ReglagesMoto, tours: float) -> float:
	if tours < MILIEU:
		return lerpf(r.force_en_bas, 1.0, smoothstep(FIN_BAS, MILIEU, tours))
	return lerpf(1.0, r.force_en_haut, smoothstep(MILIEU, DEBUT_HAUT, tours))


## N·m à plein gaz.
static func couple(r: ReglagesMoto, tours: float) -> float:
	var i := 0
	while i < TOURS.size() - 2 and tours > TOURS[i + 1]:
		i += 1
	var place := clampf((tours - TOURS[i]) / (TOURS[i + 1] - TOURS[i]), 0.0, 1.0)
	return r.couple_max * lerpf(PARTS[i], PARTS[i + 1], place) * facteur(r, tours)


## Chevaux au moteur (pas à la roue).
static func chevaux(newtons_metres: float, tours: float) -> float:
	return newtons_metres * tours * TAU / 60.0 / 735.5
