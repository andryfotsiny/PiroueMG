class_name MouvementsScooter
extends RefCounted
## La suspension et la béquille latérale. Purement visuel : la conduite n'en dépend pas (voir physique/suspension.gd).
##
## Les roues restent au sol. La carrosserie, posée sur deux ressorts (avant et arrière), descend ou monte :
## elle plonge au freinage, s'assoit quand on accélère et bouge sur les petits défauts du sol.
## Le manuel ne donne ni la course ni la dureté : ces valeurs sont estimées.

# Mêmes points que dans creer_moto.py
const Z_AVANT := -0.685
const Z_ARRIERE := 0.575
const PIVOT_MOTEUR := Vector3(0, 0.30, 0.05)
const AMORTISSEUR_BAS := Vector3(0, 0.262, 0.672)
const AMORTISSEUR_HAUT := Vector3(0, 0.600, 0.560)
const AXE_FOURCHE := Vector3(0, 0.78, 0.325)

const BATTEMENTS := 2.2                              # allers-retours par seconde si on la laisse rebondir
const AMORTI := 0.38                                 # 1 = ne rebondit pas
const COURSE_AVANT := Vector2(-0.018, 0.055)         # m : détendue, écrasée
const COURSE_ARRIERE := Vector2(-0.018, 0.045)
const PLONGEE := 0.0050                              # m d'écrasement avant par m/s² de freinage
const ASSISE := 0.0032                               # m d'écrasement arrière par m/s² d'accélération
const FORCE_MAX := 9.0                               # m/s²
const VIBRATION := 0.0009                            # m, moteur au ralenti (estimé)
const DEFAUTS_SOL := 0.004                           # m : petites bosses du béton

const BEQUILLE_PLIEE := Vector3(-0.015, -0.004, -0.215)
const BEQUILLE_POSEE := Vector3(-0.400, -0.669, -0.626)
const DUREE_BEQUILLE := 0.45
const ATTENTE_BEQUILLE := 0.5                        # s, moteur coupé et arrêté

var tours := 0.0                                      # tours par minute, pour la vibration
var moteur_coupe := true
var plongee := 1.0                                   # moins de 1 : fourche plus ferme
var suspension: Suspension                           # sur la route : ses bosses. Vide dans la cour
var lieu := 0.0                                      # m roulés par la moto, pour tomber sur les mêmes bosses
var bequille := 1.0                                  # 0 pliée, 1 posée
var avant := 0.0                                     # m d'écrasement, + = la carrosserie descend
var arriere := 0.0

var _modele: Node3D
var _groupe: Node3D
var _fourche: Node3D
var _roue_avant: Node3D
var _repos_roue: Vector3
var _haut: Node3D
var _bas: Node3D
var _ressorts: Node3D
var _laterale: Node3D
var _hauteurs := Vector2.ZERO                        # carrosserie au-dessus des roues avant et arrière
var _elans := Vector2.ZERO
var _vitesse := 0.0
var _force := 0.0
var _chemin := 0.0
var _arret := ATTENTE_BEQUILLE
var _sol := FastNoiseLite.new()
var _temps := 0.0


func installer(modele: Node3D) -> void:
	_modele = modele
	_groupe = modele.get_node("GroupeMoteur")
	_fourche = modele.get_node("Direction/FourcheBasse")
	_roue_avant = modele.get_node("Direction/RoueAvant")
	_repos_roue = _roue_avant.position
	_haut = modele.get_node("AmortisseursHaut")
	_bas = modele.get_node("AmortisseursBas")
	_ressorts = modele.get_node("Ressorts")
	_laterale = modele.get_node("BequilleLaterale")
	_sol.frequency = 1.4                             # une bosse tous les 70 cm environ
	avancer(0.0, 0.0)


## 0 à 1 : à la fin du dépliage, le scooter se couche sur sa béquille.
func appui_bequille() -> float:
	return smoothstep(0.55, 1.0, bequille)


