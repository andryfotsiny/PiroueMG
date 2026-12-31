class_name MotoPhysique
extends CharacterBody3D
## Le mouvement de la moto. Ne connaît ni les boutons ni le dessin de la moto :
## on lui donne des commandes, elle annonce sa vitesse et son inclinaison par signaux.

signal vitesse_changee(metres_par_seconde: float)
signal inclinaison_changee(radians: float)
signal guidon_tourne(radians: float)
signal distance_changee(metres: float)
signal boule_changee(part: float)        # 0 = le pilote est assis, 1 = il est baissé

const G := 9.81
const VITESSE_BOULE := 1.5               # m/s : en dessous, le pilote reste assis
const DUREE_BOULE := 0.6                 # s pour se baisser ou se relever

# Moteur et variateur
const LACHE_EMBRAYAGE := 3.3             # m/s : en dessous, sans gaz, le moteur ne retient plus (12 km/h)
const FREIN_MOTEUR := 0.7                # m/s² gaz coupé
const ROULEMENT := 0.018                 # frottement des pneus et des roulements, part du poids (estimé)
const AIR := 0.28                        # newtons par (m/s)² : pilote assis (estimé)
const AIR_BOULE := 0.24                  # pilote baissé
# Freins : la limite est l'adhérence, et le poids passe sur l'avant quand on freine
const PART_AVANT := 0.42                 # part du poids sur la roue avant à l'arrêt (estimé)
const HAUTEUR_POIDS := 0.60              # m, centre de gravité avec le pilote (estimé)
const DUREE_SERRAGE := 0.25              # s : on serre doucement, puis fort (manuel, page 5-4)
const POUSSEE_PIEDS := 1.5               # m/s² en marche arrière
# Virages
const PART_PENCHE := 0.9                 # le corps du pilote fait le reste
const VITESSE_PENCHER := 1.6             # rad/s au plus
const PART_VITESSE_PETIT_GAZ := 0.2      # cour : part de la limite avec un tout petit gaz

@export var reglages: ReglagesMoto

# Commandes, écrites de l'extérieur
var gaz := 0.0             # 0 .. 1 : plus on tire, plus la roue pousse fort
var frein_avant := false
var frein_arriere := false
var frein: bool:           # les deux ensemble, comme le demande le manuel
	get: return frein_avant or frein_arriere
	set(v):
		frein_avant = v
		frein_arriere = v
var moteur_tourne := false # sans moteur, le gaz ne fait rien
var recul := false
var sur_banc := false      # au garage : les roues tournent, la moto reste sur place
var boule := false         # le joueur veut se baisser
var direction := 0.0       # -1 (droite) .. +1 (gauche)

# État
var vitesse := 0.0         # m/s, négative en marche arrière
var cap := 0.0             # radians (0 = vers -Z ; positif = vers la gauche)
var braquage := 0.0        # direction lissée
var inclinaison := 0.0     # radians
var embrayage := 0.0       # 0 lâché .. 1 collé
var serrage := Vector2.ZERO  # leviers avant et arrière, 0 .. 1
var _temps := 0.0
var part_boule := 0.0      # 0 .. 1
var distance := 0.0        # mètres parcourus, marche arrière comprise
var hauteur_du_sol := Callable()     # (lieu) -> m. Vide = tout est plat, comme la cour et la piste
var pente := 0.0           # sinus de l'angle, positif quand ça monte


