class_name LongueurOs
extends SkeletonModifier3D
## Pendant une chute, une articulation s'ouvre parfois de quelques centimètres : le calcul va trop vite pour elle.
## Ici, chaque os garde sa longueur et seulement l'angle donné par la chute. Change l'image, pas le calcul.

var _os: PackedInt32Array = []
var _places: PackedVector3Array = []     # place de l'os sur son parent, au repos


func suivre(squelette: Skeleton3D, noms: Array) -> void:
	for nom: String in noms:
		var i := squelette.find_bone(nom)
		_os.append(i)
		_places.append(squelette.get_bone_rest(i).origin)


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	for k in _os.size():
		sk.set_bone_pose_position(_os[k], _places[k])
