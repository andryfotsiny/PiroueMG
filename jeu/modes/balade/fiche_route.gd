class_name FicheRoute
extends FicheResultats
## Le résultat des 5 km : chaque kilomètre, le total, et l'écart avec le record d'avant.


## « record » : celui d'avant cette course. Vide = il n'y en avait pas.
func montrer(toi: Dictionary, record: Dictionary, niveau: String) -> void:
	_vider()
	var nouveau := record.is_empty() or float(toi["temps"]) < float(record["temps"])
	_titre.text = ("NOUVEAU RECORD : " if nouveau else "RN7 : ") + ChronoRoute.ecrire(toi["temps"])
	_montage.text = "Niveau %s. Ton scooter : %s." % [niveau, _nommer(toi["pieces"])]
	_ligne(["", "TOI", "RECORD", "ÉCART"], StyleMenu.TEXTE_DOUX, 20)
	var mes_km := ChronoRoute.par_kilometre(toi["passages"])
	var ses_km := ChronoRoute.par_kilometre(record.get("passages", []))
	for i in mes_km.size():
		_comparer_temps("Kilomètre %d" % (i + 1), mes_km[i], ses_km[i] if i < ses_km.size() else -1.0)
	_comparer_temps("Total", toi["temps"], record.get("temps", -1.0))
	_comparer("Vitesse moyenne", toi["moyenne"], record.get("moyenne", -1.0), "%.1f km/h", true)
	_comparer("Vitesse max", toi["pointe"], record.get("pointe", -1.0), "%.0f km/h", true)
	_comparer("Chutes", toi["chutes"], record.get("chutes", -1.0), "%.0f", false)
	_note.text = "Premier temps à ce niveau : c'est ton record." if record.is_empty() else "%s : scooter %s." % ["Ancien record" if nouveau else "Record", _nommer(record["pieces"])]
	visible = true


func _nommer(pieces: Array) -> String:
	return "d'origine" if pieces.is_empty() else "avec " + _noms(pieces)


func _comparer_temps(nom: String, toi: float, record: float) -> void:
	var couleur := StyleMenu.TEXTE_DOUX
	var ecart := "—"
	if record >= 0.0:
		ecart = ChronoRoute.ecrire_ecart(toi - record)
		if absf(toi - record) >= 0.005:
			couleur = StyleMenu.ROUGE if toi > record else StyleMenu.VERT
	_ligne([nom, ChronoRoute.ecrire(toi), "—" if record < 0.0 else ChronoRoute.ecrire(record), ecart], StyleMenu.TEXTE, 25, couleur)
