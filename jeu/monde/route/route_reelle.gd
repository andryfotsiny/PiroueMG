class_name RouteReelle
extends RefCounted
## La RN7 en mètres : le milieu de la route, ses ponts et le relief autour. Lue dans donnees/route_rn7.json,
## préparé par outils/sources/preparer_route.py. Sait donner la hauteur du sol à n'importe quel endroit.

const FICHIER := "res://donnees/route_rn7.json"
const VOIE := 0.25                       # part de la largeur, à droite du milieu : on roule à droite
const BAS_COTE := 3.0                    # m de terre de chaque côté, estimé
const SOLS_DEHORS: Array[String] = ["herbe", "boue", "terre", "herbe", "terre"]      # herbe, rizière, culture, bois, village
const FICHIER_DECOR := "res://donnees/route_rn7_decor.json"
const FENETRE := 25                      # points regardés autour du dernier endroit connu


## Une grille de hauteurs. Lignes du sud vers le nord, colonnes de l'ouest vers l'est.
class Grille:
	var x0 := 0.0
	var y0 := 0.0
	var pas := 1.0
	var colonnes := 0
	var lignes := 0
	var hauteurs := PackedFloat32Array()
	var sols := PackedByteArray()        # 0 herbe, 1 rizière, 2 culture, 3 bois, 4 village ; vide = herbe partout

	func _init(d: Dictionary) -> void:
		x0 = d["x0"]
		y0 = d["y0"]
		pas = d["pas"]
		colonnes = int(d["colonnes"])
		lignes = int(d["lignes"])
		hauteurs = PackedFloat32Array(d["cm"])
		for i in hauteurs.size():
			hauteurs[i] *= 0.01
		sols = String(d.get("sols", "")).to_ascii_buffer()

	func noeud(c: int, l: int) -> float:
		return hauteurs[clampi(l, 0, lignes - 1) * colonnes + clampi(c, 0, colonnes - 1)]

	## Rizière, culture, bois, village : une couleur chacun, lue par relief.gdshader.
	func couleur(c: int, l: int) -> Color:
		var s := sols[l * colonnes + c] - 48 if not sols.is_empty() else 0
		return Color(float(s == 1), float(s == 2), float(s == 3), float(s == 4))

	func sorte(p: Vector3) -> int:
		var i := roundi((-p.z - y0) / pas) * colonnes + roundi((p.x - x0) / pas)
		return sols[i] - 48 if i >= 0 and i < sols.size() else 0

	func lieu(c: int, l: int) -> Vector3:
		return Vector3(x0 + c * pas, noeud(c, l), -(y0 + l * pas))

	func pente(c: int, l: int) -> Vector3:
		return Vector3(noeud(c - 1, l) - noeud(c + 1, l), pas * 2.0, noeud(c, l + 1) - noeud(c, l - 1)).normalized()

	## Exactement la surface dessinée : chaque case est coupée en deux triangles, du sud-ouest au nord-est.
	func hauteur(p: Vector3) -> float:
		var u := (p.x - x0) / pas
		var v := (-p.z - y0) / pas
		var c := floori(u)
		var l := floori(v)
		u -= c
		v -= l
		var a := noeud(c, l)
		var d := noeud(c + 1, l + 1)
		if u > v:
			var b := noeud(c + 1, l)
			return a + (b - a) * u + (d - b) * v
		var e := noeud(c, l + 1)
		return a + (d - e) * u + (e - a) * v


## Les chemins qui partent de la route. Rangés par cases : on ne regarde que ceux d'à côté.
class Chemins:
	const CASE := 20.0                   # m
	var liste: Array = []                # [début, fin] de chaque morceau, pour la carte
	var _cases := {}                     # case -> [début, fin, demi-largeur, sol]

	func _init(morceaux: Dictionary) -> void:
		for m: Dictionary in morceaux.values():
			var n: Array = m["chemins"]
			for i in range(0, n.size(), 10):
				var a := Vector2(n[i + 2], -float(n[i + 3]))
				var b := Vector2(n[i + 6], -float(n[i + 7]))
				var demi := float(n[i + 1]) / 2.0
				liste.append([a, b])
				var zone := Rect2(a, Vector2.ZERO).expand(b).grow(demi)
				for x in range(floori(zone.position.x / CASE), floori(zone.end.x / CASE) + 1):
					for z in range(floori(zone.position.y / CASE), floori(zone.end.y / CASE) + 1):
						var c := Vector2i(x, z)
						if not _cases.has(c):
							_cases[c] = []
						_cases[c].append([a, b, demi, "goudron" if n[i] > 0 else "terre"])

	## Vide = pas de chemin ici.
	func sol(p: Vector3) -> String:
		var q := Vector2(p.x, p.z)
		for s: Array in _cases.get(Vector2i(floori(q.x / CASE), floori(q.y / CASE)), []):
			if Geometry2D.get_closest_point_to_segment(q, s[0], s[1]).distance_to(q) <= s[2]:
				return s[3]
		return ""


var points: Array[Vector3] = []          # le milieu de la route, tous les `pas` mètres
var droites := PackedVector3Array()      # vers la droite, à plat, à chaque point
var pas := 3.0
var largeurs := PackedFloat32Array()     # du goudron, à chaque point : 6 m en campagne, 7 m dans les villages
var depart := 0
var arrivee := 0
var ponts: Array[Vector2i] = []          # premier et dernier point
var credit := ""
var relief: Grille
var chemins: Chemins
var horizon: Grille

var _dernier := -1


