class_name ChaleurTelephone
## La chaleur du téléphone, demandée à Android sans ajout. Ailleurs, ou sur un vieux téléphone (avant Android 10) : inconnue.

enum Etat { INCONNU = -1, NORMAL, LEGER, MOYEN, FORT }      # les nombres d'Android ; il y en a d'autres au-dessus

static var _energie: Object
static var _cherche := false


## Une lecture prend 0,6 à 0,9 ms sur le S22 : pas à chaque image.
static func lire() -> int:
	if not _cherche:
		_cherche = true
		_energie = _trouver()
	return int(_energie.call("getCurrentThermalStatus")) if _energie != null else Etat.INCONNU


static func _trouver() -> Object:
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	var contexte: Object = Engine.get_singleton("AndroidRuntime").call("getApplicationContext")
	var energie: Object = contexte.call("getSystemService", "power") if contexte != null else null
	return energie if energie != null and energie.call("has_java_method", "getCurrentThermalStatus") else null
