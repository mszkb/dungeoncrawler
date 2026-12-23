class_name UiCharacterScreen
extends UiScreen
## Charakterbogen (#19): Portrait, Klasse/Stufe/EP, TP/MP, Attribute,
## abgeleitete Werte, Resistenzen, Skills, Statuseffekte, Ausrüstung.
## Freie Punkte -> Button „Stufenaufstieg“ öffnet den Level-Up-Dialog.

signal level_up_requested(member_index: int)

const SCHOOLS := {
	"fire": "Feuer",
	"ice": "Eis",
	"lightning": "Blitz",
	"arcane": "Arkan",
	"holy": "Heilig",
	"nature": "Natur",
}

## Gewähltes Auto-Kampf-Preset je Charakter-ID (Combat speichert nur die Regeln)
static var auto_choice: Dictionary = {}

var member_index := 0

var _tabs: HBoxContainer
var _portrait: TextureRect
var _portrait_bg: ColorRect
var _initial: Label
var _head: Label
var _xp_bar: ProgressBar
var _hp: Label
var _attrs: GridContainer
var _derived: GridContainer
var _res: GridContainer
var _skills: Label
var _status: RichTextLabel
var _equip: Label
var _btn_level: Button
var _auto_box: HBoxContainer
var _auto_pick: OptionButton


