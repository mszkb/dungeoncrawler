class_name UiSceneWindow
extends Control
## Fenster für Beobachtungen (Events.scene_text) mitten in der Ego-Ansicht, wie in Wizardry:
## Es hält an, bis man es mit Taste oder Klick schließt. Mehrere Texte desselben Schritts
## stehen in einem Fenster. Geht es um Gegner, rückt es nach unten, damit man sie sieht;
## im Kampf nach oben. Der Text steht unabhängig davon im Log.

const BLOCK := "scene_text"
const WIDTH := 330
const MARGIN := 8
## So lange werden Eingaben geschluckt, damit niemand beim Laufen durchklickt.
const GUARD := 0.4

## Rechteck der Ego-Ansicht im Layout
var view_rect := Rect2(120, 36, 400, 218)
## Zusätzliche Bedingung des Layouts (kein anderes Fenster offen)
var can_open := func() -> bool: return true

var panel: PanelContainer
var label: Label
var hint: Label
var _pending: Array[Dictionary] = []
var _guard := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	panel = PanelContainer.new()
	panel.theme_type_variation = &"WindowFrame"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	for side: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	panel.add_child(pad)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 5)
	pad.add_child(box)
	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint = Label.new()
	for l: Label in [label, hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)


func _ready() -> void:
	add_to_group(&"ui_text_size")
	apply_text_size()
	Events.scene_text.connect(show_text)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: close())
	Events.game_mode_changed.connect(_on_mode_changed)


func _exit_tree() -> void:
	Game.pop_input_block(BLOCK)


func apply_text_size() -> void:
	label.add_theme_font_size_override("font_size", UiSettings.text_size() + 3)
	hint.add_theme_font_size_override("font_size", UiSettings.text_size())


## Vormerken; geöffnet wird im nächsten Frame, damit ein Schritt nur ein Fenster bringt.
func show_text(text: String, enemy: bool = false) -> void:
	if not text.is_empty():
		_pending.append({"text": text, "enemy": enemy, "map": Game.map.id if Game.map else ""})


func _process(delta: float) -> void:
	_guard = maxf(0.0, _guard - delta)
	if visible:
		hint.modulate.a = 1.0 if _guard <= 0.0 else 0.0
	elif not _pending.is_empty():
		_open_pending()


func _open_pending() -> void:
	var fighting := Game.mode == Game.Mode.COMBAT
	# Auto-Erkundung und Auto-Kampf laufen ohne Halt weiter, dort genügt das Log
	if Game.mode == Game.Mode.IDLE or (fighting and Combat.auto_mode):
		_pending.clear()
		return
	if not (fighting or Game.mode == Game.Mode.EXPLORE) or not can_open.call():
		return
	var here := Game.map.id if Game.map else ""
	var texts: PackedStringArray = []
	var enemy := false
	for p in _pending:
		if p["map"] == here:
			texts.append(p["text"])
			enemy = enemy or p["enemy"]
	_pending.clear()
	if texts.is_empty():
		return
	label.text = "\n\n".join(texts)
	label.add_theme_color_override("font_color", UiPalette.text())
	hint.add_theme_color_override("font_color", UiPalette.accent())
	var key := UiInputHints.key_for(&"interact")
	hint.text = "Weiter" if key.is_empty() else "Weiter [%s]" % key
	_guard = GUARD
	visible = true
	if not fighting:
		Game.push_input_block(BLOCK)
	_place(enemy, fighting)


func _place(enemy: bool, fighting: bool) -> void:
	label.custom_minimum_size = Vector2(WIDTH, 0)
	label.size = Vector2(WIDTH, 0)  # sonst bricht der Text beim ersten Mal auf Breite 0 um
	var font := label.get_theme_font("font")
	var fs := label.get_theme_font_size("font_size")
	var h := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, fs)
	label.custom_minimum_size.y = h.y
	panel.reset_size()
	var free := view_rect.size - panel.size
	var y := free.y / 2.0
	if fighting:
		y = MARGIN * 4.0
	elif enemy:
		y = free.y - MARGIN
	panel.position = (view_rect.position + Vector2(free.x / 2.0, y)).round()


func close() -> void:
	visible = false
	Game.pop_input_block(BLOCK)


## Schließen durch den Spieler; während der Sperre ohne Wirkung.
func dismiss() -> void:
	if visible and _guard <= 0.0:
		close()


func _on_mode_changed(_old: int, _new: int) -> void:
	close()


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	var key := event as InputEventKey
	if key and key.keycode >= KEY_F1 and key.keycode <= KEY_F12:
		return
	if not event.is_echo():
		for action: StringName in [&"interact", &"ui_accept", &"ui_cancel"]:
			if event.is_action_pressed(action):
				dismiss()
				break
	get_viewport().set_input_as_handled()  # nichts dahinter reagiert


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		dismiss()
	accept_event()
