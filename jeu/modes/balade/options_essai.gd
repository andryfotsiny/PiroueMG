class_name OptionsEssai
extends Node
## Les options de test d'un mode, données au lancement (godot --path jeu res://modes/balade/balade.tscn -- ...) :
##   --demo               pilote automatique
##   --capture=fichier    enregistre une image puis quitte
##   --vue=guidon         commence dans la vue guidon
##   --apres=secondes     délai avant la capture (6 par défaut)
##   --pose=x,y,h,...     place la caméra comme le téléphone dans la vidéo (position, visée, haut :
##                        9 nombres dans le repère du JSON), sans moto ni interface
##                        Pour une photo avec le scooter : ajouter x, y, direction x, y, angle vertical

const CHAMP_VIDEO := 44.8          # angle vertical de la vidéo, en degrés

var _jeu: Balade
var _temps := 0.0
var _capture := ""
var _apres := 6.0


func _init(jeu: Balade) -> void:
	_jeu = jeu


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			_jeu.pilote = PiloteAuto.new()
		elif a == "--vue=guidon":
			_jeu.vue.changer()
		elif a.begins_with("--capture="):
			_capture = a.trim_prefix("--capture=")
		elif a.begins_with("--apres="):
			_apres = a.trim_prefix("--apres=").to_float()
		elif a.begins_with("--pose="):
			_placer_comme_la_video(a.trim_prefix("--pose=").split_floats(","))


func _placer_comme_la_video(n: PackedFloat64Array) -> void:
	_jeu.camera_fixe = true
	var moto := _jeu.moto
	var camera := _jeu.camera
	moto.visible = n.size() >= 14
	if moto.visible:
		moto.position = MaillageColore.vers_godot(n[9], n[10], 0.0)
		moto.cap = atan2(-n[11], n[12])
		moto.rotation.y = moto.cap
		moto.reset_physics_interpolation()
	_jeu.compteur.visible = false
	camera.fov = n[13] if n.size() >= 14 else CHAMP_VIDEO
	camera.position = MaillageColore.vers_godot(n[0], n[1], n[2])
	camera.look_at(camera.position + MaillageColore.vers_godot(n[3], n[4], n[5]),
			MaillageColore.vers_godot(n[6], n[7], n[8]))


func _process(dt: float) -> void:
	_temps += dt
	if _capture == "" or _temps < _apres:
		return
	var fichier := _capture
	_capture = ""
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(fichier)
	get_tree().quit()
