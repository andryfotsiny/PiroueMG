class_name MotoPhysique
extends Node3D
## Le mouvement de la moto. Ne connaît ni les boutons ni le dessin de la moto :
## on lui donne des commandes, elle annonce sa vitesse et son inclinaison par signaux.

signal vitesse_changee(metres_par_seconde: float)
signal inclinaison_changee(radians: float)

const G := 9.81

@export var reglages: ReglagesMoto

# Commandes, écrites de l'extérieur
var gaz := false
var frein := false
var direction := 0.0       # -1 (droite) .. +1 (gauche)

# État
var vitesse := 0.0         # m/s
var cap := 0.0             # radians (0 = vers -Z ; positif = vers la gauche)
var braquage := 0.0        # direction lissée
var inclinaison := 0.0     # radians


func _physics_process(dt: float) -> void:
	braquage = move_toward(braquage, direction, 4.0 * dt)

	if gaz:
		vitesse += reglages.acceleration * dt
	if frein:
		vitesse -= reglages.freinage * dt
	if not gaz and not frein:
		vitesse -= vitesse * reglages.frottement * dt
	vitesse = clampf(vitesse, 0.0, reglages.vitesse_max)

	# Plus on va vite, moins le guidon tourne.
	var angle_guidon := braquage * lerpf(reglages.guidon_lent, reglages.guidon_rapide,
			vitesse / reglages.vitesse_max)
	var vitesse_lacet := vitesse * tan(angle_guidon) / reglages.empattement   # rad/s
	cap += vitesse_lacet * dt

	position += Vector3(-sin(cap), 0.0, -cos(cap)) * vitesse * dt
	rotation.y = cap

	# Inclinaison réelle d'une moto : tan(angle) = vitesse × vitesse_lacet / g
	var limite := deg_to_rad(reglages.inclinaison_max_deg)
	var cible := clampf(atan(vitesse_lacet * vitesse / G) * 0.8, -limite, limite)
	inclinaison = lerpf(inclinaison, cible, 1.0 - exp(-8.0 * dt))

	vitesse_changee.emit(vitesse)
	inclinaison_changee.emit(inclinaison)
