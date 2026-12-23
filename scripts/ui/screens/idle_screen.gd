class_name UiIdleScreen
extends UiScreen
## Basis-/Idle-Screen (#22): Ressourcen mit Rate/Sekunde, Upgrade-Liste mit
## Kaufen und Fortschrittsbalken. Erreichbar aus Dungeon (Aktionsleiste „Basis“)
## und Hauptmenü. Daten: Idle-Autoload (docs/interfaces.md) bzw. UiMockIdle.
## Upgrades (optional): Idle.get_upgrades() -> [{id, name, level, max_level,
## cost: {res: n}, description}], Idle.buy_upgrade(id) -> bool.

var _res_grid: GridContainer
var _upg_list: VBoxContainer
var _res_labels: Dictionary = {}
var _upg_rows: Dictionary = {}
var _timer := 0.0
var _auto_btn: Button


func build() -> void:
	var root := make_window("Basis", Rect2(12, 8, 456, 254))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(140, 0)
	body.add_child(left)
	left.add_child(UiWidgets.label("Ressourcen", UiPalette.accent()))
	_res_grid = GridContainer.new()
	_res_grid.columns = 3
	_res_grid.add_theme_constant_override("h_separation", 6)
	left.add_child(_res_grid)
	left.add_child(UiWidgets.spacer())
	_auto_btn = UiWidgets.button("Auto-Erkundung", _start_auto)
	_auto_btn.name = "AutoExplore"
	left.add_child(_auto_btn)
	left.add_child(
		UiWidgets.label("Die Basis arbeitet weiter,\nauch bei beendetem Spiel.", UiPalette.MUTED)
	)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	right.add_child(UiWidgets.label("Ausbau", UiPalette.accent()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	_upg_list = VBoxContainer.new()
	_upg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upg_list.add_theme_constant_override("separation", 4)
	sc.add_child(_upg_list)


func refresh() -> void:
	_rebuild_resources()
	_rebuild_upgrades()
	_update_auto()


func _update_auto() -> void:
	var idle := UiData.idle()
	_auto_btn.visible = idle.has_method("start_auto_explore")
	if not _auto_btn.visible:
		return
	var reason := str(idle.can_auto_explore()) if idle.has_method("can_auto_explore") else ""
	_auto_btn.disabled = not reason.is_empty() or Game.map == null
	_auto_btn.tooltip_text = reason if not reason.is_empty() else "Gruppe erkundet selbstständig"


func _start_auto() -> void:
	var idle := UiData.idle()
	if idle.has_method("start_auto_explore") and idle.start_auto_explore():
		var host := get_parent() as UiScreenHost
		if host:
			host.close_all()
		else:
			close()


func _process(delta: float) -> void:
	if not is_open:
		return
	if not UiData.has_real_idle():
		UiData.idle().tick(delta)  # Mock simuliert den Tick selbst
	_timer += delta
	if _timer >= 0.25:
		_timer = 0.0
		update_values()


static func resources_of(idle: Object) -> Dictionary:
	return idle.resources if idle and "resources" in idle else {}


static func rates_of(idle: Object) -> Dictionary:
	return idle.rates if idle and "rates" in idle and idle.rates is Dictionary else {}


static func upgrades_of(idle: Object) -> Array:
	if idle and idle.has_method("get_upgrades"):
		return idle.get_upgrades()
	if idle and "engine" in idle and idle.engine:
		var eng: Object = idle.engine
		var out := []
		for uid: String in eng.upgrade_order:
			var d: Dictionary = eng.upgrade_defs[uid]
			(
				out
				. append(
					{
						"id": uid,
						"name": d.get("name", uid),
						"description": d.get("description", ""),
						"level": eng.upgrade_level(uid),
						"max_level": int(d.get("max_level", 0)),
						"cost": idle.upgrade_cost(uid),
					}
				)
			)
		return out
	return []


## Ressourcen-IDs in Anzeigereihenfolge.
static func resource_order(idle: Object) -> Array:
	if idle and "engine" in idle and idle.engine and not idle.engine.resource_order.is_empty():
		return Array(idle.engine.resource_order)
	return resources_of(idle).keys()


## Kann das Upgrade gekauft werden? (Idle.can_buy, sonst aus Kosten berechnet)
static func can_afford(idle: Object, upgrade: Dictionary) -> bool:
	if idle.has_method("can_buy_upgrade"):
		return bool(idle.can_buy_upgrade(str(upgrade.get("id", ""))))
	if idle.has_method("can_buy"):
		return bool(idle.can_buy(str(upgrade.get("id", ""))))
	if int(upgrade.get("level", 0)) >= int(upgrade.get("max_level", 999999)):
		return false
	var res := resources_of(idle)
	var cost: Dictionary = upgrade.get("cost", {})
	for r: String in cost:
		if float(res.get(r, 0.0)) < float(cost[r]):
			return false
	return true


static func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for r: String in cost:
		parts.append("%s %s" % [UiWidgets.format_amount(float(cost[r])), UiData.resource_name(r)])
	return ", ".join(parts)


func _rebuild_resources() -> void:
	for child in _res_grid.get_children():
		child.queue_free()
	_res_labels.clear()
	for r: String in resource_order(UiData.idle()):
		_res_grid.add_child(UiWidgets.label(UiData.resource_name(r), UiPalette.MUTED))
		var amount := UiWidgets.label("", UiPalette.text())
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.custom_minimum_size = Vector2(36, 0)
		_res_grid.add_child(amount)
		var rate := UiWidgets.label("", UiPalette.GREEN)
		_res_grid.add_child(rate)
		_res_labels[r] = [amount, rate]
	update_values()


func _rebuild_upgrades() -> void:
	for child in _upg_list.get_children():
		child.queue_free()
	_upg_rows.clear()
	var idle := UiData.idle()
	var upgrades := upgrades_of(idle)
	if upgrades.is_empty():
		_upg_list.add_child(UiWidgets.label("Noch keine Ausbauten verfügbar.", UiPalette.MUTED))
		return
	for u: Dictionary in upgrades:
		var panel := PanelContainer.new()
		_upg_list.add_child(panel)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		panel.add_child(vb)
		var head := HBoxContainer.new()
		vb.add_child(head)
		var title := UiWidgets.label("", UiPalette.accent())
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		var buy := UiWidgets.button("Kaufen", buy.bind(str(u.get("id", ""))))
		buy.name = "Buy_%s" % u.get("id", "")
		head.add_child(buy)
		var desc := UiWidgets.label(str(u.get("description", "")), UiPalette.MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(desc)
		var bar := UiWidgets.bar(UiPalette.TEAL, 3)
		vb.add_child(bar)
		var cost := UiWidgets.label("")
		vb.add_child(cost)
		_upg_rows[str(u.get("id", ""))] = {"title": title, "buy": buy, "bar": bar, "cost": cost}
	update_values()


func update_values() -> void:
	var idle := UiData.idle()
	var res := resources_of(idle)
	var rates := rates_of(idle)
	for r: String in _res_labels:
		var labels: Array = _res_labels[r]
		labels[0].text = UiWidgets.format_amount(float(res.get(r, 0.0)))
		var rate := float(rates.get(r, 0.0))
		labels[1].text = "+%s/s" % UiWidgets.format_amount(rate) if rate != 0.0 else ""
	for u: Dictionary in upgrades_of(idle):
		var row: Dictionary = _upg_rows.get(str(u.get("id", "")), {})
		if row.is_empty():
			continue
		var lvl := int(u.get("level", 0))
		var max_lvl := int(u.get("max_level", 0))
		row.title.text = (
			"%s  (Stufe %d%s)"
			% [u.get("name", u.get("id", "?")), lvl, "/%d" % max_lvl if max_lvl > 0 else ""]
		)
		row.bar.max_value = maxi(1, max_lvl)
		row.bar.value = lvl
		row.bar.visible = max_lvl > 0
		var maxed := max_lvl > 0 and lvl >= max_lvl
		row.cost.text = "Maximal ausgebaut" if maxed else "Kosten: " + cost_text(u.get("cost", {}))
		row.buy.disabled = maxed or not can_afford(idle, u)


func buy(upgrade_id: String) -> bool:
	var idle := UiData.idle()
	if not idle.has_method("buy_upgrade"):
		return false
	var ok := bool(idle.buy_upgrade(upgrade_id))
	if ok:
		Events.log_message("Ausbau verbessert.", "info")
	update_values()
	return ok
