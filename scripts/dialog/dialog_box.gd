extends Control
## Dialogfenster (#46): Portrait, Name, Schreibmaschinen-Text, Antwortauswahl.
## Szene: scenes/dialog/dialog_box.tscn (Box 150 px hoch; im Spiel hängt sie im
## Text-Modus des unteren Rands in der Mitte, 400×150, siehe docs/ui-layout.md).
##
## Einbinden (Bereich UI): Szene instanziieren und über das Spiel legen. Mit
## `auto_bind = true` (Standard) blendet sie sich bei Dialog.node_changed selbst ein
## und bei Events.dialog_ended aus. Als Hauptszene gestartet zeigt sie den Demo-Dialog.
##
## Steuerung: Maus (Klick auf Antwort), ↑/↓ + Enter/Leertaste, Zifferntasten 1–9,
## Gamepad über ui_up/ui_down/ui_accept. Bestätigen während des Schreibens zeigt
## den ganzen Text. Stichwort-Feld (Wizardry 7) erscheint, wenn der Dialog Stichworte kennt.

signal choice_made(index: int)

## Portrait-Fläche im Dialog (64er-Master, #80); kleinere Bilder ganzzahlig vergrößert.
const PORTRAIT_SIZE := 64
## Höhe der Fläche für Text und Antworten; Antworten behalten mindestens MIN_CHOICES.
const MIN_CHOICES := 26
const ASK_HINT := "Stichwort fragen …"
const DEMO_DIALOG := "demo"
const COLOR_CHOICE := Color("e8d5b0")
const COLOR_SELECTED := Color("f9e27d")
const COLOR_DISABLED := Color("6b5e57")
const _EMPTY_STYLE := preload("res://scenes/dialog/empty_style.tres")

## Hört selbst auf Dialog/Events (sonst show_node() von außen aufrufen).
@export var auto_bind := true
## Zeichen pro Sekunde; 0 = Text sofort ganz anzeigen.
@export var chars_per_second := 60.0

var _node: Dictionary = {}
var _selected := 0
var _typing := false
var _visible_chars := 0.0
var _text_height := 0.0
var _portrait_cache: Dictionary = {}
## Pfeile am Rand, wenn oberhalb/unterhalb weitere Antworten stehen
var _more: Control

@onready var _box: Panel = %Box
@onready var _portrait: TextureRect = %Portrait
@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _choices_scroll: ScrollContainer = %Choices.get_parent()
@onready var _choices: VBoxContainer = %Choices
@onready var _ask_edit: LineEdit = %AskEdit


func _ready() -> void:
	visible = false
	_text_height = _text_label.size.y
	# Umbruch und Zeilenzahl gelten für den ganzen Text, nicht nur für den getippten Teil
	_text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_more = Control.new()
	_more.name = "More"
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.draw.connect(_draw_more)
	_box.add_child(_more)
	_choices_scroll.get_v_scroll_bar().value_changed.connect(
		func(_v: float) -> void: _more.queue_redraw()
	)
	_ask_edit.text_submitted.connect(_on_ask_submitted)
	_box.gui_input.connect(_on_box_gui_input)
	if auto_bind:
		Dialog.node_changed.connect(show_node)
		Events.dialog_ended.connect(func(_id: String) -> void: close())
	if get_tree().current_scene == self:
		_run_standalone.call_deferred()


func _process(delta: float) -> void:
	if not _typing:
		return
	_visible_chars += delta * chars_per_second
	_text_label.visible_characters = int(_visible_chars)
	if _text_label.visible_characters >= _text_label.get_total_character_count():
		_finish_typing()


## Zeigt einen Knoten im Format von Dialog.current_node().
func show_node(node: Dictionary) -> void:
	_node = node
	visible = true
	_name_label.text = str(node.get("speaker", ""))
	_name_label.visible = not _name_label.text.is_empty()
	_set_portrait(get_portrait(str(node.get("portrait", "")), str(node.get("speaker_id", ""))))
	_portrait.get_parent().visible = _portrait.texture != null and _name_label.visible
	_text_label.text = str(node.get("text", ""))
	_fit_text()
	# Beim ersten Einblenden steht die Breite erst nach dem Layout fest
	_fit_text.call_deferred()
	_ask_edit.visible = false
	_ask_edit.text = ""
	_clear_choices()
	_selected = _first_enabled()
	if chars_per_second <= 0.0:
		_finish_typing()
	else:
		_typing = true
		_visible_chars = 0.0
		_text_label.visible_characters = 0


