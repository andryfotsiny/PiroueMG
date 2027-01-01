class_name MotoPhysique
extends CharacterBody3D
## Le mouvement de la moto. Ne connaît ni les boutons ni le dessin de la moto :
## on lui donne des commandes, elle annonce sa vitesse et son inclinaison par signaux.

signal vitesse_changee(metres_par_seconde: float)
signal inclinaison_changee(radians: float)
signal guidon_tourne(radians: float)
signal distance_changee(metres: float)
signal boule_changee(part: float)        # 0 = le pilote est assis, 1 = il est baissé
signal tombee
signal choc(vers_obstacle: float, ejecte: bool)      # m/s perpendiculaires à l'obstacle, au premier contact
signal relevee
signal cogne(force: float)               # le scooter tape quelque chose : m/s perdus
signal touche(lieu: Vector3, normale: Vector3, force: float)      # par terre, le même coup et où
signal retro_casse(cote: int, elan: Vector3, force: float)        # 0 = gauche, 1 = droite
signal couchee(pose: Transform3D)        # par terre : où dessiner le scooter

const G := 9.81
const VITESSE_BOULE := 1.5               # m/s : en dessous, le pilote reste assis
const DUREE_BOULE := 0.6                 # s pour se baisser ou se relever

# Moteur et variateur
const LACHE_EMBRAYAGE := 3.3             # m/s : en dessous, sans gaz, le moteur ne retient plus (12 km/h)
const FREIN_MOTEUR := 0.7                # m/s² gaz coupé
# Freins : la limite est l'adhérence, et le poids passe sur l'avant quand on freine
const DUREE_SERRAGE := 0.25              # s : on serre doucement, puis fort (manuel, page 5-4)
const POUSSEE_PIEDS := 1.5               # m/s² en marche arrière
# Virages
const PART_PENCHE := 0.9                 # le corps du pilote fait le reste
const VITESSE_PENCHER := 1.6             # rad/s au plus, dans la cour
# Sur la route, la moto a du poids : plus elle va vite, plus elle est lente à coucher et à relever (estimé)
const VIVACITE := Vector2(10.0, 4.5)     # 1/s, à VITE_DE.x et à VITE_DE.y ; 90 % du chemin en 4 / vivacité secondes
const VITE_DE := Vector2(8.0, 29.0)      # m/s
const VIVACITE_AIDE := 1.35              # niveau Débutant : plus vif
const CONTRE_MAX := 10.0                 # m/s²
const FLOTTEMENT := 0.16                 # rad/s : sur un sol mou, la roue avant cherche son chemin
const PART_PATINE := 0.95                # part de l'adhérence, au plus, pour pousser
const PERTE_BLOQUEE := Vector2(0.6, 0.25)     # part du virage perdue quand la roue avant ou arrière est bloquée
const BEQUILLE_AVANT := 2.0              # degrés : elle commence à frotter juste avant reglages.inclinaison_max_deg
const TROP_DEMANDE := 1.25               # sans aide, le pilote peut demander plus que les pneus, et tomber (estimé)
const TROP_DEMANDE_AIDE := 1.12          # avec l'aide, juste un peu de glisse
# Chocs. Ce qui compte est la vitesse vers l'obstacle, pas la vitesse. Valeurs estimées
const ANGLE_LONGE := PI / 4.0            # touché de plus biais que ça, elle longe le mur ; sinon elle s'arrête
const REDRESSE := 4.0                    # rad/s : le mur la remet droite
const FROTTE_MUR := 4.0                  # m/s²
const PERTE_CHOC := 0.4                  # part de la vitesse vers le mur, perdue en le touchant
const REBOND := 0.15                     # part de la vitesse vers le mur, rendue en arrière
const DUREE_CONTACT := 0.2               # s : plus longtemps sans toucher, c'est un nouveau choc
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
var _penche_vite := 0.0    # rad/s
var _contre := 0.0         # rad/s : pour se coucher à gauche, la moto part d'abord un peu à droite
var embrayage := 0.0       # 0 lâché .. 1 collé
var serrage := Vector2.ZERO  # leviers avant et arrière, 0 .. 1
var _temps := 0.0
var part_boule := 0.0      # 0 .. 1
var distance := 0.0        # mètres parcourus, marche arrière comprise
var hauteur_du_sol := Callable()     # (lieu) -> m. Vide = tout est plat, comme la cour et la piste
var sol_du_lieu := Callable()        # (lieu) -> Sol. Vide = du goudron partout
var sol := Sol.de("goudron")
var pneus := Pneus.new()
var freins := Freins.new()
var suspension := Suspension.new()
var avec_abs := true       # une roue ne se bloque jamais
var aide := true           # niveau Débutant : elle glisse, mais ne tombe pas
var a_terre := false
var freine := 0.0          # m/s² donnés par les freins en ce moment
var accelere := 0.0        # m/s² gagnés en ce moment, 0 quand la vitesse est stable
var arretee := false       # par terre, et elle ne bouge plus
var dernier_choc := {}     # vers (m/s), angle (rad), lieu, normale, ejecte. Vide = tombée sans choc
var _depuis_contact := 1.0
var elan_chute := Vector3.ZERO   # m/s de la moto juste avant de tomber
var scooter_tombe: ScooterTombe  # le scooter par terre ; vide quand on roule
var retros: Array[bool] = [true, true]   # gauche, droite : encore là. Ils ne reviennent qu'à la balade suivante
var _couches := Vector2i.ZERO    # collisions de la moto, coupées pendant la chute
var _en_long := 0.0        # m/s² demandés aux pneus pour freiner ou pousser
var _en_travers := 0.0     # et pour tourner
var pente := 0.0           # sinus de l'angle, positif quand ça monte
var penche_dessinee := EntreDeux.new()   # « inclinaison » et « part_boule », lisses entre deux calculs : pour la caméra
var boule_dessinee := EntreDeux.new()
var _image_replacee := -1  # l'image où on l'a replacée


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON       # son dessin glisse entre deux calculs
	if reglages == null:
		reglages = MotoChoisie.fiche.route
	if has_node("Forme"):
		var forme := (get_node("Forme") as CollisionShape3D).shape as CapsuleShape3D
		forme.radius = MotoChoisie.fiche.forme.x
		forme.height = MotoChoisie.fiche.forme.y


