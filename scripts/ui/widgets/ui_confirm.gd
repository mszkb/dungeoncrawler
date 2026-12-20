class_name UiConfirm
extends UiScreen
## Bestätigungsdialog (#23). Verwendung:
##     var dlg := UiConfirm.ask(self, "Spiel beenden?")
##     if await dlg.answered: ...

signal answered(yes: bool)

var message := ""
var yes_text := "Ja"
var no_text := "Nein"


static func ask(parent: Node, text: String, yes := "Ja", no := "Nein") -> UiConfirm:
	var d := UiConfirm.new()
	d.name = "Confirm"
	d.message = text
	d.yes_text = yes
	d.no_text = no
	parent.add_child(d)
	d.open()
	return d


func build() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(180, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override(
		"panel", UiThemeBuilder.box(UiPalette.panel(), UiPalette.accent(), 6)
	)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var l := UiWidgets.label(message)
	l.name = "Message"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	var y := UiWidgets.button(yes_text, func() -> void: _answer(true))
	y.name = "Yes"
	y.custom_minimum_size = Vector2(48, 14)
	hb.add_child(y)
	var n := UiWidgets.button(no_text, func() -> void: _answer(false))
	n.name = "No"
	n.custom_minimum_size = Vector2(48, 14)
	hb.add_child(n)


func close() -> void:
	if is_open:
		_answer(false)


func _answer(yes: bool) -> void:
	if not is_open:
		return
	close_sound = "ui_confirm" if yes else "ui_cancel"
	super.close()
	answered.emit(yes)
	queue_free()