## Teilt die Höhe zwischen Text und Antworten auf: Lange Texte bekommen mehr, viele Antworten
## rücken unter kurzen Texten nach oben. Was nicht passt, scrollt in ganzen Zeilen.
func _fit_text() -> void:
	var can_ask := bool(_node.get("can_ask", false))
	var bottom := _ask_edit.position.y - 2 if can_ask else _ask_edit.get_rect().end.y
	var top := _text_label.position.y
	var space := bottom - top - 2
	var rows := choices_height()
	var needed := _text_label.get_line_count() * (_text_label.get_line_height() + _line_gap())
	var h := maxf(needed, minf(_text_height, space - rows))
	h = minf(h, space - MIN_CHOICES)
	_text_label.size.y = h
	var room := space - h
	if rows > room:
		var row := (_choices.get_child(0) as Control).get_combined_minimum_size().y
		room = floorf(room / row) * row
	_choices_scroll.position.y = top + h + 2
	_choices_scroll.size.y = room
	_more.position = _choices_scroll.position + Vector2(_choices_scroll.size.x - 7, 0)
	_more.size = Vector2(7, room)
	_more.queue_redraw()


## Höhe aller Antworten zusammen.
func choices_height() -> float:
	return _choices.get_combined_minimum_size().y


func _draw_more() -> void:
	var hidden := choices_height() - _choices_scroll.size.y
	if hidden <= 0.0:
		return
	var h := _more.size.y
	if _choices_scroll.scroll_vertical > 0:
		_more.draw_colored_polygon([Vector2(0, 7), Vector2(7, 7), Vector2(3.5, 3)], COLOR_SELECTED)
	if _choices_scroll.scroll_vertical < hidden:
		var down: PackedVector2Array = [Vector2(0, h - 7), Vector2(7, h - 7), Vector2(3.5, h - 3)]
		_more.draw_colored_polygon(down, COLOR_SELECTED)


func _line_gap() -> int:
	return _text_label.get_theme_constant("line_spacing")


func close() -> void:
	visible = false
	_typing = false
	_node = {}
	_clear_choices()
	if _ask_edit.has_focus():
		_ask_edit.release_focus()


func is_typing() -> bool:
	return _typing


## Texte der aktuell angezeigten Antworten (für Tests/Debug).
func choice_texts() -> Array[String]:
	var texts: Array[String] = []
	for b: Button in _choices.get_children():
		if not b.is_queued_for_deletion():
			texts.append(b.text)
	return texts


func selected_index() -> int:
	return _selected


## Bestätigen: Text fertig schreiben bzw. markierte Antwort wählen.
func confirm() -> void:
	if _typing:
		_finish_typing()
		return
	select(_selected)


## Antwort wählen (Index in node.choices).
func select(index: int) -> void:
	if _typing or _node.is_empty():
		return
	var choices: Array = _node.get("choices", [])
	if index < 0 or index >= choices.size() or not choices[index].get("enabled", true):
		return
	choice_made.emit(index)
	if auto_bind:
		Dialog.choose(index)


func move_selection(step: int) -> void:
	var choices: Array = _node.get("choices", [])
	if choices.is_empty():
		return
	var i := _selected
	for _n in choices.size():
		i = wrapi(i + step, 0, choices.size())
		if choices[i].get("enabled", true):
			break
	_selected = i
	_update_highlight()


func _input(event: InputEvent) -> void:
	# Verdeckt (Pausemenü, Buch): Eingaben gehören dem Fenster davor
	if not is_visible_in_tree() or _node.is_empty() or not event.is_pressed() or event.is_echo():
		return
	if _ask_edit.has_focus():
		if event.is_action_pressed(&"ui_cancel"):
			_ask_edit.release_focus()
			accept_event()
		return
	var handled := true
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		confirm()
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward"):
		move_selection(-1)
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back"):
		move_selection(1)
	elif event is InputEventKey and _digit(event as InputEventKey) > 0:
		if _typing:
			_finish_typing()
		else:
			select(_digit(event as InputEventKey) - 1)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


static func _digit(key: InputEventKey) -> int:
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	if code >= KEY_1 and code <= KEY_9:
		return code - KEY_1 + 1
	if code >= KEY_KP_1 and code <= KEY_KP_9:
		return code - KEY_KP_1 + 1
	return 0


func _finish_typing() -> void:
	_typing = false
	_text_label.visible_characters = -1
	_build_choices()
	_fit_text()
	_ask_edit.visible = bool(_node.get("can_ask", false))
	# `ask_prompt`: Der Knoten wartet auf ein Wort (Losungswort), sofort tippen
	var prompt := str(_node.get("ask_prompt", ""))
	_ask_edit.placeholder_text = ASK_HINT if prompt.is_empty() else prompt
	if _ask_edit.visible and not prompt.is_empty():
		_ask_edit.grab_focus()


func _clear_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()


