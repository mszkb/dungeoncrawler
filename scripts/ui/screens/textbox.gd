class_name UiTextbox
extends UiScreen
## Textbox (#23): Typewriter-Text mit optionalem Sprecher, z. B. für Schilder,
## Bücher, Hinweise. Klick/Enter: erst Text komplett zeigen, dann schließen.
##     var box := host.open("textbox") as UiTextbox
##     box.show_message("Hier ruht ...", "Grabstein")
##     await box.closed

var speaker := ""

var _speaker: Label
var _text: UiTypewriter
var _more: Label


func _init() -> void:
	super._init()
	dim_alpha = 0.0


func build() -> void:
	var panel := PanelContainer.new()
	panel.name = "Box"
	panel.position = Vector2(8, 150)
	panel.custom_minimum_size = Vector2(316, 56)
	panel.add_theme_stylebox_override(
		"panel", UiThemeBuilder.box(UiPalette.panel(), UiPalette.accent(), 4)
	)
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_speaker = UiWidgets.label("", UiPalette.accent())
	vb.add_child(_speaker)
	_text = UiTypewriter.new()
	_text.custom_minimum_size = Vector2(300, 30)
	_text.fit_content = true
	vb.add_child(_text)
	_more = UiWidgets.label(UiInputHints.hint(&"interact", "weiter"), UiPalette.MUTED)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_more)
	_text.typing_finished.connect(func() -> void: _more.visible = true)


func show_message(text: String, p_speaker: String = "") -> void:
	speaker = p_speaker
	_speaker.text = speaker
	_speaker.visible = not speaker.is_empty()
	_more.visible = false
	if not is_open:
		open()
	_text.show_text(text)


func is_typing_done() -> bool:
	return _text.is_typing_done()


## Weiter: Text komplett zeigen bzw. schließen.
func advance() -> void:
	if not _text.is_typing_done():
		_text.skip()
	else:
		close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		advance()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)
