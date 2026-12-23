class_name UiInventoryScreen
extends UiScreen
## Inventar & Ausrüstung (#18): Charakter-Reiter, Paperdoll (9 Plätze),
## gemeinsames Party-Inventar (Raster 8×5), Drag & Drop oder Klick,
## Item-Tooltips mit Vergleich, Benutzen/Ausrüsten/Ablegen/(Verkaufen).

const COLS := 8
const ROWS := 5
## Paperdoll-Anordnung echter Slots (ItemDB.SLOTS): Slot -> Position im Panel
const DOLL_REAL := {
	"head": Vector2(52, 0),
	"accessory": Vector2(86, 0),
	"weapon": Vector2(18, 30),
	"body": Vector2(52, 30),
	"offhand": Vector2(86, 30),
	"hands": Vector2(18, 62),
	"feet": Vector2(52, 90),
}
## Paperdoll-Anordnung der Mock-Slots
const DOLL := {
	"head": Vector2(52, 0),
	"amulet": Vector2(86, 0),
	"hand_r": Vector2(18, 30),
	"body": Vector2(52, 30),
	"hand_l": Vector2(86, 30),
	"legs": Vector2(52, 60),
	"ring_1": Vector2(18, 88),
	"feet": Vector2(52, 90),
	"ring_2": Vector2(86, 88),
}

var member_index := 0
## Händler-Modus: Verkaufen-Button sichtbar
var shop_mode := false
var selected_slot: UiItemSlot = null

var _tabs: HBoxContainer
var _doll: Control
var _equip_slots: Dictionary = {}
var _grid: GridContainer
var _inv_slots: Array[UiItemSlot] = []
var _stats: Label
var _info: RichTextLabel
var _gold: Label
var _btn_use: Button
var _btn_equip: Button
var _btn_drop: Button
var _btn_sell: Button
var _page := 0
var _page_label: Label


func build() -> void:
	var root := make_window("Inventar & Ausrüstung", Rect2(12, 8, 456, 254))
	# Gold und Last in der Titelzeile, damit das Raster die ganze Höhe bekommt
	_gold = UiWidgets.label("", UiPalette.GOLD)
	var title_bar := root.get_node("TitleBar")
	title_bar.add_child(_gold)
	title_bar.move_child(_gold, 1)
	# Reiter links, Seitenwahl rechts: unter dem Raster reicht die Breite dafür nicht
	var tab_row := HBoxContainer.new()
	root.add_child(tab_row)
	_tabs = HBoxContainer.new()
	tab_row.add_child(_tabs)
	tab_row.add_child(UiWidgets.spacer())
	tab_row.add_child(UiWidgets.button("<", func() -> void: _turn_page(-1), "Vorherige Seite"))
	_page_label = UiWidgets.label("1")
	tab_row.add_child(_page_label)
	tab_row.add_child(UiWidgets.button(">", func() -> void: _turn_page(1), "Nächste Seite"))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	root.add_child(body)
	# Links: Paperdoll + Werte
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(130, 0)
	body.add_child(left)
	_doll = Control.new()
	_doll.custom_minimum_size = Vector2(130, 118)
	left.add_child(_doll)
	_build_doll()
	_stats = UiWidgets.label("")
	_stats.name = "Stats"
	left.add_child(_stats)
	# Rechts: Raster, Info, Buttons
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 1)
	right.add_child(_grid)
	for i in COLS * ROWS:
		var s := _make_slot("inventory", i)
		_grid.add_child(s)
		_inv_slots.append(s)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.custom_minimum_size = Vector2(0, 44)
	_info.add_theme_font_size_override("normal_font_size", UiThemeBuilder.base_size() - 1)
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.scroll_active = false
	right.add_child(_info)
	var buttons := HBoxContainer.new()
	right.add_child(buttons)
	_btn_use = UiWidgets.button("Benutzen", use_selected, "Item benutzen (Rechtsklick)")
	_btn_equip = UiWidgets.button("Ausrüsten", equip_selected, "Ausrüsten / Ablegen")
	_btn_drop = UiWidgets.button("Wegwerfen", drop_selected)
	_btn_sell = UiWidgets.button("Verkaufen", sell_selected)
	for b in [_btn_use, _btn_equip, _btn_drop, _btn_sell]:
		buttons.add_child(b)
	Events.party_changed.connect(_refresh_if_open)
	Events.character_changed.connect(func(_c: Object) -> void: _refresh_if_open())


