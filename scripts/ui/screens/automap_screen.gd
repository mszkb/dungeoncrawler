class_name UiAutomapScreen
extends UiScreen
## Vollbild-Karte (#20, Taste M/Tab): ganze erkundete Ebene, Legende, Zoom,
## eigene Notizen per Klick auf ein erkundetes Feld (gespeichert über
## UiAutomapNotes / SaveSystem-Provider "automap").

const MIN_PX := 3
const MAX_PX := 14

var map_view: UiAutomapView
var note_cell := Vector2i(-1, -1)

var _title: Label
var _note_box: HBoxContainer
var _note_label: Label
var _note_edit: LineEdit
var _auto_zoom := true


func build() -> void:
	var root := make_window("Karte", Rect2(12, 8, 456, 254))
	_title = root.get_node("TitleBar").get_child(0)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	map_view = UiAutomapView.new()
	map_view.name = "FullMap"
	map_view.follow_party = false
	map_view.custom_minimum_size = Vector2(280, 180)
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.cell_clicked.connect(_on_cell_clicked)
	body.add_child(map_view)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(96, 0)
	side.add_theme_constant_override("separation", 1)
	body.add_child(side)
	side.add_child(UiWidgets.label("Legende", UiPalette.accent()))
	for entry: Array in [
		[UiAutomapView.COL_PARTY, "Gruppe"],
		[UiAutomapView.COL_VISITED, "Betreten"],
		[UiAutomapView.COL_SEEN, "Gesehen"],
		[UiAutomapView.COL_DOOR, "Tür"],
		[UiAutomapView.COL_GRATE, "Gitter"],
		[UiAutomapView.COL_STAIRS, "Treppe"],
		[UiAutomapView.COL_SAFE, "Sicherer Ort"],
		[UiAutomapView.MARKERS.campfire, "Lagerfeuer"],
		[UiAutomapView.MARKERS.chest, "Truhe"],
		[UiAutomapView.MARKERS.lever, "Hebel"],
		[UiAutomapView.MARKERS.sign, "Schild"],
		[UiAutomapView.MARKERS.npc, "Person"],
		[UiAutomapView.MARKERS.teleporter, "Teleporter"],
		[UiAutomapView.COL_NOTE, "Notiz (Klick)"],
	]:
		side.add_child(_legend_row(entry[0], entry[1]))
	side.add_child(UiWidgets.spacer())
	var zoom := HBoxContainer.new()
	side.add_child(zoom)
	zoom.add_child(
		UiWidgets.button("-", func() -> void: set_zoom(map_view.cell_px - 1), "Verkleinern")
	)
	zoom.add_child(
		UiWidgets.button("+", func() -> void: set_zoom(map_view.cell_px + 1), "Vergrößern")
	)
	zoom.add_child(UiWidgets.button("Fit", fit_zoom, "Ganze Karte"))
	_note_box = HBoxContainer.new()
	_note_box.visible = false
	root.add_child(_note_box)
	_note_label = UiWidgets.label("")
	_note_box.add_child(_note_label)
	_note_edit = LineEdit.new()
	_note_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_edit.max_length = 40
	_note_edit.placeholder_text = "Notiz (leer = löschen)"
	_note_edit.text_submitted.connect(func(_t: String) -> void: save_note())
	_note_box.add_child(_note_edit)
	_note_box.add_child(UiWidgets.button("OK", save_note))
	_note_box.add_child(UiWidgets.button("Löschen", delete_note))


func _legend_row(col: Color, text: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	var sw := Panel.new()
	sw.add_theme_stylebox_override("panel", UiThemeBuilder.box(col, UiPalette.INK, 0))
	sw.custom_minimum_size = Vector2(7, 7)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sw)
	hb.add_child(UiWidgets.label(text))
	return hb


func refresh() -> void:
	map_view.sync()
	var m := Game.map
	_title.text = (
		"Karte – %s"
		% (m.display_name if m and not m.display_name.is_empty() else (m.id if m else "?"))
	)
	_note_box.visible = false
	if _auto_zoom:
		fit_zoom.call_deferred()


func fit_zoom() -> void:
	_auto_zoom = true
	var m := Game.map
	if m == null or m.width == 0:
		return
	var avail := map_view.size if map_view.size.x > 0 else map_view.custom_minimum_size
	var px := floori(minf(avail.x / m.width, avail.y / m.height))
	map_view.cell_px = clampi(px, MIN_PX, MAX_PX)
	map_view.queue_redraw()


func set_zoom(px: int) -> void:
	_auto_zoom = false
	map_view.cell_px = clampi(px, MIN_PX, MAX_PX)
	map_view.queue_redraw()


func _on_cell_clicked(cell: Vector2i, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT or Game.map == null:
		return
	if not UiAutomapView.is_known(Game.map, cell):
		return
	note_cell = cell
	_note_label.text = "Feld %d,%d:" % [cell.x, cell.y]
	_note_edit.text = UiAutomapNotes.get_instance().get_note(Game.map.id, cell)
	_note_box.visible = true
	_note_edit.grab_focus()


func save_note() -> void:
	if Game.map == null or note_cell.x < 0:
		return
	UiAutomapNotes.get_instance().set_note(Game.map.id, note_cell, _note_edit.text)
	_note_box.visible = false
	map_view.queue_redraw()


func delete_note() -> void:
	_note_edit.text = ""
	save_note()


func _unhandled_input(event: InputEvent) -> void:
	# M/Tab schließt die Karte ebenfalls (Toggle), außer beim Tippen einer Notiz
	if is_open and event.is_action_pressed(&"toggle_automap") and not _note_edit.has_focus():
		close()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)
