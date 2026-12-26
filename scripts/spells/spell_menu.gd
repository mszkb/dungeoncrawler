class_name SpellMenu
extends PanelContainer
## Einfache Zauberauswahl (Szene scenes/spells/spell_menu.tscn) zum Einbinden durch UI/Kampf.
##
## Spalten: Zaubernde | Zauber (MP) | Ziel. Darunter Beschreibung und Status.
## - `context = "explore"`, `cast_directly = true` (Standard): wirkt sofort über
##   Spells.cast und emittiert `spell_cast(result)`.
## - Kampf: `context = "combat"`, `cast_directly = false` -> nur
##   `spell_selected(caster, spell_id)`; der Kampf wählt die Ziele selbst.
## Steuerung: Pfeile/Enter (ItemList), Esc bzw. "open_spellbook" schließt.

signal spell_selected(caster: Object, spell_id: String)
signal spell_cast(result: Dictionary)
signal closed

@export var context := "explore"
@export var cast_directly := true

## Zaubernde/Ziele; leer -> Party.members.
var casters: Array = []

var _caster_list: ItemList
var _spell_list: ItemList
var _target_list: ItemList
var _info: Label
var _status: Label
var _caster_ids: Array = []
var _spell_ids: Array[String] = []
var _target_objs: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(380, 226)
	clip_contents = true
	var root := VBoxContainer.new()
	add_child(root)
	var title := Label.new()
	title.text = "Zauberbuch"
	root.add_child(title)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)
	_caster_list = _make_list(cols, 100)
	_spell_list = _make_list(cols, 180)
	_target_list = _make_list(cols, 88)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(360, 20)
	root.add_child(_info)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(360, 10)
	root.add_child(_status)
	_caster_list.item_selected.connect(func(_i: int) -> void: _refresh_spells())
	_spell_list.item_selected.connect(func(_i: int) -> void: _refresh_details())
	_spell_list.item_activated.connect(func(_i: int) -> void: _confirm_spell())
	_target_list.item_activated.connect(func(_i: int) -> void: _confirm_target())
	refresh()


func _make_list(parent: Control, width: int) -> ItemList:
	var l := ItemList.new()
	l.custom_minimum_size = Vector2(width, 90)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.select_mode = ItemList.SELECT_SINGLE
	parent.add_child(l)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_spellbook"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	show()
	refresh()
	if _caster_list.item_count > 0:
		_caster_list.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _all_casters() -> Array:
	if not casters.is_empty():
		return casters
	var members: Variant = Party.get("members")
	return members if members is Array else []


## Baut alle Listen neu (z. B. nach MP-Änderung).
func refresh() -> void:
	if _caster_list == null:
		return
	_caster_list.clear()
	_caster_ids.clear()
	for c in _all_casters():
		if Spells.known_spells(c).is_empty():
			continue
		_caster_ids.append(c)
		var mp := "%d/%d" % [SpellEffects.prop(c, "mp", 0), SpellEffects.prop(c, "mp_max", 0)]
		_caster_list.add_item("%s %s" % [SpellEffects.display_name(c), mp])
	if _caster_list.item_count > 0:
		_caster_list.select(0)
	else:
		_status.text = "Niemand in der Gruppe kann zaubern."
	_refresh_spells()


func selected_caster() -> Variant:
	var sel := _caster_list.get_selected_items()
	return _caster_ids[sel[0]] if not sel.is_empty() else null


func selected_spell() -> String:
	var sel := _spell_list.get_selected_items()
	return _spell_ids[sel[0]] if not sel.is_empty() else ""


func _refresh_spells() -> void:
	_spell_list.clear()
	_spell_ids.clear()
	var c: Variant = selected_caster()
	if c == null:
		_refresh_details()
		return
	for id: String in Spells.known_spells(c):
		var s := Spells.get_spell(id)
		_spell_ids.append(id)
		var idx := _spell_list.add_item("%s (%d)" % [s["name"], s["mp_cost"]])
		var icon_path := str(s.get("icon", ""))
		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			_spell_list.set_item_icon(idx, load(icon_path))
		if not Spells.can_cast(c, id, context):
			_spell_list.set_item_custom_fg_color(idx, Color(0.5, 0.5, 0.5))
	if _spell_list.item_count > 0:
		_spell_list.select(0)
	_refresh_details()


func _refresh_details() -> void:
	_target_list.clear()
	_target_objs.clear()
	var c: Variant = selected_caster()
	var id := selected_spell()
	if c == null or id.is_empty():
		_info.text = ""
		return
	var s := Spells.get_spell(id)
	var school: String = SpellData.SCHOOL_NAMES.get(s["school"], s["school"])
	_info.text = "Stufe %d · %s · %s" % [s["level"], school, s["description"]]
	var reason := Spells.cast_check(c, id, context)
	_status.text = "" if reason.is_empty() else Spells.reason_text(reason)
	if s["target"] == "ally":
		for t in _all_casters_and_members():
			_target_objs.append(t)
			var dead := "" if SpellEffects.is_alive(t) else " †"
			_target_list.add_item(SpellEffects.display_name(t) + dead)
		if _target_list.item_count > 0:
			_target_list.select(0)


func _all_casters_and_members() -> Array:
	var out: Array = []
	var members: Variant = Party.get("members")
	for t in members if members is Array and not (members as Array).is_empty() else casters:
		out.append(t)
	return out


func _confirm_spell() -> void:
	var c: Variant = selected_caster()
	var id := selected_spell()
	if c == null or id.is_empty():
		return
	if not cast_directly:
		spell_selected.emit(c, id)
		return
	if Spells.get_spell(id)["target"] == "ally" and _target_list.item_count > 0:
		_target_list.grab_focus()
		return
	_do_cast(c, id, [])


func _confirm_target() -> void:
	var sel := _target_list.get_selected_items()
	var c: Variant = selected_caster()
	if sel.is_empty() or c == null:
		return
	_do_cast(c, selected_spell(), [_target_objs[sel[0]]])


func _do_cast(c: Variant, id: String, targets: Array) -> void:
	var result := Spells.cast(c, id, targets, context)
	_status.text = str(result["log"])
	spell_cast.emit(result)
	var keep := _caster_list.get_selected_items()
	refresh()
	if not keep.is_empty() and keep[0] < _caster_list.item_count:
		_caster_list.select(keep[0])
		_refresh_spells()
		var si := _spell_ids.find(id)
		if si >= 0:
			_spell_list.select(si)
			_refresh_details()
	_status.text = str(result["log"])


## Für Tests/Automatisierung: Zauber per ID auswählen und bestätigen.
func choose(caster_index: int, spell_id: String, target_index := -1) -> void:
	_caster_list.select(caster_index)
	_refresh_spells()
	var i := _spell_ids.find(spell_id)
	if i < 0:
		return
	_spell_list.select(i)
	_refresh_details()
	if target_index >= 0 and target_index < _target_list.item_count:
		_target_list.select(target_index)
		_confirm_target()
	else:
		_confirm_spell()