## Ausrüstungsplätze passend zu den aktiven Slots (echt oder Mock) anlegen.
func _build_doll() -> void:
	var layout: Dictionary = DOLL_REAL if UiData.has_real_party() else DOLL
	if _equip_slots.size() == layout.size() and _equip_slots.has(layout.keys()[0]):
		return
	for s: Node in _equip_slots.values():
		s.queue_free()
	_equip_slots.clear()
	for slot: String in layout:
		var s := _make_slot("equip", slot)
		s.placeholder = UiData.slot_name(slot)
		s.position = layout[slot]
		_doll.add_child(s)
		_equip_slots[slot] = s


## arg: Charakter-Index oder {"member": int, "shop": bool}
func setup(arg: Variant) -> void:
	if arg is Dictionary:
		member_index = int(arg.get("member", 0))
		shop_mode = bool(arg.get("shop", false))
	else:
		member_index = int(arg)
		shop_mode = false


func close() -> void:
	shop_mode = false
	super.close()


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
	_build_doll()
	_rebuild_tabs()
	var c := current_character()
	for slot: String in _equip_slots:
		var s: UiItemSlot = _equip_slots[slot]
		s.set_item(str(c.equipment.get(slot, "")) if c else "")
	var items := UiData.inventory_items()
	var pages := maxi(1, ceili(float(items.size()) / (COLS * ROWS)))
	_page = clampi(_page, 0, pages - 1)
	_page_label.text = "%d/%d" % [_page + 1, pages]
	for i in _inv_slots.size():
		var idx := _page * COLS * ROWS + i
		_inv_slots[i].slot_id = idx
		if idx < items.size():
			_inv_slots[i].set_item(items[idx].id, items[idx].count)
		else:
			_inv_slots[i].set_item("")
	_gold.text = "%d Gold" % UiData.gold()
	var party := UiData.party()
	if party.has_method("total_weight") and party.has_method("carry_capacity"):
		var w := float(party.total_weight())
		var cap := int(party.carry_capacity())
		_gold.text += "  Last %s/%d" % [UiWidgets.format_amount(w), cap]
		_gold.add_theme_color_override("font_color", UiPalette.RED if w > cap else UiPalette.GOLD)
	if selected_slot and selected_slot.item_id.is_empty():
		_select(null)
	_update_stats(c)
	_update_info()


func _rebuild_tabs() -> void:
	for child in _tabs.get_children():
		child.queue_free()
	var members := UiData.members()
	for i in members.size():
		var b := UiWidgets.button(str(members[i].display_name), select_member.bind(i))
		b.toggle_mode = true
		b.button_pressed = i == member_index
		b.name = "Tab%d" % i
		_tabs.add_child(b)


func select_member(i: int) -> void:
	member_index = i
	_select(null)
	refresh()


func _update_stats(c: Object) -> void:
	if c == null:
		_stats.text = ""
		return
	var lines: PackedStringArray = []
	lines.append("%s, %s %d" % [c.display_name, UiData.class_name_of(c), int(c.level)])
	for stat: String in ["attack", "defense", "speed"]:
		lines.append(
			"%s: %d" % [UiData.DERIVED[stat], int(c.get_stat(stat)) + _equip_bonus(c, stat)]
		)
	_stats.text = "\n".join(lines)


## Summe der Ausrüstungswerte (falls get_stat sie noch nicht enthält: Mock).
func _equip_bonus(c: Object, stat: String) -> int:
	if UiData.has_real_party():
		return 0
	var total := 0
	for slot: String in c.equipment:
		total += int(UiData.item_data(str(c.equipment[slot])).get("stats", {}).get(stat, 0))
	return total


func _update_info() -> void:
	var c := current_character()
	var has := selected_slot != null and not selected_slot.item_id.is_empty()
	var item := UiData.item_data(selected_slot.item_id) if has else {}
	var in_inv := has and selected_slot.kind == "inventory"
	_btn_use.disabled = not (in_inv and UiInventoryLogic.can_use(item))
	_btn_equip.disabled = not has or (in_inv and str(item.get("slot", "")).is_empty())
	_btn_equip.text = "Ablegen" if has and not in_inv else "Ausrüsten"
	_btn_drop.disabled = not in_inv
	_btn_sell.visible = shop_mode
	_btn_sell.disabled = not in_inv or int(item.get("value", 0)) <= 1
	if not has:
		_info.text = (
			"[color=#%s]Item wählen oder ziehen. Rechtsklick = benutzen/ausrüsten.[/color]"
			% (UiPalette.MUTED.to_html(false))
		)
		return
	var text := tooltip_for(selected_slot)
	if in_inv and c and not str(item.get("slot", "")).is_empty():
		var problem := UiInventoryLogic.equip_problem(c, item)
		if not problem.is_empty():
			text += "\n[color=#%s]%s[/color]" % [UiPalette.RED.to_html(false), problem]
	_info.text = text.replace("\n", " · ")


