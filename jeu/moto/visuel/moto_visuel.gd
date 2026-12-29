class_name MotoVisuel
extends Node3D
## Le dessin de la moto, fait de formes simples. C'est lui qui penche.


func _ready() -> void:
	_construire()


func pencher(radians: float) -> void:
	rotation.z = radians


func _piece(mesh: Mesh, couleur: Color, pos: Vector3, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materiaux.uni(couleur)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	add_child(mi)


func _boite(taille: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = taille
	return b


func _construire() -> void:
	var roue := CylinderMesh.new()
	roue.top_radius = 0.33
	roue.bottom_radius = 0.33
	roue.height = 0.14
	var noir := Color(0.05, 0.05, 0.05)
	_piece(roue, noir, Vector3(0, 0.33, -0.7), Vector3(0, 0, 90))   # roue avant
	_piece(roue, noir, Vector3(0, 0.33, 0.7), Vector3(0, 0, 90))    # roue arrière

	_piece(_boite(Vector3(0.22, 0.3, 1.2)), Color(0.15, 0.15, 0.17), Vector3(0, 0.55, 0.05))   # cadre
	_piece(_boite(Vector3(0.3, 0.25, 0.5)), Color(0.9, 0.35, 0.05), Vector3(0, 0.82, -0.2))    # réservoir
	_piece(_boite(Vector3(0.28, 0.1, 0.6)), Color(0.08, 0.08, 0.08), Vector3(0, 0.78, 0.45))   # selle
	_piece(_boite(Vector3(0.07, 0.75, 0.07)), Color(0.7, 0.7, 0.75), Vector3(0, 0.7, -0.62),
			Vector3(-18, 0, 0))                                                                # fourche
	_piece(_boite(Vector3(0.7, 0.05, 0.05)), Color(0.1, 0.1, 0.1), Vector3(0, 1.05, -0.5))     # guidon

	var torse := CapsuleMesh.new()
	torse.radius = 0.2
	torse.height = 0.8
	_piece(torse, Color(0.1, 0.3, 0.8), Vector3(0, 1.3, 0.2), Vector3(25, 0, 0))

	var tete := SphereMesh.new()
	tete.radius = 0.17
	tete.height = 0.34
	_piece(tete, Color(0.9, 0.9, 0.9), Vector3(0, 1.82, -0.02))