func _physics_process(dt: float) -> void:
	braquage = move_toward(braquage, direction, 4.0 * dt)

	part_boule = move_toward(part_boule, 1.0 if boule and boule_possible() else 0.0, dt / DUREE_BOULE)
	_lire_pente()
	avancer_vitesse(dt)

	# Plus on va vite, moins le guidon tourne.
	var angle_guidon := braquage * lerpf(reglages.guidon_lent, reglages.guidon_rapide,
			minf(absf(vitesse) / reglages.vitesse_guidon, 1.0))
	var vitesse_lacet := _tourner(vitesse * tan(angle_guidon) / reglages.empattement, dt)   # rad/s
	if absf(vitesse) > 1.0:
		angle_guidon = atan(vitesse_lacet * reglages.empattement / vitesse)
	cap += vitesse_lacet * dt

	rotation.y = cap
	rotation.x = asin(pente)
	if not sur_banc:
		var avant := position
		_avancer(Vector3(-sin(cap), 0.0, -cos(cap)) * vitesse * dt)
		distance += avant.distance_to(position)

	vitesse_changee.emit(vitesse)
	var equilibre := 0.0 if sur_banc else _equilibre(dt)
	guidon_tourne.emit(angle_guidon + equilibre * 1.6)
	distance_changee.emit(distance)
	inclinaison_changee.emit(inclinaison + equilibre)
	boule_changee.emit(part_boule)


## Pose la moto à l'arrêt, compteur de distance à zéro.
func placer(endroit: Vector3, nouveau_cap: float) -> void:
	position = endroit
	cap = nouveau_cap
	rotation.y = cap
	vitesse = 0.0
	braquage = 0.0
	inclinaison = 0.0
	part_boule = 0.0
	_lire_pente()
	rotation.x = asin(pente)
	embrayage = 0.0
	serrage = Vector2.ZERO
	distance = 0.0
	reset_physics_interpolation()            # à 120 calculs : pas de glissade depuis l'ancienne place


## Se baisser ne sert qu'en roulant : pas à l'arrêt, ni en reculant, ni en freinant.
func boule_possible() -> bool:
	return vitesse > VITESSE_BOULE and not frein and not recul


## Vitesse où le moteur ne pousse plus. Sur la route c'est sa coupure, et le gaz n'y change rien : la vitesse vient
## de la force, de l'air et de la pente. Dans la cour c'est la petite limite du lieu, que le gaz règle.
func plafond() -> float:
	if not reglages.vitesse_bridee:
		return reglages.vitesse_max
	return reglages.vitesse_max * lerpf(PART_VITESSE_PETIT_GAZ, 1.0, gaz) * (1.0 + reglages.gain_boule * part_boule)


## Toutes les forces, divisées par le poids total. « recul » freine d'abord, puis le pilote pousse avec les pieds.
func avancer_vitesse(dt: float) -> void:
	var poids := reglages.poids + reglages.poids_pilote
	serrage.x = move_toward(serrage.x, 1.0 if frein_avant or (recul and vitesse > 0.0) else 0.0, dt / DUREE_SERRAGE)
	serrage.y = move_toward(serrage.y, 1.0 if frein_arriere or (recul and vitesse > 0.0) else 0.0, dt / DUREE_SERRAGE)
	var retient := freinage()
	var pousse := _force_moteur(dt) / poids
	if vitesse == 0.0 and frein_arriere:         # ce frein bloque la roue du moteur : l'embrayage patine, rien n'avance
		pousse = 0.0
	if vitesse <= 0.0 and recul and not frein:
		vitesse = maxf(vitesse - POUSSEE_PIEDS * dt, -reglages.vitesse_recul)
		return
	if vitesse >= 0.0:
		var air := lerpf(AIR, AIR_BOULE, part_boule) * vitesse * vitesse / poids
		retient += ROULEMENT * G + air
		if gaz <= 0.0:
			retient += FREIN_MOTEUR * smoothstep(LACHE_EMBRAYAGE - 0.6, LACHE_EMBRAYAGE + 0.6, vitesse)
		retient += G * pente                     # le poids retient en montée et pousse en descente
		vitesse = maxf(vitesse + (pousse - retient) * dt, 0.0)      # à l'arrêt, les freins retiennent le moteur
	else:
		vitesse = minf(vitesse + (POUSSEE_PIEDS + retient) * dt, 0.0)