func _physics_process(dt: float) -> void:
	_conduire(dt)
	penche_dessinee.but = inclinaison
	penche_dessinee.avancer()
	boule_dessinee.but = part_boule
	boule_dessinee.avancer()


func _conduire(dt: float) -> void:
	if a_terre:
		_suivre_la_chute()
		return
	braquage = move_toward(braquage, direction, 4.0 * dt)

	part_boule = move_toward(part_boule, 1.0 if boule and boule_possible() else 0.0, dt / DUREE_BOULE)
	_lire_pente()
	sol = sol_du_lieu.call(position) if sol_du_lieu.is_valid() else Sol.de("goudron")
	if not reglages.vitesse_bridee and not sur_banc:
		suspension.ecart = reglages.empattement
		suspension.avancer(distance, vitesse, sol, reglages.tenue, dt)
	avancer_vitesse(dt)

	# Plus on va vite, moins le guidon tourne.
	var angle_guidon := braquage * _guidon_a_fond()
	var vitesse_lacet := _tenir(_tourner(braquage * lacet_a_fond(), dt), dt)   # rad/s
	if a_terre:
		return
	vitesse_lacet += _contre + _flottement()
	if absf(vitesse) > 1.0:
		angle_guidon = atan(vitesse_lacet * reglages.empattement / vitesse)
	cap += vitesse_lacet * dt

	rotation.y = cap + pneus.derive
	rotation.x = asin(pente)
	if not sur_banc:
		var avant := position
		_avancer(_devant() * vitesse * dt, dt)
		distance += avant.distance_to(position)

	vitesse_changee.emit(vitesse)
	var equilibre := 0.0 if sur_banc else _equilibre(dt)
	guidon_tourne.emit(angle_guidon + equilibre * 1.6 - pneus.derive)      # le pilote contre-braque
	distance_changee.emit(distance)
	inclinaison_changee.emit(inclinaison + equilibre)
	boule_changee.emit(part_boule)


