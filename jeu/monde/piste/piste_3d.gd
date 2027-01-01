class_name Piste3D
extends Node3D
## La piste d'essai : une ligne droite et plate, dessinée par calcul. Elle part de (0, 0, 0) et va vers -Z.
##
## Tout le goudron, avec ses lignes, est un seul dessin : les lignes blanches sont des bandes de la route, pas des
## morceaux posés dessus. Les bas-côtés, les bornes et les portiques en font deux autres.

const TEXTURES := "res://monde/piste/textures"
const PAS := 3.0                                 # m : un trait de la ligne du milieu, puis un vide
const TRAIT := 0.12                              # m : largeur des lignes
const BORD := 0.25                               # m entre la ligne de côté et la terre
const GOUDRON := Color("67655f")
const USE := Color("585650")                     # là où passent les roues
const BLANC := Color("efece2")
const TERRE := Color("b07a50")                   # terre rouge, estimée
const SOL := Color("b9a468")                     # sous l'herbe sèche, estimé
const BANDES := {"gravier": Color("a29c92"), "sable": Color("ead9a6")}      # estimé
const PIEDS := Color("d8d5cc")
const ROUGE := Color("b3202c")
const NOIR := Color("202022")
const PLACE_BORNES := 4.9                         # m du milieu de la route
const VOIR_TEXTE := 180.0                        # m : plus loin, on ne lit plus les bornes

var reglages: ReglagesPiste

var _sommets := PackedVector3Array()
var _couleurs := PackedColorArray()


func construire(r: ReglagesPiste) -> void:
	reglages = r
	for ancien: Node in get_children():
		remove_child(ancien)
		ancien.queue_free()
	_goudron()
	_bas_cotes()
	_objets()
	var mur := barriere(reglages.largeur + reglages.bas_cote * 2.0)      # au bout du dégagement
	mur.position.z = -fin()
	add_child(mur)


func fin() -> float:
	return reglages.longueur + reglages.degagement


## La route en bandes : bord, ligne, voie avec deux traces de roues, ligne du milieu, et pareil de l'autre côté.
func _goudron() -> void:
	var demi := reglages.largeur / 2.0
	var ligne := demi - BORD - TRAIT
	var x: Array[float] = [-demi, -ligne - TRAIT, -ligne, -2.8, -2.1, -1.4, -0.7, -TRAIT / 2.0, TRAIT / 2.0, 0.7, 1.4, 2.1, 2.8, ligne, ligne + TRAIT, demi]
	var foncees := [4, 5, 10, 11]                          # les roues passent ici ; la couleur change en douceur autour
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 7
	var z := reglages.avant
	var trait_blanc := false
	while z > -fin():
		var suivant := maxf(z - PAS, -fin())
		var teinte := hasard.randf_range(0.95, 1.05)       # le goudron n'est jamais partout pareil
		for i in x.size() - 1:
			var c := [USE if i in foncees else GOUDRON, USE if i + 1 in foncees else GOUDRON]
			if i in [1, 13] or (i == 7 and trait_blanc):
				c = [BLANC, BLANC]
			var a := Color(c[0].r * teinte, c[0].g * teinte, c[0].b * teinte)
			var b := Color(c[1].r * teinte, c[1].g * teinte, c[1].b * teinte)
			_quadrilatere([Vector3(x[i], 0.02, z), Vector3(x[i], 0.02, suivant), Vector3(x[i + 1], 0.02, suivant), Vector3(x[i + 1], 0.02, z)], [a, a, b, b])
		trait_blanc = not trait_blanc
		z = suivant
	_bande(0.0, 0.4, BLANC)
	for rang in 2:                                          # le damier de l'arrivée
		for i in 14:
			var gauche := -demi + reglages.largeur * i / 14.0
			_rectangle(gauche, gauche + reglages.largeur / 14.0, -reglages.longueur - 0.5 * rang, -reglages.longueur - 0.5 * (rang + 1), 0.03,
					BLANC if (i + rang) % 2 else NOIR)
	var d := reglages.ecart_reperes
	while d < reglages.longueur:                            # un petit trait de chaque côté, à chaque borne
		for cote: float in [-1.0, 1.0]:
			_rectangle(minf(cote * ligne, cote * (ligne - 0.6)), maxf(cote * ligne, cote * (ligne - 0.6)), -d, -d - 0.2, 0.03, BLANC)
		d += reglages.ecart_reperes
	_dessiner(Materiaux.texture(TEXTURES, "goudron", 3.0, 0.95, 0.6))


func _bande(z: float, epaisseur: float, couleur: Color) -> void:
	_rectangle(-reglages.largeur / 2.0, reglages.largeur / 2.0, z, z - epaisseur, 0.03, couleur)


## Terre rouge au bord du goudron, qui se perd dans le sol. Le bord n'est pas droit.
func _bas_cotes() -> void:
	var demi := reglages.largeur / 2.0
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 11
	for cote: float in [-1.0, 1.0]:
		var z := reglages.avant
		var large := reglages.bas_cote
		while z > -fin():
			var suivant := maxf(z - 6.0, -fin())
			var large2 := reglages.bas_cote * hasard.randf_range(0.75, 1.25)
			var a := [Vector3(cote * demi, 0.015, z), Vector3(cote * demi, 0.015, suivant)]
			var b := [Vector3(cote * (demi + large * 0.6), 0.012, z), Vector3(cote * (demi + large2 * 0.6), 0.012, suivant)]
			var c := [Vector3(cote * (demi + large), 0.004, z), Vector3(cote * (demi + large2), 0.004, suivant)]
			_quadrilatere([a[0], a[1], b[1], b[0]], [TERRE, TERRE, TERRE, TERRE])
			_quadrilatere([b[0], b[1], c[1], c[0]], [TERRE, TERRE, SOL, SOL])
			large = large2
			z = suivant
	for nom: String in reglages.bandes:                      # dans le même dessin que la terre
		var ou: Vector2 = reglages.bandes[nom]
		_rectangle(-demi - reglages.large_bande, -demi, -ou.x, -ou.y, 0.03, BANDES[nom])
	_dessiner(Materiaux.texture(TEXTURES, "terre", 4.0, 1.0, 0.7))


