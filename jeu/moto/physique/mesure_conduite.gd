class_name MesureConduite
extends Node
## Regarde rouler la moto et note tout dans un fichier CSV. Ne change rien à la conduite.
## Les fichiers restent dans le téléphone (user://mesures). Les places sont celles du jeu, en mètres : pas de GPS.

const DOSSIER := "user://mesures"
const COLONNES := "temps_s,x_m,y_m,z_m,distance_m,vitesse_kmh,inclinaison_deg,guidon_deg,gaz,frein_avant,frein_arriere,adherence,calculs_par_s"
const LIGNES_PAR_SECONDE := 10
const SAUT := 5.0                        # m en un calcul : la moto a été replacée, pas conduite

const CHOC := 30.0                       # m/s² : plus que les pneus ne peuvent faire, donc un mur

var moto: MotoPhysique
var adherence := 0.0                     # part du poids demandée aux pneus : freiner, tirer et tourner ensemble
var plus_forte := 0.0                    # la plus grande depuis le début
var fichier := ""

var _sortie: FileAccess
var _temps := 0.0
var _prochaine := 0.0
var _dixieme := 0.0                      # la plus grande depuis la dernière ligne
var _guidon := 0.0
var _vitesse := 0.0
var _cap := 0.0
var _lieu := Vector3.ZERO


## À ajouter après la moto : ses calculs du même instant sont alors déjà faits.
func suivre(m: MotoPhysique) -> void:
	moto = m
	moto.guidon_tourne.connect(func(angle: float) -> void: _guidon = angle)
	_retenir()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	fichier = "%s/conduite_%s.csv" % [DOSSIER, Time.get_datetime_string_from_system().replace(":", "-")]
	_sortie = FileAccess.open(fichier, FileAccess.WRITE)
	if _sortie == null:
		push_warning("Mesures non enregistrées : %s" % error_string(FileAccess.get_open_error()))
	else:
		_sortie.store_line(COLONNES)


func _physics_process(dt: float) -> void:
	_temps += dt
	var acceleration := (moto.vitesse - _vitesse) / dt
	if moto.position.distance_to(_lieu) > SAUT or absf(acceleration) > CHOC:
		adherence = 0.0
	else:
		adherence = demandee(moto, acceleration, wrapf(moto.cap - _cap, -PI, PI) / dt)
	_retenir()
	plus_forte = maxf(plus_forte, adherence)
	_dixieme = maxf(_dixieme, adherence)
	if _temps >= _prochaine:
		_prochaine += 1.0 / LIGNES_PAR_SECONDE
		_ecrire()
		_dixieme = 0.0


## Ce que les pneus doivent tenir, en part du poids. En long : la moto change de vitesse, monte et pousse l'air
## (le roulement freine sans user d'adhérence).
## En travers : elle tourne. Un pneu n'a qu'une adhérence pour les deux, donc on les compose.
static func demandee(m: MotoPhysique, acceleration: float, lacet: float) -> float:
	var poids := m.reglages.poids + m.reglages.poids_pilote
	var air := lerpf(MotoPhysique.AIR, MotoPhysique.AIR_BOULE, m.part_boule) * m.vitesse * absf(m.vitesse) / poids
	var en_long := 0.0 if m.vitesse == 0.0 else acceleration + MotoPhysique.G * m.pente + air + MotoPhysique.G * MotoPhysique.ROULEMENT * signf(m.vitesse)
	return Vector2(en_long, m.vitesse * lacet).length() / MotoPhysique.G


func _retenir() -> void:
	_vitesse = moto.vitesse
	_cap = moto.cap
	_lieu = moto.position


func _ecrire() -> void:
	if _sortie == null:
		return
	_sortie.store_line("%.2f,%.2f,%.2f,%.2f,%.2f,%.1f,%.1f,%.2f,%.2f,%.2f,%.2f,%.3f,%d" % [_temps, _lieu.x, _lieu.y, _lieu.z, moto.distance,
			moto.vitesse * 3.6, rad_to_deg(moto.inclinaison), rad_to_deg(_guidon), moto.gaz, moto.serrage.x, moto.serrage.y,
			_dixieme, Engine.physics_ticks_per_second])
	if int(_temps * LIGNES_PAR_SECONDE) % LIGNES_PAR_SECONDE == 0:
		_sortie.flush()                      # une fois par seconde : rien n'est perdu si le jeu est coupé
