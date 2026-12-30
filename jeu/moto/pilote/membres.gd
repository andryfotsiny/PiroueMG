class_name MembresPilote
extends SkeletonModifier3D
## Tient les mains sur le guidon et les pieds sur le plancher ou au sol (cinématique inverse à deux os).
##
## Pour chaque membre, on donne l'endroit du poignet ou de la cheville, son orientation, et le côté vers lequel
## le coude ou le genou doit plier. Tout est dans le repère du squelette.

class Membre:
	var os: Array[int]                       # bras ou cuisse, avant-bras ou tibia, main ou pied
	var longueurs: Vector2
	var repos: Array[Basis]                  # orientation des os au repos
	var axes: Array[Basis]                   # repère (direction de l'os, côté du pli) au repos
	var cible := Vector3.ZERO
	var tour := Basis.IDENTITY               # rotation de la main ou du pied depuis sa pose de repos
	var pli := Vector3.FORWARD               # le coude ou le genou est tiré vers ce point
	var manque := 0.0                        # m entre l'endroit voulu et l'endroit atteint

var membres := {}                            # « bras_l », « bras_r », « jambe_l », « jambe_r »


func preparer(squelette: Skeleton3D) -> void:
	for c: String in ["_l", "_r"]:
		membres["bras" + c] = _membre(squelette, ["upperarm" + c, "lowerarm" + c, "hand" + c], false)
		membres["jambe" + c] = _membre(squelette, ["thigh" + c, "calf" + c, "foot" + c], true)


func _membre(s: Skeleton3D, noms: Array, jambe: bool) -> Membre:
	var m := Membre.new()
	var p: Array[Vector3] = []
	for nom: String in noms:
		var i := s.find_bone(nom)
		m.os.append(i)
		p.append(s.get_bone_global_rest(i).origin)
		m.repos.append(s.get_bone_global_rest(i).basis)
	m.longueurs = Vector2(p[0].distance_to(p[1]), p[1].distance_to(p[2]))
	var ligne := (p[2] - p[0]).normalized()
	var cote := Vector3.FORWARD if jambe else (p[1] - p[0]).slide(ligne).normalized()
	m.axes = [_repere(p[1] - p[0], cote), _repere(p[2] - p[1], cote)]
	return m


static func _repere(direction: Vector3, cote: Vector3) -> Basis:
	var d := direction.normalized()
	var c := cote.slide(d).normalized()
	return Basis(d, c, d.cross(c))


func _process_modification_with_delta(_dt: float) -> void:
	var s := get_skeleton()
	for m: Membre in membres.values():
		var depart := s.get_bone_global_pose(m.os[0]).origin
		var vers := m.cible - depart
		var a := m.longueurs.x
		var b := m.longueurs.y
		var d := clampf(vers.length(), absf(a - b) + 0.01, (a + b) * 0.999)
		var u := vers.normalized()
		var v := (m.pli - depart).slide(u).normalized()
		var le_long := (a * a - b * b + d * d) / (2.0 * d)
		var milieu := depart + u * le_long + v * sqrt(maxf(a * a - le_long * le_long, 0.0))
		var bout := depart + u * d
		m.manque = bout.distance_to(m.cible)
		s.set_bone_global_pose(m.os[0], Transform3D(_repere(milieu - depart, v) * m.axes[0].transposed() * m.repos[0], depart))
		s.set_bone_global_pose(m.os[1], Transform3D(_repere(bout - milieu, v) * m.axes[1].transposed() * m.repos[1], milieu))
		s.set_bone_global_pose(m.os[2], Transform3D(m.tour * m.repos[2], bout))


## Distance entre l'endroit voulu et l'endroit atteint : zéro si le membre est assez long.
func ecart(nom: String) -> float:
	return (membres[nom] as Membre).manque
