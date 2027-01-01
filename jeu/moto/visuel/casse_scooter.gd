class_name CasseScooter
extends Node3D
## Ce qui casse pendant une chute : les rétroviseurs se détachent, et un gros choc arrache des éclats de plastique.
## La physique décide quand un rétroviseur casse ; ici, on le montre. Rien ne change à la conduite.

signal cassee(force: float)              # un bruit de plastique, m/s du coup

const COUP_ECLATS := Vector2(5.0, 20.0)  # m/s perdus : les premiers éclats, puis le plus d'éclats (estimé)
const ECLATS := Vector2(3, 14)
const ECLATS_GLACE := 5
const REPOS := 0.15                      # s entre deux gerbes
const PART_ELAN := 0.8
const SAUTE := Vector2(1.2, 1.6)         # m/s : vers l'extérieur, vers le haut (estimé)
const NOIR := Color(0.05, 0.05, 0.055)
const GLACE := Color(0.72, 0.77, 0.82)

var morceaux: Array[PieceCassee] = []
var eclats := Eclats.new()
var _depuis := 1.0
var _rouge := Color(0.5, 0.02, 0.04)

@onready var _moto: MotoPhysique = get_parent()
@onready var _visuel: MotoVisuel = get_node("../Visuel")


func _ready() -> void:
	add_child(eclats)
	_rouge = _visuel.couleur("rouge", _rouge)
	_moto.touche.connect(_toucher)
	_moto.retro_casse.connect(_detacher)


func _process(dt: float) -> void:
	_depuis += dt


func _toucher(lieu: Vector3, normale: Vector3, force: float) -> void:
	if force < COUP_ECLATS.x or _depuis < REPOS:
		return
	_depuis = 0.0
	eclats.hauteur = _moto.hauteur_du_sol
	var part := clampf(inverse_lerp(COUP_ECLATS.x, COUP_ECLATS.y, force), 0.0, 1.0)
	eclats.jeter(roundi(lerpf(ECLATS.x, ECLATS.y, part)), lieu, normale, _moto.scooter_tombe.linear_velocity, [_rouge, _rouge, NOIR])
	cassee.emit(force)


## cote : 0 = gauche, 1 = droite.
func _detacher(cote: int, elan: Vector3, force: float) -> void:
	var piece := _visuel.retroviseurs.enlever(cote)
	var dehors := piece.global_basis.x.normalized() * (1.0 if cote == 1 else -1.0)
	var morceau := PieceCassee.new()
	_moto.get_parent().add_child(morceau)
	morceau.partir(piece, elan * PART_ELAN + dehors * SAUTE.x + Vector3.UP * SAUTE.y,
			Vector3(randfn(0, 4), randfn(0, 4), randfn(0, 4)), _moto.hauteur_du_sol)
	morceaux.append(morceau)
	eclats.hauteur = _moto.hauteur_du_sol
	eclats.jeter(ECLATS_GLACE, morceau.global_position, Vector3.UP, elan, [GLACE, NOIR])
	cassee.emit(force)
