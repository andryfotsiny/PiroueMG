class_name Echappements
## Le catalogue d'échappements, lu dans donnees/pieces.json, et ce que chaque choix change au moteur.
## Un échappement choisi s'écrit en un seul mot, rangé avec les autres pièces montées :
## « pot:modèle:calibre:tuyau:matière:chicane ». Tous les effets sont des valeurs de jeu.

const CATEGORIE := "échappement"
const DEBUT := "pot:"
const ORIGINE := "pot:origine"
const ANCIEN_POT_SPORT := "pot:vorona_rond:28:long:inox:avec"
const INCONNU := "inconnu"


static func catalogue() -> Dictionary:
	return Ameliorations.donnees()["echappements"]


static func est_un(id: String) -> bool:
	return id.begins_with(DEBUT)


static func modele(id: String) -> Dictionary:
	var nom := id.get_slice(":", 1)
	for m: Dictionary in catalogue()["modeles"]:
		if m["id"] == nom:
			return m
	return catalogue()["origine"] if nom == "origine" else {}


## {"calibre": "28", "tuyau": "long", "matiere": "inox", "chicane": "avec"} ; vide pour le pot d'origine.
static func choix(id: String) -> Dictionary:
	var mots := id.split(":")
	return {} if mots.size() != 6 else {"calibre": mots[2], "tuyau": mots[3], "matiere": mots[4], "chicane": mots[5]}


## L'échappement monté, ou celui d'origine.
static func monte(pieces: Array[String]) -> String:
	for id: String in pieces:
		if est_un(id):
			return id
	return ORIGINE


## Le même échappement avec une option changée.
static func changer(id: String, option: String, valeur: String) -> String:
	var c := choix(id)
	c[option] = valeur
	return ":".join(["pot", modele(id)["id"], c["calibre"], c["tuyau"], c["matiere"], c["chicane"]])


## Le modèle tel qu'il sort du carton : c'est aussi le nom de sa carte.
static func de_base(id: String) -> String:
	var m := modele(id)
	return ORIGINE if m["id"] == "origine" else ":".join(["pot", m["id"], "28", "long", m["matieres"][0], "avec"])


static func tous() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [amelioration(ORIGINE)]
	for m: Dictionary in catalogue()["modeles"]:
		liste.append(amelioration(de_base(DEBUT + m["id"])))
	return liste


## Les valeurs possibles d'une option : valeur -> nom affiché.
static func valeurs(id: String, option: String) -> Dictionary:
	var noms := {}
	match option:
		"calibre":
			for c: Dictionary in catalogue()["calibres"]:
				noms[str(int(c["mm"]))] = str(int(c["mm"]))
		"tuyau":
			for t: String in catalogue()["tuyaux"]:
				noms[t] = catalogue()["tuyaux"][t]["nom"]
		"matiere":
			for m: String in modele(id)["matieres"]:
				noms[m] = catalogue()["matieres"][m]["nom"]
		"chicane":
			noms = {"avec": "Mise", "sans": "Retirée"}
	return noms


## Pourquoi ce choix est impossible, ou rien.
static func refus(id: String, option: String, valeur: String, montees: Array[String]) -> String:
	if option == "chicane" and valeur == "sans" and not modele(id)["chicane_amovible"]:
		return "La chicane de ce modèle est soudée : elle ne s'enlève pas."
	if option == "calibre":
		var demande := _demande(valeur)
		if demande != "" and demande not in montees:
			return "%s mm : trop gros pour ce moteur. Monte d'abord : %s." % [valeur, Ameliorations.trouver(demande)["nom"]]
	return ""


static func _demande(calibre: String) -> String:
	for c: Dictionary in catalogue()["calibres"]:
		if int(c["mm"]) == int(calibre):
			return c.get("demande", "")
	return ""