## Pose la moto à l'arrêt, compteur de distance à zéro.
func placer(endroit: Vector3, nouveau_cap: float) -> void:
	var tombait := a_terre
	position = endroit
	cap = nouveau_cap
	rotation.y = cap
	vitesse = 0.0
	braquage = 0.0
	inclinaison = 0.0
	_penche_vite = 0.0
	_contre = 0.0
	part_boule = 0.0
	a_terre = false
	dernier_choc = {}
	_depuis_contact = 1.0
	freine = 0.0
	accelere = 0.0
	pneus.reposer()
	suspension.reposer()
	freins.relacher()
	_lire_pente()
	rotation.x = asin(pente)
	embrayage = 0.0
	serrage = Vector2.ZERO
	distance = 0.0
	if tombait:
		scooter_tombe.effacer()
		scooter_tombe = null
		collision_layer = _couches.x
		collision_mask = _couches.y
		relevee.emit()
	penche_dessinee.poser(0.0)
	reset_physics_interpolation()            # le dessin ne glisse pas depuis l'ancienne place
	_image_replacee = Engine.get_process_frames()


## Là où elle est dessinée, entre deux calculs. Dans l'image où on vient de la replacer, Godot donne encore l'ancienne place.
func pose_dessinee() -> Transform3D:
	return global_transform if Engine.get_process_frames() == _image_replacee else get_global_transform_interpolated()


## Se baisser ne sert qu'en roulant : pas à l'arrêt, ni en reculant, ni en freinant.
func boule_possible() -> bool:
	return vitesse > VITESSE_BOULE and not frein and not recul and not a_terre


## Vitesse où le moteur ne pousse plus. Sur la route c'est sa coupure, et le gaz n'y change rien : la vitesse vient
## de la force, de l'air et de la pente. Dans la cour c'est la petite limite du lieu, que le gaz règle.
func plafond() -> float:
	if not reglages.vitesse_bridee:
		return reglages.vitesse_max
	return reglages.vitesse_max * lerpf(PART_VITESSE_PETIT_GAZ, 1.0, gaz) * (1.0 + reglages.gain_boule * part_boule)


## Toutes les forces, divisées par le poids total. « recul » freine d'abord, puis le pilote pousse avec les pieds.
func avancer_vitesse(dt: float) -> void:
	var poids := reglages.poids + reglages.poids_pilote
	var retenir := recul and vitesse > 0.0
	var voulu := Vector2(float(frein_avant or retenir), float(frein_arriere or retenir))
	if reglages.vitesse_bridee:                  # la cour garde ses freins simples
		serrage.x = move_toward(serrage.x, voulu.x, dt / DUREE_SERRAGE)
		serrage.y = move_toward(serrage.y, voulu.y, dt / DUREE_SERRAGE)
		freine = freinage()
	else:
		serrage = Freins.serrer(serrage, voulu, dt)
		freine = freins.avancer(serrage, reglages, adherence(), _en_travers, vitesse, avec_abs or aide, aide, dt)
	var retient := freine
	var pousse := _force_moteur(dt) / poids
	if not reglages.vitesse_bridee:              # sur un sol mou, la roue patine : elle ne pousse pas plus que ce qu'il tient
		pousse = minf(pousse, adherence() * G * PART_PATINE)
	_en_long = pousse - freine
	retient += Pneus.FREIN_COUTE * pneus.glisse
	if vitesse == 0.0 and frein_arriere:         # ce frein bloque la roue du moteur : l'embrayage patine, rien n'avance
		pousse = 0.0
	if vitesse <= 0.0 and recul and not frein:
		vitesse = maxf(vitesse - POUSSEE_PIEDS * dt, -reglages.vitesse_recul)
		return
	if vitesse >= 0.0:
		var air := lerpf(reglages.air, reglages.air_boule, part_boule) * vitesse * vitesse / poids
		retient += sol.roule * G + air
		if gaz <= 0.0:
			retient += FREIN_MOTEUR * smoothstep(LACHE_EMBRAYAGE - 0.6, LACHE_EMBRAYAGE + 0.6, vitesse)
		retient += G * pente                     # le poids retient en montée et pousse en descente
		vitesse = maxf(vitesse + (pousse - retient) * dt, 0.0)      # à l'arrêt, les freins retiennent le moteur
		accelere = maxf(pousse - retient, 0.0) if vitesse > 0.0 else 0.0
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
	force *= CourbeMoteur.facteur(reglages, CourbeMoteur.tours_en_roulant(reglages, vitesse, gaz, limite))
	return force * gaz * reglages.part_moteur * reste * embrayage * embrayage


