class_name ReglagesPiste
extends Resource
## Les mesures de la piste d'essai, en mètres. Valeurs demandées par Michel, pas le relevé d'une vraie route.

@export var longueur := 500.0            ## du départ à l'arrivée (300 ou 500)
@export var degagement := 100.0          ## après l'arrivée, pour freiner
@export var avant := 20.0                ## goudron derrière la ligne de départ
@export var largeur := 7.0               ## goudron
@export var bas_cote := 3.0              ## terre de chaque côté
@export var ecart_reperes := 50.0        ## une borne tous les ...
## À gauche du goudron, pour essayer d'autres sols : début et fin, en m après le départ
@export var bandes: Dictionary[String, Vector2] = {"gravier": Vector2(40, 140), "sable": Vector2(180, 280)}
@export var large_bande := 2.8           ## juste à côté du goudron


func sol(lieu: Vector3) -> Sol:
	var bord := largeur / 2.0
	var cote := absf(lieu.x)
	if cote <= bord:
		return Sol.de("goudron")
	if lieu.x < 0.0 and cote <= bord + large_bande:
		for nom: String in bandes:
			if -lieu.z >= bandes[nom].x and -lieu.z <= bandes[nom].y:
				return Sol.entre("goudron", nom, (cote - bord) / 0.3)
	return Sol.entre("terre", "herbe", cote - bord - bas_cote + 0.5)
