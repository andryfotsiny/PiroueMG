class_name Pilote
extends Node3D
## Le pilote : 1,68 m, casque, avec un squelette. Il réagit à ce que fait la moto, sans rien commander.
##
## Le corps vient de outils/blender/creer_pilote.py. Chaque geste a une force de 0 à 1 qui monte et descend en
## douceur : les gestes se mélangent sans à-coup. Les mains et les pieds sont tenus par membres.gd.
## Repère : celui du modèle du scooter (avant = -z, hauteur depuis le sol). Angles en degrés.

const MODELE := preload("res://moto/pilote/pilote.glb")
const REGLAGES := preload("res://moto/pilote/reglages_pilote.tres")
const DOIGTS := ["index", "middle", "ring", "pinky"]

# Bassin
const RECUL_BOULE := Vector3(0, -0.008, 0.055)
# Pieds
const CHEVILLE := 0.070                              # hauteur de la cheville au-dessus de la semelle
const PENCHE_BEQUILLE := 5.0                         # posé sur la béquille latérale
const PENCHE_ARRET := 2.5                            # le scooter penche un peu vers le pied posé
# Marche arrière : chaque pied pousse sur 25 cm, l'un après l'autre
const POUSSEE := 0.25
const LEVEE := 0.07
# Mains
const POIGNET_GAZ := 25.0                            # degrés, plein gaz
const RAPIDITE_POIGNET := 4.0                        # la main suit le gaz en douceur : un doigt qui tremble ne se voit pas
const DOIGTS_FERMES := [58.0, 72.0, 42.0]
const DOIGTS_LEVIER := [-28.0, 12.0, 20.0]            # deux doigts tendus vers le levier ...
const DOIGTS_FREIN := [-20.0, 32.0, 36.0]             # ... puis serrés

# Ce que fait la moto, écrit de l'extérieur
var vitesse := 0.0
var gaz := 0.0
var leviers := Vector2.ZERO                          # frein avant (main droite), frein arrière (main gauche)
var freine := 0.0                                    # m/s² que son corps subit
var accelere := 0.0
var recul := false
var boule := 0.0                                     # 0 assis, 1 couché derrière le guidon
var braquage := 0.0                                  # radians, + = gauche
var inclinaison := 0.0                               # radians, + = gauche
var bequille := 0.0                                  # 1 : le scooter repose sur sa béquille
var guidon := Transform3D.IDENTITY

var _fiche := MotoChoisie.fiche                      # où il s'assoit, pose ses pieds et tient le guidon
var _g := {"gaz": 0.0, "poignet": 0.0, "frein": 0.0, "arret": 1.0, "recul": 0.0, "virage": 0.0, "main_l": 0.0, "main_r": 0.0}
var _pieds: Array[float] = [1.0, 0.0]                # 0 sur le plancher, 1 au sol
var _pas := 0.0                                      # mètres reculés
var _temps := 0.0
var _vers_avant := Ressort.new(REGLAGES.ressort_freinage.x, REGLAGES.ressort_freinage.y)
var _vers_arriere := Ressort.new(REGLAGES.ressort_acceleration.x, REGLAGES.ressort_acceleration.y)
var _arrete := true
var _sk: Skeleton3D
var _membres := MembresPilote.new()
var _corps := CorpsChute.new()
var _releve: SeRelever                               # null = il ne se relève pas
var _assis: Node                                     # où il se rassoit après une chute
var _repos: Array[Basis] = []
var _mains := {}                                     # côté -> repère et doigts de la main


func _ready() -> void:
	var modele := MODELE.instantiate()
	add_child(modele)
	_sk = modele.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		_repos.append(_sk.get_bone_global_rest(i).basis)
	_membres.preparer(_sk)
	_sk.add_child(_membres)
	add_child(_corps)
	for c: String in ["_l", "_r"]:
		_mains[c] = _etudier_main(c)
	_process(0.0)


## Dans la vue guidon on est dans sa tête : on garde les bras et les jambes, et l'ombre du reste.
func vue_guidon(active: bool) -> void:
	for nom: String in ["Tete", "Buste"]:
		(_sk.get_node(nom) as MeshInstance3D).cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				if active else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