## Ce que les pneus tiennent ici, en part du poids. Une bosse les allège un instant.
func adherence() -> float:
	return reglages.adherence * sol.adherence * suspension.appui


## La cour : m/s² donnés par les freins. L'avant freine le plus, car le poids passe dessus ; l'arrière seul est faible.
func freinage() -> float:
	var mu := adherence()
	var bascule := mu * reglages.hauteur_poids / reglages.empattement
	var avant_seul := mu * G * reglages.part_avant / (1.0 - bascule)
	var arriere_seul := mu * G * (1.0 - reglages.part_avant) / (1.0 + bascule)
	var ensemble := mu * G
	var x := serrage.x
	var y := serrage.y
	return reglages.serrage * (avant_seul * x * (1.0 - y) + arriere_seul * y * (1.0 - x) + ensemble * x * y)


func _guidon_a_fond() -> float:
	return lerpf(reglages.guidon_lent, reglages.guidon_rapide, minf(absf(vitesse) / reglages.vitesse_guidon, 1.0))


## rad/s avec la direction à fond, avant la limite des pneus. La moitié du volant donne la moitié du virage.
func lacet_a_fond() -> float:
	var par_angle := G * tan(deg_to_rad(_angle_voulu_max()) / PART_PENCHE) / maxf(absf(vitesse), 0.5)
	var par_guidon := vitesse * tan(_guidon_a_fond()) / reglages.empattement
	return clampf(par_guidon, -par_angle, par_angle)


## Degrés. L'aide suit ce que le sol tient ; sans aide, le pilote penche comme sur du goudron sec.
func _angle_voulu_max() -> float:
	if reglages.vitesse_bridee:              # la cour : trop lente pour glisser
		return reglages.inclinaison_max_deg
	var part := reglages.adherence * sol.adherence * TROP_DEMANDE_AIDE if aide else reglages.adherence * TROP_DEMANDE
	return minf(rad_to_deg(atan(part)) * PART_PENCHE, reglages.inclinaison_max_deg)


## Compare le virage voulu à ce que les pneus tiennent encore. Trop demandé : elle élargit, glisse, et peut tomber.
func _tenir(lacet: float, dt: float) -> float:
	if reglages.vitesse_bridee or sur_banc:
		return lacet
	_en_travers = lacet * vitesse
	pneus.avancer(_en_long, _en_travers, adherence(), vitesse, aide, freins.bloque, dt)
	if not aide and pneus.glisse >= 1.0:
		tomber()
		return 0.0
	if vitesse < Pneus.VITESSE_MIN:
		return lacet
	var au_plus := pneus.reste_pour_tourner(_en_long, adherence()) * (1.0 - PERTE_BLOQUEE.dot(freins.bloque)) / vitesse
	return clampf(lacet, -au_plus, au_plus)


## 0 = rien ne touche, 1 = la béquille appuie sur la route.
func frottement() -> float:
	if a_terre:
		return scooter_tombe.appuie
	var au_plus := reglages.inclinaison_max_deg
	return smoothstep(au_plus - BEQUILLE_AVANT, au_plus, absf(rad_to_deg(inclinaison))) if not sur_banc else 0.0


