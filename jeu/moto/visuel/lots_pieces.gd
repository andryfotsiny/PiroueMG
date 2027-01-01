class_name LotsPieces
extends RefCounted
## Dessiner 40 pièces une par une coûte cher au téléphone. Tant que rien n'est cassé, le scooter est dessiné en gros morceaux
## (les « lots », faits dans Blender). Quand une pièce part, seul son lot est remplacé par ses vraies pièces.

var _fiche: FicheMoto
var _lots := {}                          # nom -> le gros morceau
var _pieces := {}                        # nom -> ses pièces


## À appeler quand les lampes ont leurs matières : les lots prennent les mêmes.
func installer(fiche: FicheMoto, modele: Node3D) -> void:
	_fiche = fiche
	for p in fiche.pieces:
		if p.lot == "":
			continue
		for nom: String in [p.lot, fiche.lot_entier] if p.lot in fiche.parts_entier else [p.lot]:
			if not _lots.has(nom):
				_lots[nom] = modele.get_node(nom)
				_pieces[nom] = []
			_pieces[nom].append(modele.get_node(p.chemin))
	for nom: String in _lots:
		_prendre_matieres(_lots[nom], _pieces[nom])
	regrouper()


func _prendre_matieres(lot: MeshInstance3D, pieces: Array) -> void:
	var matieres := {}
	for p: MeshInstance3D in pieces:
		for i in p.mesh.get_surface_count():
			matieres[p.mesh.surface_get_material(i).resource_name] = p.get_active_material(i)
	for i in lot.mesh.get_surface_count():
		lot.set_surface_override_material(i, matieres[lot.mesh.surface_get_material(i).resource_name])


## Scooter entier.
func regrouper() -> void:
	for nom: String in _lots:
		_montrer(_lots[nom], nom not in _fiche.parts_entier)
		for p: MeshInstance3D in _pieces[nom]:
			_montrer(p, false)


## Cette pièce va partir : elle et ses voisines sont de nouveau dessinées une par une.
func separer(lot: String) -> void:
	if lot == "" or not _visible(_lots[lot]) and not (lot in _fiche.parts_entier and _visible(_lots[_fiche.lot_entier])):
		return
	if lot in _fiche.parts_entier and _visible(_lots[_fiche.lot_entier]):
		_montrer(_lots[_fiche.lot_entier], false)
		for part in _fiche.parts_entier:
			_montrer(_lots[part], true)
	_montrer(_lots[lot], false)
	for p: MeshInstance3D in _pieces[lot]:
		_montrer(p, true)


## On ne touche pas à « visible » : une pièce cachée ici garde ses lueurs et ses rayures, et peut toujours être touchée.
func _montrer(dessin: MeshInstance3D, oui: bool) -> void:
	dessin.layers = RefletsCour.SCOOTER if oui else 0
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _visible(dessin: MeshInstance3D) -> bool:
	return dessin.layers != 0
