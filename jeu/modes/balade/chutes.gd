class_name Chutes
extends Node
## Une chute, du début à la fin : le pilote lâche le scooter, le bouton « Relever » arrive, il se lève, et on repart.
## La physique de la chute est dans MotoPhysique et CorpsChute. L'endroit où l'on repart : Balade.relever().

const DE_TROP := 3                 # chutes en DUREE secondes : on propose le niveau Débutant
const DUREE := 180.0
const ATTENTE_PILOTE := 5.0        # s après la chute : on se relève même s'il bouge encore
const BOUTON_APRES := 1.0          # s après la chute : le bouton « Relever » apparaît
const SEUL_APRES := 3.0            # s sans bouger : on se relève tout seul
const SAUT := 1.5                  # m/s vers le haut quand il est éjecté (estimé)
const DE_COTE := 0.8               # m/s : il se sépare du scooter
const BASCULE := 2.0               # rad/s

var fenetre := FenetreChutes.new()
var ralenti := Ralenti.new()
var temps := 0.0                   # s de balade
var quand: Array[float] = []       # l'heure des dernières chutes
var deja_propose := false          # une seule fois par balade
var veut_se_relever := false       # il a appuyé en pleine glissade : il se relève dès qu'il s'arrête
var _depuis_calme := 0.0           # s depuis que le scooter et le pilote ne bougent plus
var _depuis_chute := 0.0
var _etait_guidon := false
var _jeu: Balade


## La fenêtre se place dans le mode, comme les autres (les réglages les cachent tous ensemble).
func _init(jeu: Balade) -> void:
	_jeu = jeu
	jeu.add_child(fenetre)
	fenetre.fermee.connect(func() -> void: get_tree().paused = false)
	fenetre.debutant.connect(func() -> void:
		ReglagesJoueur.actuels().niveau = ReglagesJoueur.Niveau.DEBUTANT
		ReglagesJoueur.actuels().enregistrer())


## Le pilote lâche le scooter. Éjecté, il part devant et bascule ; sinon il glisse à côté.
func commencer() -> void:
	var moto := _jeu.moto
	var camera := _jeu.camera
	var visuel := _jeu.visuel
	if camera.libre:
		_jeu.vue.regarder_librement(false)
	_depuis_chute = 0.0
	_depuis_calme = 0.0
	veut_se_relever = false
	_jeu.boutons.passer = false
	_jeu.boutons.relacher()
	_jeu.boutons.montrer_seulement(["pause"])
	_jeu.moteur.caler()
	var ejecte: bool = moto.dernier_choc.get("ejecte", false)
	var travers := Vector3(cos(moto.cap), 0.0, -sin(moto.cap))      # la droite de la moto
	var cote := 1.0 if moto.inclinaison < 0.0 else -1.0
	var elan := moto.elan_chute + (Vector3.UP * SAUT if ejecte else travers * cote * DE_COTE)
	var tourne := -travers * BASCULE if ejecte else moto.elan_chute.normalized() * cote * BASCULE
	visuel.vue_guidon(false)
	if camera.guidon:
		_etait_guidon = true
		camera.guidon = false
		camera.suivre(moto, 1.0)
	visuel.pilote.lacher(_jeu, moto.hauteur_du_sol, moto.scooter_tombe, elan, tourne)
	camera.montrer_pilote(visuel.pilote.lieu, visuel.pilote.points)
	if ejecte and ReglagesJoueur.actuels().ralenti:
		ralenti.commencer()


## Le scooter est de nouveau debout : le pilote est dessus.
func rasseoir() -> void:
	ralenti.arreter()
	_jeu.boutons.montrer_seulement([])
	_jeu.camera.montrer_scooter()
	_jeu.visuel.pilote.remonter()
	if _etait_guidon:
		_etait_guidon = false
		_jeu.camera.guidon = true
		_jeu.visuel.vue_guidon(not _jeu.camera.libre)
		_jeu.camera.suivre(_jeu.moto, 1.0)


## À chaque image, appelé par le mode juste après la caméra.
## Le bouton « Relever » arrive un peu après la chute. Sans lui, on se relève quand plus rien ne bouge depuis un moment.
func suivre(dt: float) -> void:
	temps += dt
	if not _jeu.moto.a_terre:
		return
	var pilote := _jeu.visuel.pilote
	if pilote.se_releve():
		pilote.avancer_releve(dt)
		if pilote.debout():
			finir()
		return
	dt /= Engine.time_scale                                     # pendant le ralenti, on compte les vraies secondes
	_depuis_chute += dt
	if _peut_se_relever() and "relever" not in _jeu.boutons.seulement:
		_jeu.boutons.montrer_seulement(["pause", "relever"])
	if _jeu.moto.arretee and (pilote.calme() or _depuis_chute >= ATTENTE_PILOTE):
		_depuis_calme += dt
	if _depuis_calme >= SEUL_APRES or veut_se_relever and (pilote.presque_calme() or _depuis_chute >= ATTENTE_PILOTE):
		_lever_pilote()


## Il se met debout, puis il est de nouveau sur le scooter. Sans place pour se lever, c'est tout de suite.
func _lever_pilote() -> void:
	var pilote := _jeu.visuel.pilote
	if pilote.presque_calme() and pilote.se_relever(_jeu.moto.hauteur_du_sol):
		_jeu.boutons.passer = true
		_jeu.boutons.montrer_seulement(["pause", "relever"])
	else:
		finir()


## Premier appui sur « Relever » : il se relève. Deuxième : on passe.
func appuyer() -> void:
	if not _peut_se_relever():
		return
	ralenti.arreter()
	if veut_se_relever or _jeu.visuel.pilote.se_releve():
		finir()
		return
	veut_se_relever = true
	_jeu.boutons.passer = true
	_jeu.boutons.queue_redraw()


func _peut_se_relever() -> bool:
	return _jeu.moto.a_terre and _depuis_chute >= BOUTON_APRES


func finir() -> void:
	_jeu.relever()
	_jeu.moteur.demarrer()                # une chute le coupe : il repart tout seul
	compter()


func compter() -> void:
	quand.append(temps)
	quand = quand.filter(func(t: float) -> bool: return temps - t <= DUREE)
	if quand.size() < DE_TROP or deja_propose or _jeu.moto.aide:
		return
	deja_propose = true
	_jeu.boutons.relacher()
	get_tree().paused = true
	fenetre.ouvrir(quand.size())