## Il lâche le scooter : son corps tombe tout seul, à partir de sa pose du moment. « ou » : le nœud qui le garde.
func lacher(ou: Node, hauteur: Callable, scooter: ScooterTombe, elan: Vector3, tourne: Vector3) -> void:
	if tombe():
		return
	_assis = get_parent()
	_membres.active = false
	_membres._process_modification_with_delta(0.0)       # garde les bras et les jambes là où ils sont
	set_process(false)
	reparent(ou)
	_corps.lancer(_sk, hauteur, scooter, elan, tourne)


func remonter() -> void:
	if not tombe():
		return
	_corps.arreter()
	if _releve != null:
		_releve = null
		_sk.reset_bone_poses()
	reparent(_assis, false)
	transform = Transform3D.IDENTITY
	_membres.active = true
	set_process(true)
	_process(0.0)


func tombe() -> bool:
	return _corps.actif() or _releve != null


## Il se relève là où il est. Faux s'il n'a pas la place : contre un mur, ou sous le scooter.
func se_relever(hauteur: Callable) -> bool:
	if not _corps.actif():
		return false
	var releve := SeRelever.new(_sk, _membres, _mains, _tourner)
	if not releve.preparer(_corps, hauteur):
		return false
	_corps.arreter()
	_releve = releve
	global_transform = releve.repere
	releve.avancer(0.0)
	return true


func se_releve() -> bool:
	return _releve != null


func avancer_releve(dt: float) -> void:
	_releve.avancer(dt)


func debout() -> bool:
	return _releve != null and _releve.fini()


## Où on voit son bassin, quand il est tombé.
func lieu() -> Vector3:
	return _corps.bassin() if _corps.actif() else _os("pelvis") if tombe() else global_position


func _os(nom: String) -> Vector3:
	if _releve != null:
		return _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone(nom)).origin
	return (_corps.morceaux[nom] as PhysicalBone3D).global_position


## Son bassin, son dos et son cou : la caméra vérifie qu'elle les voit.
func points() -> PackedVector3Array:
	var liste := PackedVector3Array()
	for nom: String in CorpsChute.TOUCHENT:
		liste.append(_os(nom))
	return liste


## Vrai quand il ne bouge plus.
func calme() -> bool:
	return _corps.calme()


func presque_calme() -> bool:
	return _corps.presque_calme()


func corps() -> CorpsChute:
	return _corps


## Radians : le scooter arrêté penche vers le pied posé.
func appui() -> float:
	return deg_to_rad(lerpf(PENCHE_ARRET * smoothstep(0.5, 1.0, _pieds[0]) * (1.0 - _g["recul"]), PENCHE_BEQUILLE, bequille))


func force(geste: String) -> float:
	return _g[geste]


## Distance entre une main ou un pied et sa place.
func ecart(membre: String) -> float:
	return _membres.ecart(membre)


func _process(dt: float) -> void:
	_temps += dt
	_arrete = absf(vitesse) < (0.7 if _arrete else 0.35)
	var pousse := recul and vitesse <= 0.05 or vitesse < -0.05
	_vers("gaz", gaz if vitesse > 0.3 else 0.0, 5.0, dt)
	_vers("poignet", gaz, RAPIDITE_POIGNET, dt)
	_vers("frein", clampf(leviers.x + 0.4 * leviers.y, 0.0, 1.0), 9.0, dt)
	_vers("main_r", 1.0 if leviers.x > 0.0 else 0.0, 9.0, dt)
	_vers("main_l", 1.0 if leviers.y > 0.0 else 0.0, 9.0, dt)
	_vers("arret", 1.0 if _arrete or pousse else 0.0, 4.0, dt)
	_vers("recul", 1.0 if pousse else 0.0, 4.5, dt)
	_vers("virage", clampf(inclinaison + braquage * 0.35, -0.7, 0.7), 5.0, dt)
	if pousse:
		_pas += absf(vitesse) * dt
	var roule := absf(vitesse) > 0.3
	_vers_avant.avancer(Ressort.effet(freine, REGLAGES.freinage) if roule else 0.0, dt)
	_vers_arriere.avancer(Ressort.effet(accelere, REGLAGES.acceleration) if roule else 0.0, dt)
	_poser_buste()
	_poser_pieds(dt, pousse)
	_poser_mains()


func _vers(geste: String, voulu: float, rapidite: float, dt: float) -> void:
	_g[geste] = lerpf(_g[geste], voulu, 1.0 - exp(-rapidite * dt))


