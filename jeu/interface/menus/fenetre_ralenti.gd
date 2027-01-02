class_name FenetreRalenti
extends FenetreQuestion
## Le téléphone chauffe ou le jeu ralentit : un seul « Oui » baisse d'un cran la résolution et les détails. « Non » ne change rien.

signal accepte


func _init() -> void:
	super("")
	ajouter_bouton("Oui", accepte.emit, true)
	ajouter_bouton("Non")


func ouvrir(chaud: bool, lent: bool) -> void:
	var r := ReglagesJoueur.actuels()
	_titre.text = "LE TÉLÉPHONE CHAUFFE" if chaud else "LE JEU RALENTIT"
	var lignes: Array[String] = ["Le téléphone chauffe et le jeu ralentit. On baisse les graphismes ?" if chaud and lent else "On baisse les graphismes pour le soulager ?"]
	if r.peut_baisser_resolution():
		lignes.append("Résolution : %s vers %s." % [ReglagesJoueur.NOMS_RESOLUTION[r.resolution], ReglagesJoueur.NOMS_RESOLUTION[r.resolution - 1]])
	if r.peut_baisser_details():
		lignes.append("Détails : %s vers %s." % [ReglagesJoueur.NOMS_DETAILS[r.details], ReglagesJoueur.NOMS_DETAILS[r.details - 1]])
	lignes.append("Tu peux remonter quand tu veux : Réglages, « Graphismes ».")
	montrer("\n".join(lignes))
