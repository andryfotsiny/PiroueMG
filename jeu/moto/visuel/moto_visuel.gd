class_name MotoVisuel
extends Node3D
## Le dessin du scooter et du pilote, fait de formes simples. C'est lui qui penche.
##
## Dimensions du Kymco G6 (site officiel, relevées par Michel) : longueur 1,85 m, largeur 0,735 m,
## hauteur 1,115 m, empattement 1,26 m, selle 0,785 m, garde au sol 0,13 m.
## Pilote de 1,68 m : assis, le haut de la tête arrive à environ 1,66 m.
## Repère : x à droite, y en haut, avant = -z, origine au sol entre les deux roues.

const DEMI_EMPATTEMENT := 0.63
const RAYON_ROUE := 0.23          # pneus 110/70-12

const NOIR := Color("1b1b1e")
const GRIS := Color("2e2f34")
const METAL := Color("85878c")
const ROUGE := Color("7f1d24")
const FEU := Color("d8261f")
const BLEU := Color("2446a8")
const PEAU := Color("6b4531")
const TISSU := Color("8b91aa")
const CASQUE := Color("dcdcdc")


# Axe autour duquel le guidon tourne : du haut de la colonne vers la roue avant.
const HAUT_COLONNE := Vector3(0, 1.01, -0.36)
const AXE_DIRECTION := Vector3(0, 0.945, 0.327)
const COUDE := Vector3(0.27, 1.08, -0.06)
const MAIN := Vector3(0.30, 1.02, -0.35)

var _matiere: StandardMaterial3D
var _direction: Node3D             # tout ce qui tourne avec le guidon
var _corps: MeshInstance3D         # tête et buste, invisibles dans la vue guidon
var _avant_bras: Array[Node3D] = []


func _ready() -> void:
	_matiere = StandardMaterial3D.new()
	_matiere.vertex_color_use_as_albedo = true
	_matiere.vertex_color_is_srgb = true
	_matiere.roughness = 0.6

	var fixe := MaillageColore.new()
	_roue(fixe, 1.0)
	_carrosserie(fixe)
	_jambes(fixe)
	_dessiner(fixe, self)

	var mobile := MaillageColore.new()
	_roue(mobile, -1.0)
	_guidon(mobile)
	_direction = Node3D.new()
	_direction.position = HAUT_COLONNE
	add_child(_direction)
	_dessiner(mobile, _direction).position = -HAUT_COLONNE

	var corps := MaillageColore.new()
	_buste(corps)
	_corps = _dessiner(corps, self)

	for x: float in [-1.0, 1.0]:
		var bras := MaillageColore.new()
		bras.tube(Vector3.ZERO, Vector3.FORWARD * COUDE.distance_to(MAIN), 0.038, 0.028, PEAU)
		_avant_bras.append(_dessiner(bras, self))
	tourner_guidon(0.0)


func _dessiner(m: MaillageColore, parent: Node3D) -> MeshInstance3D:
	var dessin := MeshInstance3D.new()
	dessin.mesh = m.maillage()
	dessin.material_override = _matiere
	parent.add_child(dessin)
	return dessin


## Tourne le guidon et la roue avant. Les avant-bras suivent les mains.
func tourner_guidon(radians: float) -> void:
	_direction.basis = Basis(AXE_DIRECTION.normalized(), radians)
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var coude := Vector3(x * COUDE.x, COUDE.y, COUDE.z)
		var main := HAUT_COLONNE + _direction.basis * (Vector3(x * MAIN.x, MAIN.y, MAIN.z) - HAUT_COLONNE)
		var bras := Basis.looking_at(main - coude)
		bras.z *= coude.distance_to(main) / COUDE.distance_to(MAIN)
		_avant_bras[i].transform = Transform3D(bras, coude)


## Dans la vue guidon, on est dans la tête du pilote : on ne garde que son ombre.
func vue_guidon(active: bool) -> void:
	_corps.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if active
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func pencher(radians: float) -> void:
	rotation.z = radians


## cote : -1 = roue avant avec sa fourche, 1 = roue arrière avec ses amortisseurs.
func _roue(m: MaillageColore, cote: float) -> void:
	var z := cote * DEMI_EMPATTEMENT
	m.tube(Vector3(-0.055, RAYON_ROUE, z), Vector3(0.055, RAYON_ROUE, z), RAYON_ROUE, RAYON_ROUE, NOIR, 20)
	m.tube(Vector3(-0.06, RAYON_ROUE, z), Vector3(0.06, RAYON_ROUE, z), 0.15, 0.15, METAL, 16)
	for x: float in [-0.08, 0.08]:
		if cote < 0.0:
			m.tube(Vector3(x, RAYON_ROUE, z), Vector3(x, 0.60, -0.50), 0.022, 0.028, METAL)
		else:
			m.tube(Vector3(x * 1.6, 0.33, 0.66), Vector3(x * 1.5, 0.62, 0.52), 0.032, 0.032, BLEU)
	if cote < 0.0:
		m.peau([[0.40, -0.50, 0.075, 0.03], [0.50, -0.63, 0.08, 0.03], [0.42, -0.82, 0.07, 0.02],
				[0.34, -0.90, 0.04, 0.01]], NOIR)          # garde-boue