static func _avant(degres: float) -> Basis:
	return Basis(Vector3.RIGHT, -deg_to_rad(degres))


func _poser_buste() -> void:
	var arret: float = _g["arret"]
	var arriere: float = _g["recul"]
	var virage: float = _g["virage"]
	var couche := 1.0 - 0.6 * boule                                  # couché derrière le guidon, il bouge moins
	var en_avant := _vers_avant.valeur * couche
	var en_arriere := _vers_arriere.valeur * couche
	var souffle := sin(_temps * TAU * 0.27)

	var bassin := _fiche.assis.lerp(_fiche.assis_arret, arret) + RECUL_BOULE * boule + Vector3(0, -REGLAGES.tasse * en_arriere, REGLAGES.glisse_arriere * en_arriere - REGLAGES.glisse_avant * en_avant)
	bassin.x += -0.045 * smoothstep(0.2, 1.0, _pieds[0]) * (1.0 - arriere)
	bassin.x += 0.035 * sin(_pas / POUSSEE * PI) * arriere           # il s'appuie sur le pied qui pousse
	var penche := Basis(Vector3.BACK, virage * 0.22)
	var i := _sk.find_bone("pelvis")
	var racine := _sk.get_bone_global_rest(0)
	_sk.set_bone_pose(i, racine.affine_inverse() * Transform3D(penche * _avant(-6.0 + 16.0 * boule) * _repos[i], bassin))

	# Le dos : total réparti sur trois os
	var avant := 21.0 - REGLAGES.penche_arriere_deg * en_arriere + REGLAGES.penche_avant_deg * en_avant + 44.0 * boule - 4.0 * arret + 0.5 * souffle
	# En reculant il se tourne vers la gauche, sauf si le guidon éloigne la poignée gauche : il suit alors le guidon.
	var loin := clampf(-braquage / 0.6, 0.0, 1.0) * arriere
	avant += 9.0 * loin
	var tourne := Basis(Vector3.UP, virage * 0.12 + deg_to_rad(11.0 * arriere - 24.0 * loin))
	for os_: String in ["spine_01", "spine_02", "spine_03"]:
		_tourner(os_, tourne * _avant(avant / 3.0))
	for c: String in ["_l", "_r"]:                                    # les épaules montent un peu en respirant
		var s := -1.0 if c == "_l" else 1.0
		_tourner("clavicle" + c, Basis(Vector3.BACK, s * deg_to_rad(0.9 * souffle + 1.0 - 4.0 * boule)))
	# La tête regarde la route : elle annule la pente du dos, et part vers la sortie du virage
	var redresse := -(avant - 6.0 + 16.0 * boule) + 4.0
	var regard := Basis(Vector3.UP, clampf(virage * 0.75 + braquage * 0.4, -0.7, 0.7) + deg_to_rad(68.0) * arriere)
	var droite := Basis(Vector3.BACK, -virage * 0.45)
	_tourner("neck_01", Basis.IDENTITY.slerp(regard * droite, 0.45) * _avant(redresse * 0.5))
	_tourner("head", Basis.IDENTITY.slerp(regard * droite, 0.55) * _avant(redresse * 0.5))


## Tourne un os par rapport à son parent. La rotation est donnée dans les axes du scooter.
func _tourner(nom: String, rotation_: Basis) -> void:
	var i := _sk.find_bone(nom)
	var parent := _repos[_sk.get_bone_parent(i)]
	_sk.set_bone_pose_rotation(i, (parent.inverse() * rotation_ * _repos[i]).get_rotation_quaternion())


