class_name UiInputHints
extends RefCounted
## Eingabe-Hinweise (#23): Tastennamen aus der InputMap, z. B. "[I] Inventar".
## Gamepad-Tasten bekommen Xbox-Namen. Grafische Prompts (z. B. Kenney Input
## Prompts, CC0) kann Grafik & Audio später als Icons nachliefern.

const JOY_NAMES := {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "Hoch",
	JOY_BUTTON_DPAD_DOWN: "Runter",
	JOY_BUTTON_DPAD_LEFT: "Links",
	JOY_BUTTON_DPAD_RIGHT: "Rechts",
}
const KEY_NAMES := {
	"Escape": "Esc", "Space": "Leer", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→"
}

## Nur Gamepad-Hinweise zeigen (wird bei Gamepad-Eingabe umgeschaltet).
static var prefer_joypad := false


## Name der ersten passenden Taste der Action ("" wenn keine).
static func key_for(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	var key_name := ""
	var joy_name := ""
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and key_name.is_empty():
			key_name = event_name(ev)
		elif ev is InputEventJoypadButton and joy_name.is_empty():
			joy_name = JOY_NAMES.get(ev.button_index, "Btn %d" % ev.button_index)
	if prefer_joypad and not joy_name.is_empty():
		return joy_name
	return key_name if not key_name.is_empty() else joy_name


static func event_name(ev: InputEventKey) -> String:
	var code := ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	var s := OS.get_keycode_string(code)
	return KEY_NAMES.get(s, s)


## "[Taste] Text" bzw. nur Text, wenn die Action keine Taste hat.
static func hint(action: StringName, text: String) -> String:
	var k := key_for(action)
	return text if k.is_empty() else "[%s] %s" % [k, text]


## Tooltip-Text: "Text [Taste]".
static func tip(action: StringName, text: String) -> String:
	var k := key_for(action)
	return text if k.is_empty() else "%s [%s]" % [text, k]
