class_name Ameliorations
## Les améliorations du garage, lues dans donnees/pieces.json, et leur effet sur les chiffres de la moto.
## Elles changent les réglages, jamais la vitesse directement : c'est la conduite qui calcule le résultat.

const FICHIER := "res://donnees/pieces.json"
const MODE_TEST := true                   # tout est ouvert et gratuit ; faux : les pièces s'ouvrent avec les kilomètres
const VITESSE_EN_FORCE := 2.75           # 1 % de vitesse en plus demande 2,75 % de force : l'air freine de plus en plus fort
const SERRAGE_MAX := 0.98                # le pilote reste toujours sous le blocage des roues

static var _donnees := {}


static func donnees() -> Dictionary:
	if _donnees.is_empty():
		_donnees = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	return _donnees


static func trouver(id: String) -> Dictionary:
	if Echappements.est_un(id):
		return Echappements.amelioration(id)
	for a: Dictionary in donnees()["ameliorations"]:
		if a["id"] == id:
			return a
	return {}


static func categorie(a: Dictionary) -> String:
	for p: Dictionary in donnees()["pieces"]:
		if p["id"] == a["piece"]:
			return p["categorie"]
	return ""


static func famille(id: String) -> String:
	return Echappements.CATEGORIE if Echappements.est_un(id) else categorie(trouver(id))


## Le nom sous lequel on compte les kilomètres. Un échappement reste le même quand on change ses options.
static func meme_piece(id: String) -> String:
	return Echappements.de_base(id) if Echappements.est_un(id) else id


## Le moteur monte plus haut, et la petite limite de vitesse de la cour ne compte plus.
static func sans_limiteur(montees: Array[String]) -> bool:
	return montees.any(func(id: String) -> bool: return trouver(id).get("sans_limiteur", false))


static func de_la_categorie(nom: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for a: Dictionary in donnees()["ameliorations"]:
		if categorie(a) == nom:
			liste.append(a)
	if nom == Echappements.CATEGORIE:
		liste.append_array(Echappements.tous())
	return liste


## Une seule amélioration par pièce : la nouvelle remplace l'ancienne. Les pièces demandées sont montées avec.
static func monter(montees: Array[String], id: String) -> Array[String]:
	var resultat := montees.duplicate()
	var a := trouver(id)
	for autre: String in montees:
		if trouver(autre).get("piece", "") == a["piece"]:
			resultat.erase(autre)
	if id == Echappements.ORIGINE:       # rien à ajouter : le pot d'origine est déjà sur le scooter
		return resultat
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


## Les réglages d'une ancienne version du jeu : le « Pot sport » est devenu un échappement, le reste d'inconnu s'en va.
static func nettoyer(montees: Array[String]) -> Array[String]:
	var resultat: Array[String] = []
	for id: String in montees:
		if id == "pot_sport":
			id = Echappements.ANCIEN_POT_SPORT
		if not trouver(id).is_empty():
			resultat.append(id)
	return resultat


## Ce qui empêche de monter la pièce, ou rien.
static func manque(montees: Array[String], id: String, metres: float) -> String:
	var a := trouver(id)
	if not MODE_TEST and metres < a["km"] * 1000.0:
		return "Il faut %d km roulés" % int(a["km"])
	for demandee: String in a["demande"]:
		if demandee not in montees:
			return "Monte d'abord : %s" % trouver(demandee)["nom"]
	return ""


## Une copie des réglages, avec l'effet de toutes les pièces montées.
static func appliquer(base: ReglagesMoto, montees: Array[String]) -> ReglagesMoto:
	var r := base.duplicate() as ReglagesMoto
	var total := {}
	var pot := ""
	for id: String in montees:
		if Echappements.est_un(id):
			pot = id
		else:
			_ajouter(total, trouver(id).get("effets", {}))
	r.cylindree += total.get("cylindree", 0.0)
	if pot != "":                        # en dernier : le bon calibre dépend de la cylindrée
		_ajouter(total, Echappements.effets(pot, r.cylindree))
	var part := func(nom: String) -> float: return 1.0 + total.get(nom, 0.0) / 100.0
	r.puissance *= part.call("puissance")
	r.couple_max *= part.call("puissance")
	r.force_en_bas *= part.call("bas")
	r.force_en_haut *= part.call("haut") * pow(part.call("vitesse"), VITESSE_EN_FORCE)
	r.poussee_max *= part.call("poussee")
	if not r.vitesse_bridee:             # rapport plus long, ou boîtier libre : le moteur coupe plus tard
		r.vitesse_max *= part.call("vitesse")
	r.gros_son = clampf(r.gros_son + total.get("gros", 0.0) / 100.0, 0.0, 1.0)
	r.bruit_db += total.get("bruit", 0.0)
	r.poids += total.get("poids", 0.0)
	r.adherence *= part.call("adherence")
	r.serrage = minf(r.serrage * part.call("freinage"), SERRAGE_MAX)
	r.prise_embrayage += total.get("depart", 0.0)
	r.inclinaison_max_deg += total.get("angle", 0.0)
	r.plongee *= part.call("plongee")
	r.tenue *= 1.0 - total.get("tenue", 0.0) / 100.0
	r.consommation *= part.call("conso")
	r.grave *= 1.0 - total.get("grave", 0.0) / 100.0
	return r


static func _ajouter(total: Dictionary, effets: Dictionary) -> void:
	for nom: String in effets:
		total[nom] = total.get(nom, 0.0) + effets[nom]


## L'ordre des pièces ne compte pas.
static func memes(a: Array[String], b: Array[String]) -> bool:
	return a.size() == b.size() and a.all(func(id: String) -> bool: return id in b)


## Les effets que les barres ne montrent pas, en mots.
static func autres_effets(a: Dictionary) -> String:
	var e: Dictionary = a["effets"]
	var mots: Array[String] = []
	if e.has("poids"):
		mots.append(("%.1f kg" % e["poids"]).replace(".", ","))
	if e.has("conso"):
		mots.append("essence +%d %%" % int(e["conso"]))
	if e.has("angle"):
		mots.append("penche de %d° en plus" % int(e["angle"]))
	if e.has("tenue"):
		mots.append("bosses : %d %% de mieux" % int(e["tenue"]))
	if e.has("plongee"):
		mots.append("plonge %d %% moins" % int(-e["plongee"]))
	if e.has("bas"):
		mots.append("force en bas %+d %%, en haut %+d %%" % [roundi(e["bas"]), roundi(e["haut"])])
	if e.has("bruit"):
		mots.append("bruit %+d dB" % roundi(e["bruit"]))
	if a.get("fragile", false):
		mots.append("fiabilité réduite (estimé)")
	return ", ".join(mots).replace("-", "−")