func tomber() -> void:
	if a_terre:
		return
	a_terre = true
	elan_chute = _devant() * vitesse
	scooter_tombe = ScooterTombe.new()
	scooter_tombe.cogne.connect(cogne.emit)
	scooter_tombe.touche.connect(touche.emit)
	scooter_tombe.retro_casse.connect(_perdre_retro)
	scooter_tombe.lancer(get_parent(), global_transform * Transform3D(Basis(Vector3.BACK, inclinaison), Vector3.ZERO), elan_chute,
			1.0 if inclinaison >= 0.0 else -1.0, dernier_choc if _depuis_contact == 0.0 else {}, hauteur_du_sol, sol_du_lieu, retros)
	_couches = Vector2i(collision_layer, collision_mask)
	collision_layer = 0
	collision_mask = 0
	_penche_vite = 0.0
	_contre = 0.0
	arretee = false
	freine = 0.0
	accelere = 0.0
	part_boule = 0.0
	embrayage = 0.0
	serrage = Vector2.ZERO
	freins.relacher()
	boule_changee.emit(0.0)
	tombee.emit()


## Le dessin est remis à neuf par CasseScooter.reparer().
func reparer() -> void:
	retros = [true, true]


func _perdre_retro(cote: int, elan: Vector3, force: float) -> void:
	retros[cote] = false
	retro_casse.emit(cote, elan, force)


## Par terre, c'est ScooterTombe qui bouge. La moto le suit à plat, sans tourner : la caméra reste calme.
func _suivre_la_chute() -> void:
	var avant := position
	var lieu := scooter_tombe.milieu()
	position = lieu
	_poser_au_sol()
	distance += Vector2(position.x - avant.x, position.z - avant.z).length()
	sol = sol_du_lieu.call(position) if sol_du_lieu.is_valid() else Sol.de("goudron")
	_lire_pente()
	rotation = Vector3(asin(pente), cap, 0.0)
	vitesse = Vector2(scooter_tombe.linear_velocity.x, scooter_tombe.linear_velocity.z).length()
	arretee = arretee or scooter_tombe.arrete()
	if arretee:
		vitesse = 0.0
	vitesse_changee.emit(vitesse)
	distance_changee.emit(distance)
	couchee.emit(scooter_tombe.global_transform)


## Lentement, le guidon fait tourner. Vite, c'est l'inclinaison : la moto se couche, puis elle tourne.
func _tourner(voulu: float, dt: float) -> float:
	var allure := absf(vitesse)
	var cible := atan(voulu * vitesse / G) * PART_PENCHE
	if reglages.vitesse_bridee:
		inclinaison += clampf((cible - inclinaison) * 8.0, -VITESSE_PENCHER, VITESSE_PENCHER) * dt
	else:
		_pencher(cible, dt)
	var par_inclinaison := G * tan(inclinaison / PART_PENCHE) / maxf(allure, 1.0)
	return lerpf(voulu, par_inclinaison, smoothstep(4.0, 9.0, vitesse))


## Un ressort sans rebond amène la moto à l'angle voulu. Pour la coucher, il faut passer les roues de l'autre côté :
## c'est le contre-braquage, d'autant plus fort que la moto se couche vite.
func _pencher(cible: float, dt: float) -> void:
	var w := remap(clampf(vitesse, VITE_DE.x, VITE_DE.y), VITE_DE.x, VITE_DE.y, VIVACITE.x, VIVACITE.y)
	if aide:
		w *= VIVACITE_AIDE
	var pousse := w * w * (cible - inclinaison) - 2.0 * w * _penche_vite      # rad/s²
	_penche_vite += pousse * dt
	inclinaison += _penche_vite * dt
	_contre = 0.0
	if not aide and not sur_banc:
		_contre = -clampf(pousse * reglages.hauteur_poids, -CONTRE_MAX, CONTRE_MAX) / maxf(vitesse, 1.0) * smoothstep(4.0, 9.0, vitesse)


## Très lentement, une moto se balance un peu et le guidon corrige. Ne change pas le chemin. Radians.
func _equilibre(dt: float) -> float:
	_temps += dt
	var part := smoothstep(0.4, 1.2, vitesse) * (1.0 - smoothstep(2.0, 4.0, vitesse))
	return deg_to_rad(0.9) * part * (sin(_temps * 3.1) + 0.5 * sin(_temps * 5.3 + 1.0)) / 1.5