func _build_choices() -> void:
	_clear_choices()
	var choices: Array = _node.get("choices", [])
	for i in choices.size():
		var c: Dictionary = choices[i]
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(0, 10)
		for style in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
			b.add_theme_stylebox_override(style, _EMPTY_STYLE)
		var label := str(c.get("text", ""))
		b.text = label if c.get("auto", false) else "%d. %s" % [i + 1, label]
		b.disabled = not c.get("enabled", true)
		b.add_theme_color_override("font_disabled_color", COLOR_DISABLED)
		b.pressed.connect(select.bind(i))
		b.mouse_entered.connect(_on_choice_hover.bind(i))
		_choices.add_child(b)
	_update_highlight()


func _update_highlight() -> void:
	var i := 0
	for b: Button in _choices.get_children():
		var col := COLOR_SELECTED if i == _selected else COLOR_CHOICE
		b.add_theme_color_override("font_color", col)
		b.add_theme_color_override("font_hover_color", COLOR_SELECTED)
		b.add_theme_color_override("font_pressed_color", COLOR_SELECTED)
		i += 1
	var sc := _choices.get_parent() as ScrollContainer
	if sc != null and _selected < _choices.get_child_count():
		sc.ensure_control_visible(_choices.get_child(_selected) as Control)


func _first_enabled() -> int:
	var choices: Array = _node.get("choices", [])
	for i in choices.size():
		if choices[i].get("enabled", true):
			return i
	return 0


func _on_choice_hover(index: int) -> void:
	var choices: Array = _node.get("choices", [])
	if index < choices.size() and choices[index].get("enabled", true):
		_selected = index
		_update_highlight()


func _on_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _typing:
		_finish_typing()
		accept_event()


func _on_ask_submitted(text: String) -> void:
	_ask_edit.release_focus()
	if auto_bind and not text.strip_edges().is_empty():
		Dialog.ask(text)


# --- Portraits -----------------------------------------------------------------------


## Setzt das Portrait, nur ganzzahlig skaliert (32×32 → 32, 16×16 → 32/48), zentriert.
func _set_portrait(tex: Texture2D) -> void:
	_portrait.texture = tex
	if tex == null:
		return
	var tsize := tex.get_size()
	var factor := maxi(1, int(PORTRAIT_SIZE / maxf(tsize.x, tsize.y)))
	var shown := tsize * factor
	var frame := _portrait.get_parent() as Control
	_portrait.size = shown
	_portrait.position = ((frame.size - shown) / 2.0).floor()


## Portrait laden; fehlt die Datei, wird ein Platzhalter (Silhouette) erzeugt.
func get_portrait(path: String, speaker_id: String) -> Texture2D:
	var key := path if not path.is_empty() else speaker_id
	if key.is_empty():
		return null
	if _portrait_cache.has(key):
		return _portrait_cache[key]
	var tex: Texture2D = null
	if not path.is_empty() and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		tex = make_placeholder_portrait(key)
	_portrait_cache[key] = tex
	return tex


## Platzhalter: Kopf-und-Schultern-Silhouette, Farbe aus dem Namen abgeleitet
## (Palette Resurrect 64, gedeckte Töne).
static func make_placeholder_portrait(seed_text: String) -> Texture2D:
	const COLORS := [
		"b33831",
		"ea4f36",
		"f57d4a",
		"fbb954",
		"cd683d",
		"9e4539",
		"7a3045",
		"6b3e75",
		"905ea9",
		"a884f3",
		"4d65b4",
		"4d9be6",
		"8fd3ff",
		"239063",
		"1ebc73",
		"91db69",
		"cddf6c",
		"dff6f5"
	]
	var s := PORTRAIT_SIZE
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color("2e222f"))
	var base := Color(COLORS[absi(seed_text.hash()) % COLORS.size()])
	var dark := base.darkened(0.45)
	var center := Vector2(s / 2.0, s * 0.38)
	for y in s:
		for x in s:
			var p := Vector2(x + 0.5, y + 0.5)
			var head := p.distance_to(center) < s * 0.2
			var shoulders := y > s * 0.62 and absf(p.x - s / 2.0) < s * 0.36 - (s - y) * 0.15
			if head or shoulders:
				img.set_pixel(x, y, base if x < s / 2 + 4 else dark)
			elif x == 0 or y == 0 or x == s - 1 or y == s - 1:
				img.set_pixel(x, y, Color("3e3546"))
	return ImageTexture.create_from_image(img)


# --- Eigenständiger Start ----------------------------------------------------------------


func _run_standalone() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1a1a24")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	Events.dialog_ended.connect(
		func(_id: String) -> void: Dialog.start.call_deferred(DEMO_DIALOG, "")
	)
	Dialog.start(DEMO_DIALOG, "")
