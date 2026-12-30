class_name ReglagesPiste
extends Resource
## Les mesures de la piste d'essai, en mètres. Valeurs demandées par Michel, pas le relevé d'une vraie route.

@export var longueur := 500.0            ## du départ à l'arrivée (300 ou 500)
@export var degagement := 100.0          ## après l'arrivée, pour freiner
@export var avant := 20.0                ## goudron derrière la ligne de départ
@export var largeur := 7.0               ## goudron
@export var bas_cote := 3.0              ## terre de chaque côté
@export var ecart_reperes := 50.0        ## une borne tous les ...