func build() -> void:
	var root := make_window("Charakterbogen", Rect2(12, 8, 456, 254))
	_tabs = HBoxContainer.new()
	root.add_child(_tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	# Spalte 1: Portrait, Kopf, EP, TP/MP, Status
	var c1 := VBoxContainer.new()
	c1.custom_minimum_size = Vector2(120, 0)
	body.add_child(c1)
	var pf := Control.new()
	pf.custom_minimum_size = Vector2(48, 48)
	c1.add_child(pf)
	_portrait_bg = ColorRect.new()
	_portrait_bg.size = Vector2(48, 48)
	pf.add_child(_portrait_bg)
	_initial = UiWidgets.heading("", UiPalette.TEXT, 36)
	_initial.size = Vector2(48, 48)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pf.add_child(_initial)
	_portrait = TextureRect.new()
	_portrait.size = Vector2(48, 48)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pf.add_child(_portrait)
	_head = UiWidgets.label("")
	c1.add_child(_head)
	_xp_bar = UiWidgets.bar(UiPalette.GOLD, 3)
	c1.add_child(_xp_bar)
	_hp = UiWidgets.label("")
	c1.add_child(_hp)
	_status = RichTextLabel.new()
	_status.bbcode_enabled = true
	_status.fit_content = true
	_status.scroll_active = false
	c1.add_child(_status)
	c1.add_child(UiWidgets.spacer())
	_btn_level = UiWidgets.button("Stufenaufstieg", _on_level_up)
	_btn_level.name = "LevelUp"
	c1.add_child(_btn_level)
	c1.add_child(UiWidgets.button("Inventar", _on_inventory))
	# Spalte 2: Attribute + abgeleitete Werte
	var c2 := VBoxContainer.new()
	c2.custom_minimum_size = Vector2(110, 0)
	body.add_child(c2)
	c2.add_child(UiWidgets.label("Attribute", UiPalette.accent()))
	_attrs = _grid(c2)
	c2.add_child(UiWidgets.separator())
	c2.add_child(UiWidgets.label("Kampfwerte", UiPalette.accent()))
	_derived = _grid(c2)
	# Spalte 3: Resistenzen, Skills, Ausrüstung
	var c3 := VBoxContainer.new()
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(c3)
	c3.add_child(UiWidgets.label("Resistenzen", UiPalette.accent()))
	_res = _grid(c3, 4)
	c3.add_child(UiWidgets.label("Fertigkeiten", UiPalette.accent()))
	_skills = UiWidgets.label("")
	c3.add_child(_skills)
	c3.add_child(UiWidgets.label("Ausrüstung", UiPalette.accent()))
	_equip = UiWidgets.label("")
	c3.add_child(_equip)
	# Auto-Kampf-Verhalten (#39): Combat.list_presets/set_auto_rules
	_auto_box = HBoxContainer.new()
	c3.add_child(_auto_box)
	_auto_box.add_child(UiWidgets.label("Auto:", UiPalette.accent()))
	_auto_pick = OptionButton.new()
	_auto_pick.name = "AutoPreset"
	_auto_pick.clip_text = true
	_auto_pick.fit_to_longest_item = false
	_auto_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_pick.item_selected.connect(_on_auto_selected)
	_auto_box.add_child(_auto_pick)
	Events.character_changed.connect(func(_c: Object) -> void: _refresh_if_open())
	Events.party_changed.connect(_refresh_if_open)


func _grid(parent: Control, cols := 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 0)
	parent.add_child(g)
	return g


func setup(arg: Variant) -> void:
	member_index = int(arg)


func current_character() -> Object:
	var members := UiData.members()
	if members.is_empty():
		return null
	member_index = clampi(member_index, 0, members.size() - 1)
	return members[member_index]


func _refresh_if_open() -> void:
	if is_open:
		refresh()


func refresh() -> void:
	for child in _tabs.get_children():
		child.queue_free()
	var members := UiData.members()
	for i in members.size():
		var b := UiWidgets.button(str(members[i].display_name), _select.bind(i))
		b.toggle_mode = true
		b.button_pressed = i == member_index
		if unspent_points(members[i]) > 0:
			b.text += " +"
		_tabs.add_child(b)
	var c := current_character()
	if c == null:
		return
	var tex: Texture2D = c.get_portrait() if c.has_method("get_portrait") else c.get("portrait")
	_portrait.texture = tex
	_portrait_bg.color = UiWidgets.class_color(str(c.class_id))
	_initial.text = "" if tex else str(c.display_name).left(1).to_upper()
	_head.text = "%s\n%s, Stufe %d" % [c.display_name, UiData.class_name_of(c), int(c.level)]
	var nxt := xp_for_next(c)
	_xp_bar.max_value = maxi(1, nxt)
	_xp_bar.value = int(c.xp)
	_xp_bar.tooltip_text = "EP %d / %d" % [int(c.xp), nxt]
	var hp_text := "TP %d/%d" % [int(c.hp), int(c.hp_max)]
	if int(c.mp_max) > 0:
		hp_text += "   MP %d/%d" % [int(c.mp), int(c.mp_max)]
	_hp.text = (
		"EP %d/%d\n%s\n%s" % [int(c.xp), nxt, hp_text, "Vorne" if int(c.row) == 0 else "Hinten"]
	)
	_status.text = status_text(c)
	_fill_grid(_attrs, attribute_rows(c))
	_fill_grid(_derived, derived_rows(c))
	_fill_grid(_res, resistance_rows(c))
	_skills.text = skills_text(c)
	_equip.text = equipment_text(c)
	_refresh_auto(c)
	_btn_level.visible = unspent_points(c) > 0
	_btn_level.text = "Stufenaufstieg (%d)" % unspent_points(c)


## Presets des Kampfsystems: [{id, name}], leer wenn Combat sie nicht anbietet.
static func auto_presets() -> Array:
	var combat := UiData.autoload("Combat")
	if combat == null or not combat.has_method("list_presets"):
		return []
	var out := [{"id": "", "name": "Klassenstandard"}]
	for p: Variant in combat.call("list_presets"):
		if p is Dictionary and p.has("id"):
			out.append({"id": str(p.id), "name": str(p.get("name", p.id))})
	return out


func _refresh_auto(c: Object) -> void:
	var presets := auto_presets()
	_auto_box.visible = not presets.is_empty() and UiData.has_real_party()
	if not _auto_box.visible:
		return
	_auto_pick.clear()
	var chosen := str(auto_choice.get(str(c.id), ""))
	for i in presets.size():
		_auto_pick.add_item(presets[i].name, i)
		_auto_pick.set_item_metadata(i, presets[i].id)
		if presets[i].id == chosen:
			_auto_pick.select(i)


func _on_auto_selected(idx: int) -> void:
	var c := current_character()
	var combat := UiData.autoload("Combat")
	if c == null or combat == null:
		return
	var preset_id := str(_auto_pick.get_item_metadata(idx))
	auto_choice[str(c.id)] = preset_id
	combat.call("set_auto_rules", str(c.id), preset_id)


func _fill_grid(g: GridContainer, rows: Array) -> void:
	for child in g.get_children():
		child.queue_free()
	for row: Array in rows:
		for i in row.size():
			var l := UiWidgets.label(str(row[i]), UiPalette.MUTED if i == 0 else UiPalette.text())
			if i > 0:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			g.add_child(l)


func _select(i: int) -> void:
	member_index = i
	refresh()


func _on_level_up() -> void:
	level_up_requested.emit(member_index)
	var host := get_parent()
	if host is UiScreenHost:
		(host as UiScreenHost).open("level_up", member_index)


func _on_inventory() -> void:
	var host := get_parent()
	if host is UiScreenHost:
		(host as UiScreenHost).open("inventory", member_index)


# --- Datenaufbereitung (statisch, testbar) ------------------------------------------------


static func unspent_points(c: Object) -> int:
	var n := 0
	for key in ["attribute_points", "skill_points"]:
		if key in c:
			n += int(c.get(key))
	return n


static func xp_for_next(c: Object) -> int:
	if c.has_method("xp_for_next_level"):
		return int(c.call("xp_for_next_level"))
	if c.has_method("xp_to_next_level"):
		return int(c.call("xp_to_next_level"))
	if "xp_next" in c:
		return int(c.get("xp_next"))
	return int(c.level) * 100


static func attribute_rows(c: Object) -> Array:
	var rows := []
	for attr: String in UiData.ATTRIBUTES:
		var base := int(c.attributes.get(attr, 0))
		var eff := UiData.attribute_value(c, attr)
		var text := str(eff) if eff == base else "%d (%+d)" % [eff, eff - base]
		rows.append([UiData.attribute_name(attr), text if eff != base else eff])
	return rows


static func derived_rows(c: Object) -> Array:
	var rows := []
	for stat: String in UiData.DERIVED:
		if not UiData.has_real_party() and stat in ["hit", "evasion", "crit", "carry"]:
			continue
		var v := int(c.get_stat(stat))
		if not UiData.has_real_party():
			for slot: String in c.equipment:
				var item := UiData.item_data(str(c.equipment[slot]))
				v += int(item.get("stats", {}).get(stat, 0))
		rows.append([UiData.DERIVED[stat], v])
	return rows


static func resistance_rows(c: Object) -> Array:
	var res: Dictionary = c.get("resistances") if c.get("resistances") is Dictionary else {}
	var rows := []
	var row := []
	for school: String in SCHOOLS:
		var v := int(res.get(school, 0))
		if not res.has(school):
			v = int(c.get_stat("resist_" + school)) + int(c.get_stat("res_" + school))
		row.append_array([SCHOOLS[school], "%d%%" % v])
		if row.size() == 4:
			rows.append(row)
			row = []
	return rows


static func skills_text(c: Object) -> String:
	var parts: PackedStringArray = []
	for skill: String in c.skills:
		parts.append("%s %s" % [UiData.skill_name(skill), c.skills[skill]])
	return ", ".join(parts) if not parts.is_empty() else "–"


static func equipment_text(c: Object) -> String:
	var lines: PackedStringArray = []
	for slot: String in UiData.slots():
		var item_id := str(c.equipment.get(slot, ""))
		if not item_id.is_empty():
			lines.append(
				"%s: %s" % [UiData.slot_name(slot), UiData.item_data(item_id).get("name", item_id)]
			)
	return "\n".join(lines) if not lines.is_empty() else "–"


static func status_text(c: Object) -> String:
	var effects: Dictionary = c.get("status") if c.get("status") is Dictionary else {}
	if not c.is_alive():
		return "[color=#%s]Bewusstlos/tot[/color]" % UiPalette.RED.to_html(false)
	var parts: PackedStringArray = []
	for effect_id: String in effects:
		var info := UiPalette.status_info(effect_id)
		parts.append("[color=#%s]%s[/color]" % [info[0].to_html(false), info[2]])
	return ", ".join(parts) if not parts.is_empty() else "Zustand: gut"
