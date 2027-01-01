class_name FicheMoto
extends Resource
## Tout ce qui change d'une moto à l'autre. Une moto = une fiche + un fichier 3D avec les mêmes noms de pièces.
## Repère : x à droite, y en haut, avant = -z. « 3D » : repère du fichier 3D. « moto » : zéro au sol, au milieu des roues.

@export var nom := ""
@export var modele: PackedScene
@export var cotes := Vector3.ZERO                ## m : largeur, hauteur, longueur (manuel)

@export_group("Conduite")
@export var route: ReglagesMoto                  ## masse, courbe du moteur, pneus, freins
@export var cour: ReglagesMoto                   ## les mêmes, à petite vitesse
@export var forme := Vector2(0.32, 1.85)         ## m : rayon et longueur de la forme qui touche les murs

@export_group("Son du moteur")
@export var tours_boucles: Array[float] = []     ## tours par minute de chaque boucle
@export var boucles: Array[AudioStreamWAV] = []

@export_group("Roues, fourche, moteur (3D)")
@export var rayon_avant := 0.23
@export var rayon_arriere := 0.24
@export var z_avant := -0.63
@export var z_arriere := 0.63
@export var axe_direction := Vector3.UP          ## le guidon tourne autour
@export var pivot_moteur := Vector3.ZERO
@export var amortisseur_bas := Vector3.ZERO
@export var amortisseur_haut := Vector3.ZERO

@export_group("Béquille")
@export var bequille_pliee := Vector3.BACK
@export var bequille_posee := Vector3.DOWN
@export var bequille_frotte := Vector3.ZERO      ## moto : là où elle touche la route en virage (estimé)

@export_group("Pilote (3D)")
@export var assis := Vector3.ZERO                ## son bassin
@export var assis_arret := Vector3.ZERO          ## il avance sur la selle pour toucher le sol
@export var pied_plancher := Vector3.ZERO        ## sa cheville
@export var pied_sol := Vector3.ZERO
@export var prise := Vector3.ZERO                ## milieu de la poignée, depuis le guidon

@export_group("Chute (moto)")
@export var milieu := Vector3.ZERO               ## centre de gravité sans le pilote (estimé)
@export var blocs: Array[AABB] = []              ## formes simples qui touchent le sol et les murs
@export var bloc_guidon := 0                     ## la place du guidon dans cette liste
@export var retro := Vector3.ZERO                ## milieu du rétroviseur droit ; le gauche est en face
@export var demi_retro := Vector3.ZERO
@export var roue_avant := Vector3.ZERO
@export var roue_arriere := Vector3.ZERO
@export var taille_roue := Vector2.ZERO          ## rayon, largeur : étroite, il ne tient pas debout seul
@export var demi_boite := Vector3.ZERO           ## demi-largeur, hauteur, demi-longueur

@export_group("Pièces")
@export var pieces: Array[PieceMoto] = []
@export var lot_entier := ""                     ## toute la carrosserie en un seul morceau
@export var parts_entier: Array[String] = []     ## les lots qui le remplacent quand une de ses pièces casse


## De combien le fichier 3D est reculé, pour que le zéro soit au milieu des roues.
func decalage() -> float:
	return -(z_avant + z_arriere) / 2.0


## La pièce de ce nom, ou rien.
func piece(chemin: String) -> PieceMoto:
	for p in pieces:
		if p.chemin == chemin:
			return p
	return null
