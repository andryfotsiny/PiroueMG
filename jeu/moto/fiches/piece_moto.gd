class_name PieceMoto
extends Resource
## Une pièce de la moto : son nom dans le fichier 3D, où elle tient, et le coup qui l'arrache.

@export var chemin := ""                 ## sa place dans le fichier 3D, ex. « Direction/Phare »
@export var lot := ""                    ## le gros morceau du fichier 3D qui la contient déjà. Vide = toujours dessinée seule
@export var attache := Vector3.ZERO      ## m, dans le repère du fichier 3D : là où elle tient (estimé)
@export var seuil := 0.0                 ## m/s : un coup plus fort la détache (estimé). 0 = elle ne part jamais
@export var masse := 0.4                 ## kg (estimé)
@export var porte: Array[String] = []     ## les pièces fixées dessus : elles partent avec elle
@export var se_raye := false             ## elle peut frotter le sol
@export var lampe := false               ## elle porte une lampe
