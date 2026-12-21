class_name UiScreen
extends Control
## Basis für modale Fenster (Inventar, Charakterbogen, Karte, Menüs ...).
## Deckt den Bildschirm ab (abgedunkelt), sperrt Bewegung über
## `Game.push_input_block()` und schließt mit Esc / Abbrechen.

signal opened
signal closed

## Hintergrund abdunkeln (Alpha). 0 = transparent, Klicks gehen trotzdem nicht durch.
@export var dim_alpha: float = 0.6
## Esc/ui_cancel schließt das Fenster.
@export var close_on_cancel: bool = true
## Sounds beim Öffnen/Schließen ("" = keiner)
@export var open_sound: String = "ui_open"
@export var close_sound: String = "ui_close"

var is_open := false

var _dim: ColorRect


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, dim_alpha)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	move_child(_dim, 0)
	build()


## Legt das Fenster in einen Bildschirmbereich (#72: Mitte des Spielrahmens, 400×250).
## Große Fenster ("Window") füllen den Bereich, kleine werden darin zentriert; was
## übersteht, wird abgeschnitten. Unterklassen können `layout_for(rect)` überschreiben.
func fit_to(rect: Rect2) -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	# Szenen-Wurzeln wachsen sonst in beide Richtungen (size verschiebt position)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	size = rect.size
	position = rect.position
	clip_contents = true
	_use_frame_ground()
	var win := get_node_or_null("Window") as Control
	if win:
		var big := win.size.x > rect.size.x * 0.75 or win.size.y > rect.size.y * 0.75
		if big:
			win.custom_minimum_size = Vector2.ZERO
			win.position = Vector2.ZERO
			win.size = rect.size
		else:
			win.position = ((rect.size - win.size) / 2.0).floor()
	layout_for(rect)


## Im Spielrahmen: Steingrund über die ganze Mitte statt Abdunklung, Fenster ohne
## eigenen Rand (der gemeinsame Rahmen UiGameFrame liegt darüber).
func _use_frame_ground() -> void:
	if _dim:
		_dim.visible = false
	var ground := Panel.new()
	ground.name = "Ground"
	ground.theme_type_variation = &"FrameGround"
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	move_child(ground, 0)
	for child in get_children():
		var panel := child as PanelContainer
		if panel == null:
			continue
		panel.remove_theme_stylebox_override("panel")
		panel.theme_type_variation = &"FrameInset"
		if panel.name != &"Window":
			var psize := panel.get_combined_minimum_size()
			panel.position = ((size - psize) / 2.0).floor().max(Vector2.ZERO)


## Feinanpassung nach `fit_to()` (Standard: nichts).
func layout_for(_rect: Rect2) -> void:
	pass


## Unterklassen bauen hier ihre Nodes (einmalig).
func build() -> void:
	pass


## Unterklassen aktualisieren hier ihre Anzeige (bei jedem Öffnen).
func refresh() -> void:
	pass


func input_block_reason() -> String:
	return "ui_%s" % name


func open() -> void:
	if is_open:
		refresh()
		return
	is_open = true
	visible = true
	Game.push_input_block(input_block_reason())
	if not open_sound.is_empty():
		UiWidgets.sound(open_sound)
	refresh()
	_focus_first.call_deferred()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	Game.pop_input_block(input_block_reason())
	if not close_sound.is_empty():
		UiWidgets.sound(close_sound)
	closed.emit()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func _exit_tree() -> void:
	if is_open:
		Game.pop_input_block(input_block_reason())


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not close_on_cancel:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _focus_first() -> void:
	if not is_open:
		return
	var btn := _find_focusable(self)
	if btn:
		btn.grab_focus()


static func _find_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is BaseButton and child.visible and not child.disabled:
			return child
		var found := _find_focusable(child)
		if found:
			return found
	return null


# --- Bau-Hilfen ------------------------------------------------------------------------


## Zentriertes Panel mit Titelzeile; gibt den Inhalts-Container zurück.
func make_window(title: String, rect: Rect2) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "Window"
	panel.theme_type_variation = &"WindowFrame"
	panel.position = rect.position
	panel.size = rect.size
	panel.custom_minimum_size = rect.size
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var lbl := UiWidgets.heading(title, UiPalette.accent())
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(lbl)
	var x := UiWidgets.button("x", close)
	x.tooltip_text = "Schließen [Esc]"
	x.custom_minimum_size = Vector2(12, 12)
	head.add_child(x)
	head.name = "TitleBar"
	return vb