func _make_slot(kind: String, slot_id: Variant) -> UiItemSlot:
	var s := UiItemSlot.new()
	s.kind = kind
	s.slot_id = slot_id
	s.handler = self
	s.name = "%s_%s" % [kind, slot_id]
	s.clicked.connect(_on_slot_clicked)
	s.activated.connect(_on_slot_activated)
	return s


func _select(s: UiItemSlot) -> void:
	if selected_slot and is_instance_valid(selected_slot):
		selected_slot.selected = false
		selected_slot.queue_redraw()
	selected_slot = s
	if s:
		s.selected = true
		s.queue_redraw()
	_update_info()


func _on_slot_clicked(s: UiItemSlot) -> void:
	var c := current_character()
	# Klick-Alternative zu Drag & Drop: Auswahl im Inventar -> Klick auf Ausrüstungsplatz
	if selected_slot and selected_slot != s and s.kind == "equip" and c:
		var data := {
			"kind": selected_slot.kind,
			"slot_id": selected_slot.slot_id,
			"item_id": selected_slot.item_id
		}
		if can_drop(s, data):
			handle_drop(s, data)
			return
	if selected_slot == s or s.item_id.is_empty():
		_select(null)
	else:
		_select(s)


func _on_slot_activated(s: UiItemSlot) -> void:
	if s.item_id.is_empty():
		return
	_select(s)
	var item := UiData.item_data(s.item_id)
	if s.kind == "equip":
		equip_selected()
	elif UiInventoryLogic.can_use(item):
		use_selected()
	elif not str(item.get("slot", "")).is_empty():
		equip_selected()


func use_selected() -> void:
	var c := current_character()
	if c and selected_slot and selected_slot.kind == "inventory":
		UiInventoryLogic.use_item(c, selected_slot.item_id)
		refresh()


func equip_selected() -> void:
	var c := current_character()
	if c == null or selected_slot == null or selected_slot.item_id.is_empty():
		return
	if selected_slot.kind == "equip":
		UiInventoryLogic.unequip(c, str(selected_slot.slot_id))
	else:
		var item := UiData.item_data(selected_slot.item_id)
		var problem := UiInventoryLogic.equip_problem(c, item)
		if not problem.is_empty():
			Events.log_message(problem, "warning")
			UiWidgets.sound("ui_error")
			return
		UiInventoryLogic.equip(c, selected_slot.item_id)
	_select(null)
	refresh()


func drop_selected() -> void:
	if selected_slot == null or selected_slot.kind != "inventory":
		return
	var item_id := selected_slot.item_id
	var dlg := UiConfirm.ask(self, "%s wegwerfen?" % UiData.item_data(item_id).get("name", item_id))
	if await dlg.answered:
		UiInventoryLogic.drop_item(item_id)
		_select(null)
		refresh()


func sell_selected() -> void:
	if selected_slot and selected_slot.kind == "inventory":
		UiInventoryLogic.sell_item(selected_slot.item_id)
		_select(null)
		refresh()


func _turn_page(delta: int) -> void:
	_page += delta
	_select(null)
	refresh()


# --- Handler für UiItemSlot -----------------------------------------------------------


func tooltip_for(s: UiItemSlot) -> String:
	if s.item_id.is_empty():
		return UiData.slot_name(str(s.slot_id)) if s.kind == "equip" else ""
	var item := UiData.item_data(s.item_id)
	var compare := {}
	var c := current_character()
	if s.kind == "inventory" and c and not str(item.get("slot", "")).is_empty():
		var slot := UiInventoryLogic.default_slot(c, item)
		var equipped := str(c.equipment.get(slot, ""))
		if not equipped.is_empty():
			compare = UiData.item_data(equipped)
		elif not slot.is_empty():
			compare = {"stats": {}}
	return UiTooltip.item_text(item, compare)


func can_drop(target: UiItemSlot, data: Dictionary) -> bool:
	var c := current_character()
	if c == null or target == null:
		return false
	var item := UiData.item_data(str(data.get("item_id", "")))
	if target.kind == "equip":
		var slot := str(target.slot_id)
		if data.kind == "equip":
			return UiInventoryLogic.slot_accepts(slot, item) and data.slot_id != target.slot_id
		return UiInventoryLogic.equip_problem(c, item, slot).is_empty()
	# Ziel Inventar: nur Ablegen von Ausrüstung
	return data.kind == "equip"


func handle_drop(target: UiItemSlot, data: Dictionary) -> void:
	var c := current_character()
	if not can_drop(target, data):
		return
	if target.kind == "equip":
		if data.kind == "equip":
			UiInventoryLogic.move_equipped(c, str(data.slot_id), str(target.slot_id))
		else:
			UiInventoryLogic.equip(c, str(data.item_id), str(target.slot_id))
	else:
		UiInventoryLogic.unequip(c, str(data.slot_id))
	_select(null)
	refresh()
