class_name DonneesRoute
extends RefCounted
## Contenu de route.json, prêt pour Godot. Le jeu ne lit jamais les données brutes.
##
## Dans le fichier : x = est, y = nord, z = hauteur (mètres).
## Dans Godot      : x = est, y = haut, z = SUD. Donc (x, y, z) devient Vector3(x, z, -y).

var points: Array[Vector3] = []
var largeurs: Array[float] = []
var revetement := ""                # celui du premier point
var source := ""
var reel: Array[bool] = []          # true = mesuré, false = inventé


static func charger(chemin: String) -> DonneesRoute:
	var ressource := load(chemin) as JSON
	assert(ressource != null, "route.json introuvable ou illisible : " + chemin)
	var contenu: Dictionary = ressource.data
	var r := DonneesRoute.new()
	for p: Dictionary in contenu["points"]:
		r.points.append(Vector3(p["x"], p["z"], -float(p["y"])))
		r.largeurs.append(p["largeur"])
		r.reel.append(p["reel"])
	r.revetement = contenu["points"][0]["revetement"]
	r.source = contenu["points"][0]["source"]
	return r


## Direction de la route au point i.
func tangente(i: int) -> Vector3:
	var a := points[maxi(i - 1, 0)]
	var b := points[mini(i + 1, points.size() - 1)]
	return (b - a).normalized()


## Vecteur horizontal vers la gauche de la route au point i.
func gauche(i: int) -> Vector3:
	return Vector3.UP.cross(tangente(i)).normalized()


## Point le plus proche. On cherche entre debut et fin (exclue) pour aller vite.
func plus_proche(position: Vector3, debut := 0, fin := -1) -> int:
	if fin < 0:
		fin = points.size()
	var meilleur := maxi(debut, 0)
	var d_min := INF
	for i in range(maxi(debut, 0), mini(fin, points.size())):
		var d := position.distance_squared_to(points[i])
		if d < d_min:
			d_min = d
			meilleur = i
	return meilleur