func avancer(vitesse: float, dt: float) -> void:
	_bouger_bequille(vitesse, dt)
	dt = minf(dt, 0.05)
	if dt > 0.0:
		var force := clampf((vitesse - _vitesse) / dt, -FORCE_MAX, FORCE_MAX)
		_force = lerpf(_force, force, 1.0 - exp(-18.0 * dt))
		_vitesse = vitesse
		_chemin += vitesse * dt
	var sol := Vector2(_sol.get_noise_1d(_chemin), _sol.get_noise_1d(_chemin + Z_AVANT - Z_ARRIERE)) * DEFAUTS_SOL
	if suspension != null and dt > 0.0:
		_chemin = lerpf(_chemin, lieu, 0.1) if absf(_chemin - lieu) < 5.0 else lieu
		sol += suspension.bosses(_chemin)
	var but := sol + Vector2(_force * (PLONGEE * plongee if _force < 0.0 else 0.0015), -_force * (ASSISE * plongee if _force > 0.0 else 0.0018))
	var w := TAU * BATTEMENTS
	for i in 4:                                      # petits pas : reste stable quand les images ralentissent
		_elans += ((but - _hauteurs) * w * w - _elans * 2.0 * AMORTI * w) * dt / 4.0
		_hauteurs += _elans * dt / 4.0
	avant = clampf(sol.x - _hauteurs.x, COURSE_AVANT.x, COURSE_AVANT.y)
	arriere = clampf(sol.y - _hauteurs.y, COURSE_ARRIERE.x, COURSE_ARRIERE.y)
	_temps += dt
	_placer(sol)
	_vibrer()


func _placer(sol: Vector2) -> void:
	# La carrosserie : hauteur voulue au-dessus de chaque roue
	var pente := ((sol.y - arriere) - (sol.x - avant)) / (Z_ARRIERE - Z_AVANT)
	_modele.position.y = sol.x - avant - Z_AVANT * pente
	_modele.rotation.x = -pente
	# Le bas de la fourche et la roue remontent d'autant dans le guidon
	var axe := AXE_FOURCHE.normalized()
	_fourche.position = axe * (avant / axe.y)
	_roue_avant.position = _repos_roue + _fourche.position
	# Le moteur, le pot et la roue arrière tournent autour du pivot
	var tour := Basis(Vector3.RIGHT, -asin(arriere / (Z_ARRIERE - PIVOT_MOTEUR.z)))
	_groupe.basis = tour
	# Les amortisseurs suivent, et leurs ressorts se tassent
	var bas := PIVOT_MOTEUR + tour * (AMORTISSEUR_BAS - PIVOT_MOTEUR)
	var repos := AMORTISSEUR_BAS - AMORTISSEUR_HAUT
	var long := bas - AMORTISSEUR_HAUT
	var sens := Basis(Quaternion(repos.normalized(), long.normalized()))
	_haut.basis = sens
	_bas.transform = Transform3D(sens, bas)
	var n := repos.normalized()
	var k := long.length() / repos.length() - 1.0
	_ressorts.basis = sens * Basis(Vector3.RIGHT + n * n.x * k, Vector3.UP + n * n.y * k, Vector3.BACK + n * n.z * k)


## Au ralenti, le gros cylindre secoue tout ; ça se calme quand les tours montent. Un écran ne peut pas montrer
## 33 secousses par seconde : on montre un tremblement plus lent et très petit.
func _vibrer() -> void:
	var force := smoothstep(150.0, 1500.0, tours) * lerpf(1.0, 0.25, smoothstep(2200.0, 4000.0, tours))
	var a := sin(_temps * TAU * 13.0) * force
	var c := sin(_temps * TAU * 17.3 + 0.7) * force
	_groupe.position = PIVOT_MOTEUR + Vector3(0.0004 * c, VIBRATION * a, 0.0)
	_modele.position.x = VIBRATION * 0.4 * c
	_modele.position.y += VIBRATION * 0.5 * a
	_modele.rotation.z = deg_to_rad(0.07) * c


func _bouger_bequille(vitesse: float, dt: float) -> void:
	_arret = _arret + dt if moteur_coupe and absf(vitesse) < 0.05 else 0.0
	bequille = move_toward(bequille, 1.0 if _arret >= ATTENTE_BEQUILLE else 0.0, dt / DUREE_BEQUILLE)
	var tour := Quaternion(BEQUILLE_PLIEE.normalized(), BEQUILLE_POSEE.normalized())
	_laterale.basis = Basis(Quaternion.IDENTITY.slerp(tour, smoothstep(0.0, 1.0, bequille)))