func _poser_pieds(dt: float, pousse: bool) -> void:
	for k in 2:
		var c: String = ["_l", "_r"][k]
		var s := -1.0 if k == 0 else 1.0
		# À l'arrêt un seul pied descend, le gauche. En marche arrière, les deux.
		var au_sol := pousse or (_arrete and k == 0)
		_pieds[k] = move_toward(_pieds[k], 1.0 if au_sol else 0.0, dt / 0.55)
		var p := _pieds[k]
		# D'abord sur le côté, puis vers le bas : le pied contourne le plancher.
		var cote := smoothstep(0.0, 0.6, p)
		var bas := smoothstep(0.3, 1.0, p)
		var lieu := Vector3(lerpf(_fiche.pied_plancher.x, _fiche.pied_sol.x, cote), lerpf(_fiche.pied_plancher.y, _fiche.pied_sol.y, bas) + 0.03 * sin(p * PI),
				lerpf(_fiche.pied_plancher.z, _fiche.pied_sol.z, cote))
		if k == 0:                                                       # il laisse la place à la béquille
			lieu += Vector3(0.03, 0.0, 0.08) * bequille * bas
		var pointe := 0.0
		if _g["recul"] > 0.01:
			var phase := fposmod(_pas / (2.0 * POUSSEE) + 0.5 * k, 1.0)
			var u := fmod(phase * 2.0, 1.0)
			var pose := phase < 0.5                                       # ce pied pousse, l'autre revient
			var z := lerpf(POUSSEE / 2.0, -POUSSEE / 2.0, u if pose else 1.0 - u) + 0.02
			lieu.z = lerpf(lieu.z, z, _g["recul"] * bas)
			lieu.y += 0.0 if pose else LEVEE * sin(u * PI) * _g["recul"] * bas
			pointe = 0.0 if pose else 14.0 * sin(u * PI) * _g["recul"]
		lieu.x *= s
		lieu.y -= lieu.x * tan(inclinaison + appui()) * bas                # le sol, vu du scooter penché
		var m: MembresPilote.Membre = _membres.membres["jambe" + c]
		m.cible = lieu
		m.tour = Basis(Vector3.UP, -s * deg_to_rad(4.0 + 10.0 * cote)) * _avant(pointe)
		m.pli = Vector3(s * lerpf(lerpf(0.20, 0.13, boule), 0.42, cote), 1.1, -0.9)


## Repère de la main au repos : sens des doigts, côté du pouce, et place des articulations.
func _etudier_main(c: String) -> Dictionary:
	var ou := func(nom: String) -> Vector3: return _sk.get_bone_global_rest(_sk.find_bone(nom + c)).origin
	var doigts: Vector3 = (ou.call("middle_01") - ou.call("hand")).normalized()
	var pouce: Vector3 = (ou.call("index_01") - ou.call("pinky_01")).slide(doigts).normalized()
	var paume := doigts.cross(pouce) * (1.0 if c == "_l" else -1.0)
	return {"repere": Basis(doigts, pouce, doigts.cross(pouce)), "paume": paume, "ferme": doigts.cross(paume).normalized(),
		"pouce": pouce.cross(paume).normalized(), "longueur": (ou.call("hand") as Vector3).distance_to(ou.call("middle_01"))}


func _poser_mains() -> void:
	for c: String in ["_l", "_r"]:
		var s := -1.0 if c == "_l" else 1.0
		var main: Dictionary = _mains[c]
		var serre: float = _g["main" + c]
		var tourne := guidon.basis
		if s > 0.0:                                                     # la poignée de gaz tourne avec le poignet
			tourne = tourne * Basis(Vector3.RIGHT, deg_to_rad(POIGNET_GAZ) * _g["poignet"])
		var doigts := Vector3(0, -0.30, -0.95).normalized()
		var pouce := Vector3(-s, 0, 0)
		var voulu := tourne * Basis(doigts, pouce, doigts.cross(pouce))
		var rotation_: Basis = voulu * (main["repere"] as Basis).transposed()
		var m: MembresPilote.Membre = _membres.membres["bras" + c]
		m.tour = rotation_
		m.cible = (guidon * Vector3(s * _fiche.prise.x, _fiche.prise.y, _fiche.prise.z)
				- voulu.x * main["longueur"] * 0.80 - rotation_ * (main["paume"] as Vector3) * 0.034)
		m.pli = Vector3(s * lerpf(0.62, 0.36, boule), lerpf(0.90, 0.72, boule), 0.20)
		for d: String in DOIGTS:
			for j in 3:
				var angle: float = DOIGTS_FERMES[j]
				if d == "index" or d == "middle":                       # deux doigts sur le levier
					var levier := lerpf(DOIGTS_LEVIER[j], DOIGTS_FREIN[j], smoothstep(0.5, 1.0, serre))
					angle = lerpf(angle, levier, smoothstep(0.0, 0.5, serre))
				_tourner("%s_0%d%s" % [d, j + 1, c], Basis(main["ferme"], deg_to_rad(angle)))
		for j in 3:
			_tourner("thumb_0%d%s" % [j + 1, c], Basis(main["pouce"], deg_to_rad([30.0, 25.0, 25.0][j])))
