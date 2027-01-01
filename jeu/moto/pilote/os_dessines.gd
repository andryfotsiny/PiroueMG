class_name OsDessines
extends SkeletonModifier3D
## Les os du pilote qui tombe, tels qu'on les voit. Change l'image, pas le calcul.
##
## - Jolt les place 60 fois par seconde : ici ils glissent du calcul d'avant au dernier (voir EntreDeux).
## - Une articulation s'ouvre parfois de quelques centimètres, le calcul va trop vite pour elle : chaque os garde
##   sa longueur, et seulement l'angle donné par la chute.

const BASSIN := "pelvis"                 # le seul qui change aussi de place

var _noms: Array[String] = []            # un os vient après son parent
var _os: PackedInt32Array = []
var _parents: PackedInt32Array = []
var _places: PackedVector3Array = []     # place de l'os sur son parent, au repos
var _avant: Array[Quaternion] = []       # angles dans le squelette
var _apres: Array[Quaternion] = []
var _bassin := [Vector3.ZERO, Vector3.ZERO]


## « places » : nom -> Transform3D dans le monde.
func commencer(places: Dictionary) -> void:
	var sk := get_skeleton()
	for i in sk.get_bone_count():
		var nom := sk.get_bone_name(i)
		if places.has(nom):
			_noms.append(nom)
			_os.append(i)
			_parents.append(sk.get_bone_parent(i))
			_places.append(sk.get_bone_rest(i).origin)
	_apres.resize(_os.size())
	avancer(places)
	avancer(places)


## Une fois par calcul.
func avancer(places: Dictionary) -> void:
	var vers_lui := get_skeleton().global_transform.affine_inverse()
	_avant = _apres.duplicate()
	for k in _os.size():
		var ici: Transform3D = vers_lui * (places[_noms[k]] as Transform3D)
		_apres[k] = ici.basis.get_rotation_quaternion()
		if _noms[k] == BASSIN:
			_bassin = [_bassin[1], ici.origin]


## Où on voit son bassin, dans le monde.
func bassin() -> Vector3:
	return get_skeleton().global_transform * _bassin_entre()


func _bassin_entre() -> Vector3:
	return (_bassin[0] as Vector3).lerp(_bassin[1], Engine.get_physics_interpolation_fraction())


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	var part := Engine.get_physics_interpolation_fraction()
	for k in _os.size():
		var parent := sk.get_bone_global_pose(_parents[k]).basis.get_rotation_quaternion() if _parents[k] >= 0 else Quaternion.IDENTITY
		sk.set_bone_pose_rotation(_os[k], parent.inverse() * _avant[k].slerp(_apres[k], part))
		if _noms[k] == BASSIN:
			var vers_parent := sk.get_bone_global_pose(_parents[k]).affine_inverse() if _parents[k] >= 0 else Transform3D.IDENTITY
			sk.set_bone_pose_position(_os[k], vers_parent * _bassin_entre())
		else:
			sk.set_bone_pose_position(_os[k], _places[k])
