class_name Surveillance
extends Node
## Regarde si le jeu ralentit ou si le téléphone chauffe trop. Elle demande avant de baisser un réglage : rien ne change tout seul.

const FENETRE := 5.0               # s : durée de chaque mesure
const TROP_LENT := 55.0            # images/s en moyenne. La cible est 60
const AU_DEBUT := 10.0             # s : le lieu vient d'être chargé, on ne juge pas encore
const APRES_OUI := 60.0            # s avant de pouvoir redemander
const TROU := 0.5                  # s : une image aussi longue est une pause, pas un ralentissement

var fenetre := FenetreRalenti.new()
var se_tait := false               # il a dit non : plus de question pendant cette balade
var _attente := AU_DEBUT
var _images := 0
var _duree := 0.0
var _avant := 0
var _lent := false
var _chaleur := ChaleurTelephone.Etat.INCONNU as int
var _chaleur_dite := false         # la chaleur seule ne fait qu'une question
var _a_dit_oui := false
var _sur_telephone := OS.has_feature("mobile")      # sur le PC, elle ne mesure rien
var _jeu: Balade


func _init(jeu: Balade) -> void:
	_jeu = jeu
	jeu.add_child(fenetre)
	fenetre.accepte.connect(_baisser)
	fenetre.fermee.connect(_repondre)


func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec()          # les vraies secondes, même pendant le ralenti d'une chute
	var dt := (t - _avant) / 1e6
	_avant = t
	if dt > TROU:
		_recommencer()
		return
	if _attente > 0.0:
		_attente -= dt
		return
	_images += 1
	_duree += dt
	if _duree >= FENETRE and _sur_telephone:
		juger(_images / _duree, ChaleurTelephone.lire())
		_recommencer()
	if _faut_demander() and _jeu.peut_demander():
		demander()


func juger(images_par_s: float, chaleur: int) -> void:
	_lent = images_par_s < TROP_LENT
	_chaleur = chaleur


func _recommencer() -> void:
	_images = 0
	_duree = 0.0


func _faut_demander() -> bool:
	var r := ReglagesJoueur.actuels()
	if se_tait or not r.avertir or _jeu.pilote != null or not r.peut_baisser():
		return false
	return _lent or _chaleur >= ChaleurTelephone.Etat.MOYEN and not _chaleur_dite


func demander() -> void:
	_a_dit_oui = false
	_chaleur_dite = _chaleur_dite or _chaleur >= ChaleurTelephone.Etat.MOYEN
	_jeu.boutons.relacher()
	get_tree().paused = true
	fenetre.ouvrir(_chaleur >= ChaleurTelephone.Etat.LEGER, _lent)


func _baisser() -> void:
	_a_dit_oui = true
	var r := ReglagesJoueur.actuels()
	r.baisser()
	r.appliquer(get_viewport())
	r.enregistrer()


## Le bouton « retour » du téléphone ferme la fenêtre : c'est un non.
func _repondre() -> void:
	se_tait = not _a_dit_oui
	_lent = false
	_attente = APRES_OUI
	_recommencer()
	get_tree().paused = false
