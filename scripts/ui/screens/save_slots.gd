class_name UiSaveSlots
extends UiScreen
## Speicherplätze (#21): Speichern oder Laden. Platz 0 = Autosave (nur laden),
## Platz 1 = Schnellspeichern (F5/F9), 2–5 = manuell.

signal slot_saved(slot: int)
signal slot_loaded(slot: int)

const SLOT_COUNT := 6

## "save" oder "load"
var mode := "load"

var _title: Label
var _list: VBoxContainer


func build() -> void:
	var root := make_window("Laden", Rect2(80, 24, 320, 222))
	_title = root.get_node("TitleBar").get_child(0)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	root.add_child(_list)


func setup(arg: Variant) -> void:
	mode = "save" if str(arg) == "save" else "load"


static func slot_name(slot: int) -> String:
	match slot:
		0:
			return "Autosave"
		1:
			return "Schnellspeicher"
	return "Platz %d" % (slot - 1)


## Kurzbeschreibung eines Spielstands (Karte, Spielzeit, Datum) oder "– leer –".
static func describe(slot: int) -> String:
	var data := SaveSystem.read_slot(slot)
	if data.is_empty():
		return "– leer –"
	var game: Dictionary = data.get("sections", {}).get("game", {})
	var ts := int(data.get("timestamp", 0))
	var date := Time.get_datetime_string_from_unix_time(ts + _tz_offset(), true)
	var play := UiWidgets.format_duration(int(float(game.get("playtime", 0.0))))
	return "%s · %s · %s" % [str(game.get("map_id", "?")), play, date.left(16)]


static func _tz_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


func refresh() -> void:
	_title.text = "Speichern" if mode == "save" else "Laden"
	for child in _list.get_children():
		child.queue_free()
	for slot in SLOT_COUNT:
		var has := SaveSystem.has_save(slot)
		var b := UiWidgets.button("", _on_slot.bind(slot))
		b.name = "Slot%d" % slot
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s: %s" % [slot_name(slot), describe(slot)]
		b.custom_minimum_size = Vector2(0, 16)
		b.disabled = (mode == "load" and not has) or (mode == "save" and slot == 0)
		_list.add_child(b)


func _on_slot(slot: int) -> void:
	if mode == "save":
		if SaveSystem.has_save(slot):
			var dlg := UiConfirm.ask(self, "%s überschreiben?" % slot_name(slot))
			if not await dlg.answered:
				return
		save_to(slot)
	else:
		if Game.mode != Game.Mode.MENU:
			var dlg2 := UiConfirm.ask(
				self, "Spielstand laden? Aktueller Fortschritt geht verloren."
			)
			if not await dlg2.answered:
				return
		load_from(slot)


func save_to(slot: int) -> bool:
	var ok := SaveSystem.save_game(slot) == OK
	if ok:
		slot_saved.emit(slot)
		refresh()
	return ok


func load_from(slot: int) -> bool:
	var host := get_parent() as UiScreenHost
	get_tree().paused = false
	if host:
		host.close_all()
	else:
		close()
	var ok := SaveSystem.load_game(slot) == OK
	if ok:
		slot_loaded.emit(slot)
	else:
		Events.log_message("Spielstand konnte nicht geladen werden.", "warning")
	return ok
