class_name FenetreChutes
extends FenetreQuestion
## Après plusieurs chutes : propose le niveau Débutant.

signal debutant


func _init() -> void:
	super("TU TOMBES SOUVENT")
	ajouter_bouton("Passer en Débutant", debutant.emit, true)
	ajouter_bouton("Rester en Réaliste")


func ouvrir(chutes: int) -> void:
	montrer(("%d chutes en peu de temps. En Débutant, le scooter glisse mais ne tombe pas : c'est bien pour apprendre.\n"
			+ "Tu peux changer quand tu veux : Réglages, « Conduite ».") % chutes)