static func charger() -> RouteReelle:
	var d: Dictionary = (load(FICHIER) as JSON).data
	var r := RouteReelle.new()
	r.pas = d["pas"]
	r.depart = int(d["depart"])
	r.arrivee = int(d["arrivee"])
	r.credit = d["credit"]
	for p: Array in d["points"]:
		r.points.append(Vector3(p[0], p[2], -float(p[1])))
	for i in r.points.size():
		var v := r.points[mini(i + 1, r.points.size() - 1)] - r.points[maxi(i - 1, 0)]
		r.droites.append(Vector3(-v.z, 0.0, v.x).normalized())
	for p: Array in d["ponts"]:
		r.ponts.append(Vector2i(int(p[0]), int(p[1])))
	r._calculer_largeurs(d)
	r.relief = Grille.new(d["relief"])
	r.chemins = Chemins.new((load(FICHIER_DECOR) as JSON).data["morceaux"])
	r.horizon = Grille.new(d["horizon"])
	return r


## Un village est plus large. La route s'élargit doucement avant et se resserre après.
func _calculer_largeurs(d: Dictionary) -> void:
	largeurs.resize(points.size())
	for i in points.size():
		var part := 0.0
		for v: Array in d["villages"]:
			var dehors := maxf(maxf(float(v[0]) - i, i - float(v[1])), 0.0) * pas
			part = maxf(part, 1.0 - dehors / float(d["passage"]))
		largeurs[i] = lerpf(d["largeur"], d["largeur_village"], smoothstep(0.0, 1.0, part))


## Largeur du goudron à cet endroit.
func largeur(p: Vector3) -> float:
	var i := _plus_proche(p)
	return _largeur_apres(i, (p - points[i]).dot(_vers_avant(i)))


func _vers_avant(i: int) -> Vector3:
	return Vector3(droites[i].z, 0.0, -droites[i].x)


## `avance` : m après le point i (ou avant, si négatif).
func _largeur_apres(i: int, avance: float) -> float:
	var voisin := clampi(i + (1 if avance > 0.0 else -1), 0, points.size() - 1)
	return lerpf(largeurs[i], largeurs[voisin], clampf(absf(avance) / pas, 0.0, 1.0))


## La voie de droite, pour le départ, le pilote automatique et les kilomètres.
func voie() -> DonneesRoute:
	var v := DonneesRoute.new()
	v.source = "osm"
	v.revetement = "goudron"
	for i in points.size():
		v.points.append(points[i] + droites[i] * largeurs[i] * VOIE)
		v.largeurs.append(largeurs[i])
		v.reel.append(true)
	return v


func sur_un_pont(i: int) -> bool:
	for p: Vector2i in ponts:
		if i >= p.x and i <= p.y:
			return true
	return false


## Hauteur du sol : le goudron, puis la terre du bord qui descend un peu, puis le relief.
func hauteur(p: Vector3) -> float:
	var i := _plus_proche(p)
	var a := points[i]
	var ecart := p - a
	var avance := ecart.dot(_vers_avant(i))
	var bord := _largeur_apres(i, avance) / 2.0
	var cote := absf(ecart.dot(droites[i]))
	if cote > bord + BAS_COTE or absf(avance) > pas * 2.0:
		return relief.hauteur(p)
	var voisin := points[clampi(i + (1 if avance > 0.0 else -1), 0, points.size() - 1)]
	var route := lerpf(a.y, voisin.y, clampf(absf(avance) / pas, 0.0, 1.0))
	if cote <= bord:
		return route
	return lerpf(route, relief.hauteur(p), (cote - bord) / BAS_COTE)


## Le goudron, puis le bord en terre, puis le sol dessiné là : herbe, champ, rizière, ou chemin.
func sol(p: Vector3) -> Sol:
	var i := _plus_proche(p)
	var ecart := p - points[i]
	var cote := absf(ecart.dot(droites[i]))
	var bord := _largeur_apres(i, ecart.dot(_vers_avant(i))) / 2.0
	if cote < bord + 0.3:
		return Sol.entre("goudron", "terre", smoothstep(bord, bord + 0.3, cote))
	if cote < bord + BAS_COTE - 0.5:
		return Sol.de("terre")
	var chemin := chemins.sol(p)
	var dehors := chemin if chemin != "" else SOLS_DEHORS[relief.sorte(p)]
	return Sol.entre("terre", dehors, smoothstep(bord + BAS_COTE - 0.5, bord + BAS_COTE + 0.5, cote))


## Distance à plat jusqu'au milieu de la route.
func eloignement(p: Vector3) -> float:
	var v := p - points[_plus_proche(p)]
	return Vector2(v.x, v.z).length()


func _plus_proche(p: Vector3) -> int:
	var debut := 0
	var fin := points.size()
	if _dernier >= 0:
		debut = maxi(_dernier - FENETRE, 0)
		fin = mini(_dernier + FENETRE + 1, fin)
	var meilleur := _chercher(p, debut, fin)
	if _dernier >= 0 and (meilleur == debut or meilleur == fin - 1) or _dernier < 0:
		meilleur = _chercher(p, 0, points.size())          # la moto a été déplacée d'un coup
	_dernier = meilleur
	return meilleur


func _chercher(p: Vector3, debut: int, fin: int) -> int:
	var meilleur := debut
	var d_min := INF
	for i in range(debut, fin):
		var dx := points[i].x - p.x
		var dz := points[i].z - p.z
		var d := dx * dx + dz * dz
		if d < d_min:
			d_min = d
			meilleur = i
	return meilleur
