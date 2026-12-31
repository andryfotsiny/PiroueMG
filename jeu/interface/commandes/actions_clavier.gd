class_name ActionsClavier
## Touches du clavier, pour essayer le jeu sur le PC.

const TOUCHES := {
	"gauche": [KEY_A, KEY_LEFT, KEY_Q],
	"droite": [KEY_D, KEY_RIGHT],
	"gaz": [KEY_W, KEY_UP, KEY_Z],
	"frein_arriere": [KEY_S, KEY_DOWN, KEY_X],
	"frein_avant": [KEY_SPACE, KEY_N],
	"recul": [KEY_R],
	"vue": [KEY_V],
	"libre": [KEY_C],
	"cligno_gauche": [KEY_J],
	"cligno_droit": [KEY_L],
	"moteur": [KEY_E],
	"feux": [KEY_F],
	"phare": [KEY_G],
	"klaxon": [KEY_H],
	"boule": [KEY_B],
	"relever": [KEY_ENTER, KEY_KP_ENTER],
	"pause": [KEY_P, KEY_ESCAPE],
}


static func installer() -> void:
	for action: String in TOUCHES:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for touche: Key in TOUCHES[action]:
			var e := InputEventKey.new()
			e.physical_keycode = touche
			InputMap.action_add_event(action, e)


## Vrai si c'est le clavier qui tourne, pas un doigt.
static func tourne() -> bool:
	return (TOUCHES["gauche"] + TOUCHES["droite"]).any(func(touche: Key) -> bool: return Input.is_physical_key_pressed(touche))