## Bornes tous les 50 m et deux portiques. Un seul dessin pour les formes, plus les textes.
func _objets() -> void:
	var m := MaillageColore.new()
	var x := PLACE_BORNES
	var d := reglages.ecart_reperes
	while d < reglages.longueur:
		boite(m, Vector3(x, 0.55, -d), Vector3(0.08, 1.1, 0.08), PIEDS)
		boite(m, Vector3(x, 1.25, -d), Vector3(0.86, 0.5, 0.05), NOIR)
		_ecrire("%d" % int(d), Vector3(x, 1.25, -d + 0.035), 0.0034, VOIR_TEXTE)
		d += reglages.ecart_reperes
	for nom: String in reglages.bandes:                      # un panneau au début de chaque bande
		var lieu := Vector3(-reglages.largeur / 2.0 - reglages.large_bande - 0.6, 1.25, -float(reglages.bandes[nom].x))
		boite(m, lieu - Vector3(0.0, 0.7, 0.0), Vector3(0.08, 1.1, 0.08), PIEDS)
		boite(m, lieu, Vector3(1.3, 0.42, 0.05), NOIR)
		_ecrire(nom.to_upper(), lieu + Vector3(0.0, 0.0, 0.035), 0.0026, VOIR_TEXTE)
	_portique(m, 0.0, "DÉPART", NOIR)
	_portique(m, -reglages.longueur, "ARRIVÉE", ROUGE)
	var dessin := MeshInstance3D.new()
	dessin.mesh = m.maillage({"uni": Materiaux.sommets(0.8)})
	add_child(dessin)


func _portique(m: MaillageColore, z: float, texte: String, couleur: Color) -> void:
	var x := reglages.largeur / 2.0 + 0.8
	for cote: float in [-1.0, 1.0]:
		boite(m, Vector3(cote * x, 2.4, z), Vector3(0.16, 4.8, 0.16), PIEDS)
	boite(m, Vector3(0.0, 4.55, z), Vector3(x * 2.0, 0.9, 0.12), couleur)
	_ecrire(texte, Vector3(0.0, 4.55, z + 0.07), 0.0075, 0.0)


static func boite(m: MaillageColore, c: Vector3, t: Vector3, couleur: Color) -> void:
	m.prisme(PackedVector2Array([Vector2(c.x - t.x / 2, -c.z - t.z / 2), Vector2(c.x + t.x / 2, -c.z - t.z / 2),
			Vector2(c.x + t.x / 2, -c.z + t.z / 2), Vector2(c.x - t.x / 2, -c.z + t.z / 2)]), c.y - t.y / 2, c.y + t.y / 2, couleur, false)


func _ecrire(texte: String, lieu: Vector3, taille: float, loin: float) -> void:
	var l := Label3D.new()
	l.text = texte
	l.font_size = 96
	l.pixel_size = taille
	l.modulate = BLANC
	l.outline_size = 0
	l.double_sided = false
	l.visibility_range_end = loin
	l.position = lieu
	add_child(l)


## Un mur bas rouge et blanc qui arrête la moto. Sert aussi aux deux bouts de la vraie route.
static func barriere(large: float) -> Node3D:
	var tout := Node3D.new()
	var m := MaillageColore.new()
	for i in 13:
		boite(m, Vector3(-large / 2.0 + large * (i + 0.5) / 13.0, 0.45, 0.0), Vector3(large / 13.0, 0.9, 0.4), ROUGE if i % 2 else BLANC)
	var dessin := MeshInstance3D.new()
	dessin.mesh = m.maillage({"uni": Materiaux.sommets(0.8)})
	tout.add_child(dessin)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var bloc := BoxShape3D.new()
	bloc.size = Vector3(large, 3.0, 0.4)
	forme.shape = bloc
	corps.position = Vector3(0, 1.5, 0)
	corps.add_child(forme)
	tout.add_child(corps)
	return tout


func _rectangle(x1: float, x2: float, z1: float, z2: float, y: float, couleur: Color) -> void:
	_quadrilatere([Vector3(x1, y, z1), Vector3(x1, y, z2), Vector3(x2, y, z2), Vector3(x2, y, z1)], [couleur, couleur, couleur, couleur])


func _quadrilatere(p: Array, c: Array) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_sommets.append(p[i])
		_couleurs.append(c[i])


## Pose les formes en attente dans un seul dessin. L'image suit les mètres du sol.
func _dessiner(matiere: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in _sommets.size():
		st.set_color(_couleurs[i])
		st.set_uv(Vector2(_sommets[i].x, _sommets[i].z))
		st.add_vertex(_sommets[i])
	st.index()
	st.generate_tangents()
	var dessin := MeshInstance3D.new()
	dessin.mesh = st.commit()
	dessin.material_override = matiere
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dessin)
	_sommets.clear()
	_couleurs.clear()