## Newtons à la roue. Au départ l'embrayage colle peu à peu, puis la courroie pousse fort ;
## plus vite, c'est la puissance du moteur qui limite.
func _force_moteur(dt: float) -> float:
	var tire := moteur_tourne and gaz > 0.0 and not recul
	embrayage = move_toward(embrayage, 1.0 if tire or vitesse > LACHE_EMBRAYAGE else 0.0, dt / reglages.prise_embrayage)
	if not tire:
		return 0.0
	var limite := plafond()
	var reste := clampf((limite - vitesse) / (0.06 * limite), 0.0, 1.0)
	var force := minf(reglages.poussee_max, reglages.puissance / maxf(vitesse, 0.1))
	force *= CourbeMoteur.facteur(reglages, CourbeMoteur.tours_en_roulant(vitesse, gaz, limite))
	return force * gaz * reglages.part_moteur * reste * embrayage * embrayage


## m/s² donnés par les freins. L'avant freine le plus, car le poids passe dessus ; l'arrière seul est faible.
func freinage() -> float:
	var mu := reglages.adherence
	var bascule := mu * HAUTEUR_POIDS / reglages.empattement
	var avant_seul := mu * G * PART_AVANT / (1.0 - bascule)
	var arriere_seul := mu * G * (1.0 - PART_AVANT) / (1.0 + bascule)
	var ensemble := mu * G
	var x := serrage.x
	var y := serrage.y
	return reglages.serrage * (avant_seul * x * (1.0 - y) + arriere_seul * y * (1.0 - x) + ensemble * x * y)


## Lentement, le guidon fait tourner. Vite, c'est l'inclinaison : la moto se couche, puis elle tourne.
func _tourner(voulu: float, dt: float) -> float:
	var allure := absf(vitesse)
	var limite := deg_to_rad(reglages.inclinaison_max_deg)
	var lacet_max := G * tan(limite / PART_PENCHE) / maxf(allure, 0.5)
	voulu = clampf(voulu, -lacet_max, lacet_max)
	var cible := atan(voulu * vitesse / G) * PART_PENCHE
	var pas := clampf((cible - inclinaison) * 8.0, -VITESSE_PENCHER, VITESSE_PENCHER) * dt
	inclinaison += pas
	var par_inclinaison := G * tan(inclinaison / PART_PENCHE) / maxf(allure, 1.0)
	return lerpf(voulu, par_inclinaison, smoothstep(4.0, 9.0, vitesse))


## Très lentement, une moto se balance un peu et le guidon corrige. Ne change pas le chemin. Radians.
func _equilibre(dt: float) -> float:
	_temps += dt
	var part := smoothstep(0.4, 1.2, vitesse) * (1.0 - smoothstep(2.0, 4.0, vitesse))
	return deg_to_rad(0.9) * part * (sin(_temps * 3.1) + 0.5 * sin(_temps * 5.3 + 1.0)) / 1.5


## Avance, et glisse le long des murs. Un choc de face arrête la moto, un frôlement la ralentit peu.
func _avancer(deplacement: Vector3) -> void:
	var choc := move_and_collide(deplacement)
	if choc == null:
		_poser_au_sol()
		return
	var normale := choc.get_normal()
	normale.y = 0.0
	if normale.length() < 0.01:           # touché par-dessus ou par-dessous : pas de mur à longer
		_poser_au_sol()
		return
	normale = normale.normalized()
	var de_face := absf(deplacement.normalized().dot(normale))
	vitesse *= 1.0 - de_face
	move_and_collide(choc.get_remainder().slide(normale))
	_poser_au_sol()


func _poser_au_sol() -> void:
	position.y = hauteur_du_sol.call(position) if hauteur_du_sol.is_valid() else 0.0


## La pente entre les deux roues.
func _lire_pente() -> void:
	if not hauteur_du_sol.is_valid() or sur_banc:
		pente = 0.0
		return
	var roue := Vector3(-sin(cap), 0.0, -cos(cap)) * reglages.empattement / 2.0
	pente = clampf((hauteur_du_sol.call(position + roue) - hauteur_du_sol.call(position - roue)) / reglages.empattement, -0.6, 0.6)
