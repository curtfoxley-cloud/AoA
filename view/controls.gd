class_name Controls
extends RefCounted
## Input actions and button prompts.
## Every pad binding uses device -1, "any device". On a Steam Deck the built-in
## pad is not always device 0, so a fixed device number would lose input there.

enum Kind { PAD, KEYS, TOUCH }

const PAD := {
	"act": JOY_BUTTON_A, "back": JOY_BUTTON_B, "charge": JOY_BUTTON_X, "pause": JOY_BUTTON_Y,
	"prev_unit": JOY_BUTTON_LEFT_SHOULDER, "next_unit": JOY_BUTTON_RIGHT_SHOULDER,
	"form_1": JOY_BUTTON_DPAD_UP, "form_2": JOY_BUTTON_DPAD_DOWN,
	"form_3": JOY_BUTTON_DPAD_RIGHT, "form_4": JOY_BUTTON_DPAD_LEFT,
	"menu": JOY_BUTTON_START, "select_all": JOY_BUTTON_BACK, "find": JOY_BUTTON_RIGHT_STICK, "plays": JOY_BUTTON_LEFT_STICK,
}
const KEYS := {
	"act": KEY_ENTER, "back": KEY_BACKSPACE, "charge": KEY_C, "pause": KEY_SPACE,
	"prev_unit": KEY_Z, "next_unit": KEY_X,
	"form_1": KEY_1, "form_2": KEY_2, "form_3": KEY_3, "form_4": KEY_4,
	"menu": KEY_ESCAPE, "select_all": KEY_TAB, "find": KEY_F, "plays": KEY_B,
	"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
	"turn_left": KEY_Q, "turn_right": KEY_E, "zoom_in": KEY_R, "zoom_out": KEY_V,
	"add": KEY_SHIFT, "fast": KEY_G, "hold_fire": KEY_H, "advise": KEY_J, "cry": KEY_T,
}
const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
	"turn_left": [JOY_AXIS_RIGHT_X, -1.0], "turn_right": [JOY_AXIS_RIGHT_X, 1.0],
	"zoom_in": [JOY_AXIS_RIGHT_Y, -1.0], "zoom_out": [JOY_AXIS_RIGHT_Y, 1.0],
	"add": [JOY_AXIS_TRIGGER_LEFT, 1.0], "fast": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}
const PROMPT := {
	"act": ["A", "Enter"], "back": ["B", "Bksp"], "charge": ["X", "C"], "pause": ["Y", "Space"],
	"form_1": ["↑", "1"], "form_2": ["↓", "2"], "form_3": ["→", "3"], "form_4": ["←", "4"],
	"menu": ["☰", "Esc"], "fast": ["RT", "G"], "plays": ["L3", "B"], "find": ["R3", "F"], "select_all": ["View", "Tab"], "add": ["LT", "Shift"], "hold_fire": ["LT+X", "H"], "cry": ["LT+Y", "T"], "zoom_in": ["RS ↑", "R"], "advise": ["LT+R3", "J"], "advise_map": ["RS ↓", "J"],
}


static func install() -> void:
	for table in [PAD, KEYS, AXES]:
		for a in table:
			if not InputMap.has_action(a):
				InputMap.add_action(a, 0.22)
	for a in PAD:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD[a]
		e.device = -1
		InputMap.action_add_event(a, e)
	for a in KEYS:
		var e := InputEventKey.new()
		e.physical_keycode = KEYS[a]
		e.device = -1
		InputMap.action_add_event(a, e)
	for a in AXES:
		var e := InputEventJoypadMotion.new()
		e.axis = AXES[a][0]
		e.axis_value = AXES[a][1]
		e.device = -1
		InputMap.action_add_event(a, e)
	# Godot 4.7 binds no pad button to its own accept and cancel actions.
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = pair[1]
		e.device = -1
		if not InputMap.action_has_event(pair[0], e):
			InputMap.action_add_event(pair[0], e)


static func prompt(action: String, kind: int) -> String:
	return "" if kind == Kind.TOUCH else PROMPT[action][kind]
