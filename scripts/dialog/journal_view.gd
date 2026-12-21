extends Control
## Quest-Journal (#47). Szene: scenes/dialog/journal.tscn (Overlay; im Spiel in der Mitte
## des Rahmens, 400×250, siehe docs/ui-layout.md).
## Daten: Quests.journal_entries(). Links die Aufgabenliste (Hauptquest oben,
## erledigte grau), rechts Beschreibung und Verlauf der gewählten Aufgabe.
##
## Einbinden (Bereich UI): instanziieren; `open()`/`close()`/`toggle()` aufrufen oder
## `handle_toggle_input = true` lassen (Taste "open_journal" = J, Escape schließt).
## Solange offen, ist die Bewegung gesperrt (Game.push_input_block("journal")).

signal opened
signal closed

const INPUT_BLOCK := "journal"
const COLOR_ACTIVE := Color("e8d5b0")
const COLOR_MAIN := Color("fbb954")
const COLOR_DONE := Color("7f708a")
const COLOR_FAILED := Color("9e4539")
const COLOR_SELECTED := Color("f9e27d")

## Reagiert selbst auf die Taste "open_journal" / "ui_cancel".
@export var handle_toggle_input := true

var _entries: Array[Dictionary] = []
var _selected := 0

@onready var _list: VBoxContainer = %QuestList
@onready var _detail: Label = %Detail
@onready var _empty: Label = %EmptyLabel


func _ready() -> void:
	visible = false
	Quests.journal_changed.connect(refresh)
	if get_tree().current_scene == self:
		open()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	Game.push_input_block(INPUT_BLOCK)
	refresh()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	Game.pop_input_block(INPUT_BLOCK)
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func refresh() -> void:
	if not is_node_ready():
		return
	_entries = Quests.journal_entries()
	_selected = clampi(_selected, 0, maxi(0, _entries.size() - 1))
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in _entries.size():
		var e := _entries[i]
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2(0, 11)
		b.text = ("» " if e.main else "") + str(e.title)
		b.pressed.connect(select.bind(i))
		_list.add_child(b)
	_empty.visible = _entries.is_empty()
	_update()


func select(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	_selected = index
	_update()


func selected_entry() -> Dictionary:
	return _entries[_selected] if _selected < _entries.size() else {}


func _update() -> void:
	var i := 0
	for b: Button in _list.get_children():
		var e := _entries[i]
		var col := COLOR_ACTIVE
		match str(e.state):
			Quests.DONE:
				col = COLOR_DONE
			Quests.FAILED:
				col = COLOR_FAILED
			_:
				col = COLOR_MAIN if e.main else COLOR_ACTIVE
		if i == _selected:
			col = COLOR_SELECTED
		for prop in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(prop, col)
		i += 1
	_detail.text = _detail_text(selected_entry())


static func _detail_text(e: Dictionary) -> String:
	if e.is_empty():
		return ""
	var state := ""
	match str(e.state):
		Quests.DONE:
			state = " (erledigt)"
		Quests.FAILED:
			state = " (gescheitert)"
	var lines: Array[String] = ["%s%s" % [e.title, state]]
	if not str(e.description).is_empty():
		lines.append(str(e.description))
	lines.append("")
	var history: Array = e.history
	# Neueste Einträge zuerst.
	for k in range(history.size() - 1, -1, -1):
		lines.append("– " + str(history[k]))
	return "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if not handle_toggle_input or not event.is_pressed() or event.is_echo():
		return
	if InputMap.has_action(&"open_journal") and event.is_action_pressed(&"open_journal"):
		if visible or (Game.mode != Game.Mode.DIALOG and Game.mode != Game.Mode.COMBAT):
			toggle()
			get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward"):
		select(maxi(0, _selected - 1))
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back"):
		select(mini(_entries.size() - 1, _selected + 1))
	else:
		return
	get_viewport().set_input_as_handled()