## Chaque ligne d'une peau : hauteur, z, demi-largeur, demi-épaisseur.
func _carrosserie(m: MaillageColore) -> void:
	m.peau([[0.27, 0.10, 0.12, 0.10], [0.30, 0.35, 0.14, 0.12], [0.30, 0.62, 0.11, 0.09]], GRIS)             # moteur
	m.peau([[0.32, -0.45, 0.13, 0.05], [0.33, -0.20, 0.18, 0.05], [0.36, 0.12, 0.17, 0.08]], GRIS)           # plancher
	m.peau([[0.36, 0.05, 0.14, 0.06], [0.55, 0.14, 0.15, 0.10], [0.66, 0.40, 0.17, 0.12],
			[0.72, 0.68, 0.13, 0.08], [0.75, 0.86, 0.07, 0.04]], GRIS)                                       # coque arrière
	m.peau([[0.60, 0.12, 0.13, 0.06], [0.68, 0.38, 0.185, 0.075], [0.74, 0.70, 0.145, 0.055],
			[0.77, 0.87, 0.08, 0.03]], ROUGE)                                                                # flancs rouges
	m.peau([[0.715, -0.08, 0.10, 0.04], [0.735, 0.10, 0.145, 0.05], [0.745, 0.32, 0.15, 0.05],
			[0.775, 0.42, 0.135, 0.05], [0.79, 0.70, 0.09, 0.03]], NOIR)                                     # selle
	m.peau([[0.735, 0.86, 0.085, 0.022], [0.735, 0.895, 0.05, 0.015]], FEU)                                  # feu arrière
	m.peau([[0.70, 0.80, 0.075, 0.02], [0.52, 0.86, 0.085, 0.015], [0.32, 0.915, 0.05, 0.01]], GRIS)         # bavette
	m.tube(Vector3(0.17, 0.27, 0.30), Vector3(0.19, 0.36, 0.86), 0.05, 0.07, NOIR)                          # échappement
	m.peau([[0.34, -0.40, 0.15, 0.04], [0.60, -0.43, 0.21, 0.06], [0.82, -0.45, 0.17, 0.07],
			[0.98, -0.42, 0.10, 0.06]], ROUGE)                                                               # tablier
	m.peau([[0.62, -0.52, 0.12, 0.06], [0.70, -0.66, 0.08, 0.05], [0.68, -0.76, 0.03, 0.02]], ROUGE)         # nez


func _guidon(m: MaillageColore) -> void:
	m.peau([[1.00, -0.33, 0.11, 0.05], [1.045, -0.43, 0.14, 0.065], [1.00, -0.54, 0.08, 0.05]], GRIS)
	m.tube(Vector3(-0.3675, 1.01, -0.36), Vector3(0.3675, 1.01, -0.36), 0.018, 0.018, NOIR)
	for x: float in [-1.0, 1.0]:
		m.tube(Vector3(x * 0.22, 1.02, -0.40), Vector3(x * 0.30, 1.16, -0.44), 0.008, 0.008, NOIR)
		m.boule(Vector3(x * 0.31, 1.19, -0.44), Vector3(0.05, 0.065, 0.015), GRIS)                           # rétroviseurs
		m.boule(Vector3(x * MAIN.x, MAIN.y, MAIN.z), Vector3(0.035, 0.03, 0.05), PEAU)                       # mains


func _buste(m: MaillageColore) -> void:
	m.peau([[0.93, 0.19, 0.17, 0.125], [1.04, 0.18, 0.155, 0.11], [1.20, 0.15, 0.185, 0.12],
			[1.31, 0.13, 0.18, 0.09], [1.36, 0.12, 0.08, 0.06]], NOIR)                                       # tee-shirt
	m.tube(Vector3(0, 1.33, 0.12), Vector3(0, 1.44, 0.09), 0.055, 0.05, PEAU)
	m.boule(Vector3(0, 1.525, 0.07), Vector3(0.115, 0.135, 0.135), CASQUE)
	for x: float in [-1.0, 1.0]:
		var epaule := Vector3(x * 0.185, 1.29, 0.13)
		var coude := Vector3(x * COUDE.x, COUDE.y, COUDE.z)
		var milieu := epaule.lerp(coude, 0.6)
		m.boule(epaule, Vector3(0.06, 0.06, 0.06), NOIR)
		m.tube(epaule, milieu, 0.058, 0.055, NOIR)
		m.tube(milieu, coude, 0.043, 0.038, PEAU)
		m.boule(coude, Vector3(0.04, 0.04, 0.04), PEAU)


func _jambes(m: MaillageColore) -> void:
	m.peau([[0.78, 0.20, 0.15, 0.10], [0.86, 0.20, 0.185, 0.14], [0.96, 0.19, 0.165, 0.12]], TISSU)          # bassin
	for x: float in [-1.0, 1.0]:
		var genou := Vector3(x * 0.14, 0.80, -0.27)
		var cheville := Vector3(x * 0.12, 0.45, -0.22)
		m.tube(Vector3(x * 0.09, 0.85, 0.14), genou, 0.09, 0.07, TISSU)
		m.boule(genou, Vector3(0.07, 0.07, 0.07), TISSU)
		m.tube(genou, cheville, 0.07, 0.06, TISSU)
		m.boule(Vector3(x * 0.12, 0.415, -0.27), Vector3(0.045, 0.04, 0.12), CASQUE)                         # chaussures
