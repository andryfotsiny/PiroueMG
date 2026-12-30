class_name Ameliorations
## Les améliorations du garage, lues dans donnees/pieces.json, et leur effet sur les chiffres de la moto.
## Elles changent les réglages, jamais la vitesse directement : c'est la conduite qui calcule le résultat.

const FICHIER := "res://donnees/pieces.json"
const SERRAGE_MAX := 0.98                # le pilote reste toujours sous le blocage des roues

static var _donnees := {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		_donnees = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	return _donnees


static func trouver(id: String) -> Dictionary:
	for a: Dictionary in donnees()["ameliorations"]:
		if a["id"] == id:
			return a
	return {}


static func categorie(a: Dictionary) -> String:
	for p: Dictionary in donnees()["pieces"]:
		if p["id"] == a["piece"]:
			return p["categorie"]
	return ""


static func de_la_categorie(nom: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for a: Dictionary in donnees()["ameliorations"]:
		if categorie(a) == nom:
			liste.append(a)
	return liste


## Une seule amélioration par pièce : la nouvelle remplace l'ancienne. Les pièces demandées sont montées avec.
static func monter(montees: Array[String], id: String) -> Array[String]:
	var resultat := montees.duplicate()
	var a := trouver(id)
	for autre: String in montees:
		if trouver(autre).get("piece", "") == a["piece"]:
			resultat.erase(autre)
	for demandee: String in a["demande"]:
		if demandee not in resultat:
			resultat = monter(resultat, demandee)
	resultat.append(id)
	return resultat


## Enlève aussi ce qui avait besoin de cette pièce.
static func enlever(montees: Array[String], id: String) -> Array[String]:
	var resultat := montees.duplicate()
	resultat.erase(id)
	for autre: String in montees:
		if id in trouver(autre).get("demande", []):
			resultat = enlever(resultat, autre)
	return resultat


## Ce qui empêche de monter la pièce, ou rien.
static func manque(montees: Array[String], id: String, metres: float) -> String:
	var a := trouver(id)
	if metres < a["km"] * 1000.0:
		return "Il faut %d km roulés" % int(a["km"])
	for demandee: String in a["demande"]:
		if demandee not in montees:
			return "Monte d'abord : %s" % trouver(demandee)["nom"]
	return ""


## Une copie des réglages, avec l'effet de toutes les pièces montées.
static func appliquer(base: ReglagesMoto, montees: Array[String]) -> ReglagesMoto:
	var r := base.duplicate() as ReglagesMoto
	var total := {}
	for id: String in montees:
		var effets: Dictionary = trouver(id).get("effets", {})
		for nom: String in effets:
			total[nom] = total.get(nom, 0.0) + effets[nom]
	var part := func(nom: String) -> float: return 1.0 + total.get(nom, 0.0) / 100.0
	r.puissance *= part.call("puissance")
	r.poussee_max *= part.call("poussee")
	if not r.vitesse_bridee:             # l'air freine de plus en plus fort : la pointe suit la racine cubique de la puissance
		r.vitesse_max *= pow(part.call("puissance"), 1.0 / 3.0) * part.call("vitesse")
	r.cylindree += total.get("cylindree", 0.0)
	r.poids += total.get("poids", 0.0)
	r.adherence *= part.call("adherence")
	r.serrage = minf(r.serrage * part.call("freinage"), SERRAGE_MAX)
	r.prise_embrayage += total.get("depart", 0.0)
	r.inclinaison_max_deg += total.get("angle", 0.0)
	r.plongee *= part.call("plongee")
	r.consommation *= part.call("conso")
	r.grave *= 1.0 - total.get("grave", 0.0) / 100.0
	return r


## Les effets que les barres ne montrent pas, en mots.
static func autres_effets(a: Dictionary) -> String:
	var e: Dictionary = a["effets"]
	var mots: Array[String] = []
	if e.has("poids"):
		mots.append(("%.1f kg" % e["poids"]).replace(".", ",").replace("-", "−"))
	if e.has("conso"):
		mots.append("essence +%d %%" % int(e["conso"]))
	if e.has("angle"):
		mots.append("penche de %d° en plus" % int(e["angle"]))
	if e.has("plongee"):
		mots.append("plonge %d %% moins" % int(-e["plongee"]))
	return ", ".join(mots)
