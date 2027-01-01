class_name FeuxScooter
extends Node
## Les lampes du scooter : phare, feux de position, feu arrière, feu stop et quatre clignotants.
##
## Chaque lampe a sa matière dans le modèle Blender : on la fait briller, avec une lueur autour.
## Seul le phare éclaire vraiment la cour, et seulement le soir. Mesuré sur le S22 : trois petites lumières de plus,
## pour le feu arrière et les clignotants, faisaient tomber le jeu à 30 images/s.
## Comme dans le manuel : les feux demandent le moteur, le stop et les clignotants non.
## À l'arrière, la lampe s'allume seulement quand on freine (choix de Michel, plus simple que le vrai).

enum Feux { ETEINTS, POSITION, PHARE }             # l'interrupteur à droite du guidon

# Couleurs et forces estimées : pas encore d'image des lampes allumées.
const BLANC := Color(1.0, 0.93, 0.80)
const ROUGE := Color(1.0, 0.05, 0.03)
const ORANGE := Color(1.0, 0.42, 0.03)
# lampe -> couleur, taille de la lueur (m), vers où elle éclaire
const LAMPES := {
	"phare": [BLANC, 0.0, Vector3.FORWARD],         # la lueur est sur l'ampoule
	"ampoule": [BLANC, 0.55, Vector3.FORWARD],
	"feu_position": [Color(0.92, 0.96, 1.0), 0.0, Vector3.FORWARD],
	"feu": [ROUGE, 0.0, Vector3.BACK],
	"feu_stop": [ROUGE, 0.42, Vector3.BACK],
	"cligno_avant_gauche": [ORANGE, 0.30, Vector3(-0.6, 0, -0.8)],
	"cligno_avant_droit": [ORANGE, 0.30, Vector3(0.6, 0, -0.8)],
	"cligno_arriere_gauche": [ORANGE, 0.30, Vector3(-0.4, 0, 0.9)],
	"cligno_arriere_droit": [ORANGE, 0.30, Vector3(0.4, 0, 0.9)],
}
# Le code éclaire près et vers le bas, le plein phare loin et droit devant : pente, ouverture, portée, force.
const CODE := [-17.0, 27.0, 13.0, 5.0]
const PLEIN := [-7.0, 30.0, 28.0, 10.0]

var feux := Feux.ETEINTS
var plein := false
var stop := false
var clignotant := 0                                 # -1 gauche, 0 éteint, 1 droite
var eclat := false                                  # le clignotant est dans son temps allumé
var moteur := false
var soir := false

var _matieres := {}                                 # lampe -> sa matière
var _halos := {}                                    # lampe -> la matière de sa lueur
var _noeuds_halos := {}
var _forces := {}
var _faisceau := SpotLight3D.new()


## Cherche les lampes dans les pièces du modèle.
func installer(pieces: Array[MeshInstance3D]) -> void:
	for piece: MeshInstance3D in pieces:
		for i in piece.mesh.get_surface_count():
			var matiere := piece.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere != null and LAMPES.has(matiere.resource_name):
				_preparer(piece, i, matiere)
	for nom: String in LAMPES:
		if not _matieres.has(nom):
			push_error("Lampe absente du modèle : " + nom)
	_faisceau.shadow_enabled = false                # une ombre de plus coûterait trop au téléphone
	_faisceau.light_color = BLANC
	_faisceau.light_specular = 0.2
	_faisceau.spot_attenuation = 0.7
	_faisceau.spot_angle_attenuation = 0.6
	_noeuds_halos["ampoule"].get_parent().add_child(_faisceau)     # il tourne avec le guidon
	_faisceau.position = _noeuds_halos["ampoule"].position + Vector3(0, 0, -0.05)
	actualiser()


func _preparer(piece: MeshInstance3D, surface: int, modele: StandardMaterial3D) -> void:
	var nom := modele.resource_name
	var couleur: Color = LAMPES[nom][0]
	var matiere: StandardMaterial3D = _matieres.get(nom)       # la même lampe peut être dans deux pièces, à gauche et à droite
	if matiere == null:
		matiere = modele.duplicate()
	matiere.emission_enabled = true
	matiere.emission_texture = null
	matiere.emission = couleur
	piece.set_surface_override_material(surface, matiere)
	_matieres[nom] = matiere
	if LAMPES[nom][1] == 0.0:
		return
	var boite := AABB()
	var points: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	for i in points.size():
		boite = AABB(points[i], Vector3.ZERO) if i == 0 else boite.expand(points[i])
	var halo := MeshInstance3D.new()
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * LAMPES[nom][1]
	halo.mesh = carre
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.extra_cull_margin = 0.3
	var lueur := ShaderMaterial.new()
	lueur.shader = preload("res://moto/visuel/halo.gdshader")
	lueur.set_shader_parameter("couleur", couleur)
	lueur.set_shader_parameter("devant", LAMPES[nom][2])
	halo.material_override = lueur
	piece.add_child(halo)
	halo.position = boite.get_center()
	_halos[nom] = lueur
	_noeuds_halos[nom] = halo


## Force de chaque lampe, de 0 (éteinte) à 1.
func force(nom: String) -> float:
	return _forces.get(nom, 0.0)


func feux_allumes() -> bool:
	return moteur and feux != Feux.ETEINTS


func plein_phare() -> bool:
	return moteur and feux == Feux.PHARE and plein


func actualiser() -> void:
	var allumes := feux_allumes()
	var phare := moteur and feux == Feux.PHARE
	_allumer("phare", (0.6 if plein else 0.35) if phare else 0.0)
	_allumer("ampoule", (1.0 if plein else 0.7) if phare else 0.0)
	_allumer("feu_position", 0.8 if allumes else 0.0)
	_allumer("feu", 1.0 if stop else 0.0)
	_allumer("feu_stop", 1.0 if stop else 0.0)
	for cote: int in [-1, 1]:
		for bout: String in ["avant", "arriere"]:
			_allumer("cligno_%s_%s" % [bout, "gauche" if cote < 0 else "droit"], 1.0 if clignotant == cote and eclat else 0.0)
	var reglage: Array = PLEIN if plein else CODE
	_faisceau.visible = soir and phare
	_faisceau.rotation_degrees.x = reglage[0]
	_faisceau.spot_angle = reglage[1]
	_faisceau.spot_range = reglage[2]
	_faisceau.light_energy = reglage[3]


func _allumer(nom: String, combien: float) -> void:
	_forces[nom] = combien
	(_matieres[nom] as StandardMaterial3D).emission_energy_multiplier = combien * (1.6 if soir else 2.2)
	if _halos.has(nom):
		(_noeuds_halos[nom] as Node3D).visible = combien > 0.0
		(_halos[nom] as ShaderMaterial).set_shader_parameter("force", combien * (0.9 if soir else 0.55))