## Même forme que les autres améliorations. Vide si le modèle ou un choix n'existe pas (ou plus).
static func amelioration(id: String, cylindree := 149.0) -> Dictionary:
	var m := modele(id)
	if m.is_empty():
		return {}
	var c := choix(id)
	if id != ORIGINE:
		for option: String in ["calibre", "tuyau", "matiere", "chicane"]:
			if not valeurs(id, option).has(c.get(option, "")):
				return {}
	var demande := _demande(c.get("calibre", "0"))
	return {"id": id, "piece": "pot", "nom": ("%s %s" % [m["marque"], m["modele"]]).strip_edges(), "carte": m["modele"] if m["modele"] else m["marque"],
			"dessin": "pot_" + m["forme"], "marque": m["marque"], "etiquette": "Étiquette : %s.\nSource : %s." % [m["etiquette"], m["source"]],
			"fiche": m["fiche"], "km": m["km"], "demande": [demande] if demande else [],
			"effets": effets(id, cylindree)}


## Un tuyau plus gros que le bon calibre fait perdre au départ et gagner en haut. Le bon calibre grandit avec le moteur.
static func effets(id: String, cylindree: float) -> Dictionary:
	if id == ORIGINE:
		return {}
	var cat := catalogue()
	var m := modele(id)
	var c := choix(id)
	var regle: Dictionary = cat["par_mm"]
	var bon: float = cat["bon_calibre"]["mm"] * sqrt(cylindree / cat["bon_calibre"]["cylindree"])
	var ecart := float(c["calibre"]) - bon
	var e: Dictionary = (m["effets"] as Dictionary).duplicate()
	if ecart >= 0.0:
		e["bas"] = regle["trop_bas"] * ecart
		e["haut"] = regle["trop_haut"] * ecart + regle["trop_haut_carre"] * ecart * ecart
	else:
		e["bas"] = regle["manque_bas"] * -ecart
		e["haut"] = regle["manque_haut"] * -ecart
	e["grave"] += regle["grave"] * maxf(ecart, 0.0)
	e["gros"] += regle["gros"] * maxf(ecart, 0.0)
	e["poids"] += cat["matieres"][c["matiere"]]["poids"]
	var autres: Array[Dictionary] = [cat["tuyaux"][c["tuyau"]]["effets"]]
	if c["chicane"] == "sans":
		autres.append(cat["sans_chicane"])
	for plus: Dictionary in autres:
		for nom: String in plus:
			e[nom] = e.get(nom, 0.0) + plus[nom]
	return e


## La fiche : [nom, valeur, où la cote est prise]. Ce qu'on ne sait pas reste « inconnu ».
static func cotes(id: String) -> Array[Array]:
	var cat := catalogue()
	var m := modele(id)
	var lignes: Array[Array] = []
	if id == ORIGINE:
		lignes = [["Calibre", INCONNU, "le calcul prend 26 mm, estimé"], ["Collecteur", INCONNU, "à mesurer dehors, moteur froid"],
				["Silencieux", INCONNU, "à mesurer sans la patte"]]
	else:
		var c := choix(id)
		var dedans := float(c["calibre"])
		var dehors: float = dedans + 2.0 * cat["paroi_mm"]
		lignes = [["Calibre", "%d mm" % int(dedans), "dedans, côté moteur"], ["Collecteur", "%d mm" % int(dehors), "dehors, côté moteur"],
				["Longueur du collecteur", "%d mm" % int(cat["tuyaux"][c["tuyau"]]["mm"]), "le long du tuyau"],
				["Raccord", "%d mm" % int(dehors), "dedans, entrée du silencieux"],
				["Silencieux", "%d × %d mm" % m["silencieux"], "longueur × largeur, dehors"],
				["Sortie", "%d mm" % int(m["sortie"][0 if c["chicane"] == "avec" else 1]), "dedans, au bout"],
				["Forme et matière", "%s, %s" % [m["forme"], (cat["matieres"][c["matiere"]]["nom"] as String).to_lower()], "silencieux"]]
	lignes.append_array([["Bride et entraxe", INCONNU, "à mesurer sur ton moteur"], ["Patte de fixation", INCONNU, "à mesurer sur ton scooter"],
			["Prix", INCONNU, ""]])
	return lignes