## Le sable et le gravier poussent la roue avant d'un côté puis de l'autre. rad/s.
func _flottement() -> float:
	if sol.flotte == 0.0 or sur_banc:
		return 0.0
	var force := FLOTTEMENT * sol.flotte * smoothstep(3.0, 12.0, vitesse) * (0.5 if aide else 1.0)
	return force * (sin(_temps * 4.3) + 0.6 * sin(_temps * 7.1 + 1.0)) / 1.6


func _devant() -> Vector3:
	return Vector3(-sin(cap), 0.0, -cos(cap))


## Avance, et longe les murs. move_and_collide suit tout le trajet : on ne traverse rien, même vite.
func _avancer(deplacement: Vector3, dt: float) -> void:
	_depuis_contact += dt
	var touche := move_and_collide(deplacement)
	if touche == null:
		_poser_au_sol()
		return
	var normale := touche.get_normal()
	normale.y = 0.0
	if normale.length() < 0.01:           # touché par-dessus ou par-dessous : pas de mur à longer
		_poser_au_sol()
		return
	normale = normale.normalized()
	var sens := deplacement.normalized()
	if reglages.vitesse_bridee:              # la cour : trop lente pour tomber
		vitesse *= 1.0 - absf(sens.dot(normale))
	else:
		_toucher(sens, normale, touche.get_position(), dt)
		if a_terre:
			return
	move_and_collide(touche.get_remainder().slide(normale))
	_poser_au_sol()


## Un choc : arrêt, frôlement ou chute, selon la vitesse vers l'obstacle.
func _toucher(sens: Vector3, normale: Vector3, lieu: Vector3, dt: float) -> void:
	var vers := absf(vitesse) * maxf(-sens.dot(normale), 0.0)
	var nouveau := _depuis_contact > DUREE_CONTACT
	_depuis_contact = 0.0
	if vers <= 0.0:
		return
	var angle := asin(clampf(-sens.dot(normale), 0.0, 1.0))
	var le_long := sens.slide(normale)       # aussi long que le cosinus de l'angle
	var ejecte := vers * 3.6 >= reglages.choc_ejecte
	if nouveau:
		dernier_choc = {"vers": vers, "angle": angle, "lieu": lieu, "normale": normale, "ejecte": ejecte}
		choc.emit(vers, ejecte)
	if vers * 3.6 >= (reglages.choc_ejecte if aide else reglages.choc_chute):
		dernier_choc = {"vers": vers, "angle": angle, "lieu": lieu, "normale": normale, "ejecte": ejecte}
		if absf(inclinaison) < 0.1:          # elle se couche du côté opposé au mur
			inclinaison = 0.01 * (1.0 if normale.dot(_devant().cross(Vector3.UP)) < 0.0 else -1.0)
		tomber()                             # le vrai choc, c'est Jolt qui le calcule
	elif angle > ANGLE_LONGE or vitesse < 0.0:
		if nouveau:
			cogne.emit(vers)
		vitesse = -signf(vitesse) * minf(vers * REBOND, reglages.vitesse_recul)
	else:
		if nouveau:
			cogne.emit(vers)
			vitesse -= vers * PERTE_CHOC
		vitesse = maxf(vitesse - FROTTE_MUR * dt, 0.0)
		cap += clampf(wrapf(atan2(-le_long.x, -le_long.z) - cap, -PI, PI), -REDRESSE * dt, REDRESSE * dt)


func _poser_au_sol() -> void:
	position.y = hauteur_du_sol.call(position) if hauteur_du_sol.is_valid() else 0.0


## La pente entre les deux roues.
func _lire_pente() -> void:
	if not hauteur_du_sol.is_valid() or sur_banc:
		pente = 0.0
		return
	var roue := Vector3(-sin(cap), 0.0, -cos(cap)) * reglages.empattement / 2.0
	pente = clampf((hauteur_du_sol.call(position + roue) - hauteur_du_sol.call(position - roue)) / reglages.empattement, -0.6, 0.6)
