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
const PART_VITESSE_PETIT_GAZ := 0.2      # part de la vitesse maximale avec un tout petit gaz

@export var reglages: ReglagesMoto

# Commandes, écrites de l'extérieur
var gaz := 0.0             # 0 .. 1 : plus on tire, plus elle accélère et plus elle va vite
var frein := false
var moteur_tourne := false # sans moteur, le gaz ne fait rien
var recul := false
var boule := false         # le joueur veut se baisser
var direction := 0.0       # -1 (droite) .. +1 (gauche)

# État
var vitesse := 0.0         # m/s, négative en marche arrière
var cap := 0.0             # radians (0 = vers -Z ; positif = vers la gauche)
var braquage := 0.0        # direction lissée
var inclinaison := 0.0     # radians
var part_boule := 0.0      # 0 .. 1
var distance := 0.0        # mètres parcourus, marche arrière comprise


func _physics_process(dt: float) -> void:
	braquage = move_toward(braquage, direction, 4.0 * dt)

	part_boule = move_toward(part_boule, 1.0 if boule and boule_possible() else 0.0, dt / DUREE_BOULE)
	_changer_vitesse(dt)

	# Plus on va vite, moins le guidon tourne.
	var angle_guidon := braquage * lerpf(reglages.guidon_lent, reglages.guidon_rapide,
			absf(vitesse) / reglages.vitesse_max)
	var vitesse_lacet := vitesse * tan(angle_guidon) / reglages.empattement   # rad/s
	cap += vitesse_lacet * dt

	rotation.y = cap
	var avant := position
	_avancer(Vector3(-sin(cap), 0.0, -cos(cap)) * vitesse * dt)
	distance += avant.distance_to(position)

	# Inclinaison réelle d'une moto : tan(angle) = vitesse × vitesse_lacet / g
	var limite := deg_to_rad(reglages.inclinaison_max_deg)
	var cible := clampf(atan(vitesse_lacet * vitesse / G) * 0.8, -limite, limite)
	inclinaison = lerpf(inclinaison, cible, 1.0 - exp(-8.0 * dt))

	vitesse_changee.emit(vitesse)
	guidon_tourne.emit(angle_guidon)
	distance_changee.emit(distance)
	inclinaison_changee.emit(inclinaison)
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
	distance = 0.0


## Se baisser ne sert qu'en roulant : pas à l'arrêt, ni en reculant, ni en freinant.
func boule_possible() -> bool:
	return vitesse > VITESSE_BOULE and not frein and not recul


## Vitesse la plus haute avec le gaz tiré comme maintenant. Baissé, l'air freine moins.
func plafond() -> float:
	return reglages.vitesse_max * lerpf(PART_VITESSE_PETIT_GAZ, 1.0, gaz) * (1.0 + reglages.gain_boule * part_boule)


## « recul » freine d'abord si la moto avance, puis le pilote recule lentement avec les pieds.
func _changer_vitesse(dt: float) -> void:
	var limite := plafond()
	if moteur_tourne and gaz > 0.0 and not frein and not recul and vitesse <= limite:
		vitesse = minf(vitesse + reglages.acceleration * gaz * dt, limite)
	elif (frein or recul) and vitesse > 0.0:
		vitesse = maxf(vitesse - reglages.freinage * dt, 0.0)
	elif recul and not frein:
		vitesse = maxf(vitesse - reglages.acceleration * dt, -reglages.vitesse_recul)
	elif vitesse < 0.0:
		vitesse = minf(vitesse + reglages.freinage * dt, 0.0)
	else:
		vitesse -= vitesse * reglages.frottement * dt


## Avance, et glisse le long des murs. Un choc de face arrête la moto, un frôlement la ralentit peu.
func _avancer(deplacement: Vector3) -> void:
	var choc := move_and_collide(deplacement)
	if choc == null:
		return
	var normale := choc.get_normal()
	normale.y = 0.0
	normale = normale.normalized()
	var de_face := absf(deplacement.normalized().dot(normale))
	vitesse *= 1.0 - de_face
	move_and_collide(choc.get_remainder().slide(normale))
	position.y = 0.0
