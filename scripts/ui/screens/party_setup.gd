class_name UiPartySetup
extends UiScreen
## Platzhalter für die Party-Erstellung (#21), solange der Charakter-Generator
## (#31, scenes/party/character_creation.tscn) noch fehlt: zeigt die Standard-Party.

signal confirmed
signal cancelled

var _list: VBoxContainer


func _init() -> void:
	super._init()
	dim_alpha = 1.0


func build() -> void:
	var root := make_window("Neue Gruppe", Rect2(90, 30, 300, 210))
	root.add_child(
		UiWidgets.label(
			"Der Charakter-Generator folgt.\nVorerst zieht diese Gruppe los:", UiPalette.MUTED
		)
	)
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_list)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(hb)
	hb.add_child(UiWidgets.button("Zurück", close))
	var go := UiWidgets.button("Los geht's", _confirm)
	go.name = "Confirm"
	hb.add_child(go)


func refresh() -> void:
	for child in _list.get_children():
		child.queue_free()
	for c: Object in UiMockParty.create_default().members:
		var row := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = UiWidgets.class_color(str(c.class_id))
		sw.custom_minimum_size = Vector2(10, 10)
		row.add_child(sw)
		var l := UiWidgets.label(
			(
				"%s – %s (%s)"
				% [c.display_name, UiData.class_name_of(c), "vorne" if c.row == 0 else "hinten"]
			)
		)
		row.add_child(l)
		_list.add_child(row)


func _focus_first() -> void:
	var b := find_child("Confirm", true, false) as Button
	if b:
		b.grab_focus()


func _confirm() -> void:
	super.close()
	confirmed.emit()


func close() -> void:
	if is_open:
		super.close()
		cancelled.emit()
