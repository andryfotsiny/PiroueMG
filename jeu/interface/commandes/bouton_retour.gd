class_name BoutonRetour
## Le bouton « retour » du téléphone. Android l'annonce deux fois pour un seul appui :
## on ne garde que la première annonce.

const DELAI_MS := 250

static var _dernier := -DELAI_MS


static func est_un_nouvel_appui() -> bool:
	var maintenant := Time.get_ticks_msec()
	var nouveau := maintenant - _dernier >= DELAI_MS
	_dernier = maintenant
	return nouveau
