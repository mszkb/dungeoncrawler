class_name CombatUI
extends Control
## Kampf-UI (#38): Overlay über Dungeon-Viewport, Party-Leiste und Log. Im Spiel (#72)
## setzt GameLayout die Rechtecke: Gegner in der Mitte, Befehlsmenü und Log im unteren
## Rand (`menu_rect`, `log_rect`), Party-Felder über den Party-Slots (`party_rect_for`).
##
## - Gegner-Sprites mit HP-Balken, Treffer-Flash und aufsteigenden
##   Schadenszahlen (Frame-Zähler, ganzzahlige Pixelschritte – keine Tweens)
## - Befehlsmenü pro Charakter, Zauber-/Item-Untermenü, Zielauswahl per
##   Pfeiltasten/Enter oder Klick, Esc = zurück
## - Rundenanzeige, Kampf-Log (auch über Events.log_message), Auto-Kampf (T)
##
## Blendet sich selbst bei Events.combat_started ein und meldet sich als
## Combat.presenter an. Als Hauptszene gestartet zeigt sie eine Demo-Begegnung
## mit Mock-Party vor einer DungeonView.

enum Phase { HIDDEN, INPUT, TARGET, PLAYBACK, DONE }

const EVENT_DELAY := 0.55
const FAST_DELAY := 0.12
const AUTO_ROUND_DELAY := 0.35
const NUMBER_FRAMES := 45
const FLASH_FRAMES := 8
const ACTION_NAMES := {
	"attack": "Angriff",
	"defend": "Verteidigen",
	"spell": "Zauber",
	"item": "Item",
	"skill": "Fähigkeit",
	"flee": "Fliehen",
	"wait": "Warten",
}
# Palette Resurrect 64
const C_PANEL := Color("2e222fdd")
## Deckend für Bereiche, die UI-Elemente des Layouts überdecken (Party-Leiste, Log).
const C_PANEL_SOLID := Color("2e222f")
const C_PANEL_LIGHT := Color("3e3546")
const C_TEXT := Color("ffffff")
const C_DIM := Color("9babb2")
const C_GOLD := Color("f9c22b")
const C_RED := Color("e83b3b")
const C_GREEN := Color("1ebc73")
const C_BLUE := Color("4d9be6")
const C_DARK := Color("2e222f")

@export var view_rect := Rect2(8, 8, 320, 200)
@export var party_rect := Rect2(336, 8, 136, 200)
@export var log_rect := Rect2(4, 212, 472, 54)
## Befehlsmenü; leer = unten in `view_rect` (eigenständiger Start).
@export var menu_rect := Rect2()
## Einträge je Spalte im Befehlsmenü (8 Einträge insgesamt).
@export var menu_rows := 4
## Belegte Spalten und Titel im Befehlsmenü waagrecht zentrieren (#84).
@export var menu_centered := false
## Demo-Begegnung, wenn die Szene eigenständig gestartet wird.
@export var demo_group := "cellar_bats"
## Im Spielrahmen (GameLayout): Felder ohne eigene Rahmen, Name steht schon im Slot.
var frameless := false
## Optional: Rechteck pro Party-Einheit (Callable(CombatUnit) -> Rect2), z. B. die
## Party-Slots des Layouts. Leeres Rechteck/ungültig = untereinander in `party_rect`.
var party_rect_for: Callable = Callable()

var phase: int = Phase.HIDDEN
var engine: CombatEngine = null

var _enemy_layer: Control
var _bar_layer: Control
var _fx_layer: Control
var _enemy_nodes: Dictionary = {}
var _anim := CombatAnim.new()
var _party_nodes: Dictionary = {}
var _shown_hp: Dictionary = {}
var _menu_panel: Panel
var _menu_title: Label
var _menu_labels: Array[Label] = []
var _menu_items: Array[Dictionary] = []
var _menu_index := 0
var _menu_mode := "main"
var _actor: CombatUnit = null
var _pending_cmd: Dictionary = {}
var _pending_type := ""
var _targets: Array[CombatUnit] = []
var _target_index := 0
var _round_label: Label
var _auto_label: Label
var _log_label: Label
var _result_label: Label
var _log_lines: PackedStringArray = []
var _events: Array = []
var _event_timer := 0.0
var _fast := false
var _numbers: Array[Dictionary] = []
var _flashes: Dictionary = {}
var _standalone := false
var _last_round := -1
var _target_view: CombatTargetView
## Zeilenhöhe der Theme-Schrift (Projekt-Theme ui/theme.tres); Layout richtet sich danach.
var _lh := 12
var _max_log := 4


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	visible = false
	Events.combat_started.connect(_on_combat_started)
	Events.combat_ended.connect(_on_combat_ended)
	Combat.round_ready.connect(_on_round_ready)
	if get_tree().current_scene == self:
		_start_standalone.call_deferred()
	elif Combat.in_combat():
		_on_combat_started(Combat.encounter)


func _exit_tree() -> void:
	if Combat.presenter == self:
		Combat.presenter = null
		Spells.defer_combat_feedback = false


# --- Aufbau -------------------------------------------------------------------------------


## Zeilenhöhe der geerbten Label-Schrift (keine festen Fonts/Größen in der Kampf-UI).
func _measure_font() -> void:
	var f := get_theme_font("font", "Label")
	var sz := get_theme_font_size("font_size", "Label")
	if f != null:
		_lh = maxi(8, ceili(f.get_height(sz)))
	_max_log = maxi(2, int((log_rect.size.y - 2) / _lh))


func _menu_height() -> int:
	return _lh * 5 + 4


func _build() -> void:
	_measure_font()
	add_child(CombatStage.backdrop(view_rect))
	_enemy_layer = Control.new()
	_enemy_layer.name = "Enemies"
	_enemy_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_layer.position = view_rect.position
	_enemy_layer.size = view_rect.size
	add_child(_enemy_layer)
	_enemy_layer.clip_contents = true  # Riesen ragen aus dem Bild
	_bar_layer = _enemy_layer.duplicate()
	_bar_layer.name = "EnemyBars"
	add_child(_bar_layer)

	_round_label = _label(self, view_rect.position + Vector2(4, 2), C_GOLD)
	_auto_label = _label(self, view_rect.position + Vector2(view_rect.size.x - 124, 2), C_DIM)
	_auto_label.size = Vector2(120, _lh)
	_auto_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_auto_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_auto_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_auto_label.gui_input.connect(_on_auto_label_input)
	CombatWinCheat.attach(_auto_label, _win_now)
	CombatUiWidgets.outline([_round_label, _auto_label], C_DARK)

	var mh := _menu_height()
	var mr := Rect2(view_rect.position.x, view_rect.end.y - mh, view_rect.size.x, mh)
	if menu_rect.has_area():
		mr = menu_rect
	_menu_panel = _panel(mr, menu_rect.has_area())
	_menu_panel.name = "MenuPanel"
	_menu_title = _label(_menu_panel, Vector2(4, 1), C_GOLD)
	_menu_title.size = Vector2(mr.size.x - 8, _lh)
	var cols := ceili(8.0 / menu_rows)
	var col_w := mini(156, int((mr.size.x - 16) / cols))
	_menu_title.clip_text = true
	for i in 8:
		var col := i / menu_rows
		var row := i % menu_rows
		var l := _label(_menu_panel, Vector2(8 + col * col_w, 2 + _lh * (row + 1)), C_TEXT)
		l.size = Vector2(col_w - 6, _lh)
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_on_menu_label_input.bind(i))
		_menu_labels.append(l)

	var log_panel := _panel(log_rect, true)
	log_panel.name = "LogPanel"
	_log_label = _label(log_panel, Vector2(4, 1), C_TEXT)
	_log_label.size = log_rect.size - Vector2(8, 2)
	_log_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_log_label.clip_text = true

	_result_label = _label(self, Vector2.ZERO, C_GOLD)
	ResultBand.style(_result_label, view_rect, _lh)

	_fx_layer = Control.new()
	_fx_layer.name = "Fx"
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fx_layer)
	_target_view = CombatTargetView.new(view_rect, _lh)
	_fx_layer.add_child(_target_view)


func _label(parent: Node, pos: Vector2, color: Color) -> Label:
	return CombatUiWidgets.label(parent, pos, color)


func _panel(rect: Rect2, solid := false) -> Panel:
	var variation := &"CombatPanelSolid" if solid else &"CombatPanel"
	return CombatUiWidgets.panel(self, rect, &"FieldInset" if frameless else variation)


func _bar(parent: Node, rect: Rect2, color: Color) -> Array[ColorRect]:
	return CombatUiWidgets.bar(parent, rect, color, C_DARK)


# --- Kampf binden -----------------------------------------------------------------------------


func _start_standalone() -> void:
	_standalone = true
	var bg := ColorRect.new()
	bg.color = C_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	var view_scene := load("res://scenes/dungeon/dungeon_view.tscn") as PackedScene
	if view_scene != null:
		var view := view_scene.instantiate() as Control
		view.position = view_rect.position
		view.size = view_rect.size
		add_child(view)
		move_child(view, 1)
		Game.load_map("test_16", Vector2i(1, 5), Dir.S)
	Game.mode = Game.Mode.EXPLORE
	Combat.start_encounter({"group": demo_group, "source": "map", "entity_id": "demo"})


func _on_combat_started(_encounter: Dictionary) -> void:
	engine = Combat.engine
	if engine == null:
		return
	Combat.presenter = self
	Spells.defer_combat_feedback = true
	visible = true
	phase = Phase.HIDDEN
	_last_round = -1
	_log_lines.clear()
	_result_label.text = ""
	_result_label.hide()
	_shown_hp.clear()
	for u in engine.all_units():
		_shown_hp[u.id] = u.hp
	_build_enemies()
	_build_party()
	_add_log("Kampf! %s" % _enemy_summary())
	for line in CombatModifiers.summary_lines():
		_add_log(line)
	_on_round_ready(engine.round_number)


func _on_combat_ended(_result: Dictionary) -> void:
	_hide()


func _hide() -> void:
	phase = Phase.HIDDEN
	visible = false
	engine = null
	if Combat.presenter == self:
		Combat.presenter = null
		Spells.defer_combat_feedback = false
	for n in _enemy_layer.get_children():
		n.queue_free()
	for c in _party_nodes.values():
		c["panel"].queue_free()
	_party_nodes.clear()
	_enemy_nodes.clear()
	_anim.clear()


func _enemy_summary() -> String:
	var counts := {}
	var order: Array = []
	for e in engine.enemies:
		var base := str(e.data.get("name", e.display_name))
		if not counts.has(base):
			order.append(base)
		counts[base] = int(counts.get(base, 0)) + 1
	var parts: PackedStringArray = []
	for n in order:
		parts.append("%d× %s" % [counts[n], n] if counts[n] > 1 else str(n))
	return ", ".join(parts)


func _build_enemies() -> void:
	for n in _enemy_layer.get_children():
		n.queue_free()
	_enemy_nodes.clear()
	_anim.clear()
	var menu_h := 0 if menu_rect.has_area() else _menu_height()
	var bottom := view_rect.size.y - menu_h - 6
	for p: Array in CombatEnemy.line_up(engine.enemies, view_rect.size, bottom):
		_add_enemy_node(p[0], p[1])


func _add_enemy_node(e: CombatUnit, spot: CombatStage.Spot) -> void:
	var bar := _bar(_bar_layer, spot.bar, C_RED)
	var root := CombatEnemy.new(CombatEnemy.texture_of(e), spot, bar[0], bar[1])
	root.gui_input.connect(_on_enemy_input.bind(e.id))
	_enemy_layer.add_child(root)
	# Farbton: für Platzhalter und für Monster, die ein ähnliches Sprite leihen.
	var tint := Color(str(e.data.get("tint", "white")))
	var base_col := tint * Color(spot.shade, spot.shade, spot.shade)
	root.sprite.modulate = base_col
	_anim.add(e, root.sprite)
	_enemy_nodes[e.id] = {
		"root": root, "sprite": root.sprite, "bar": bar[1], "color": base_col, "tint": tint
	}
	_update_enemy(e.id)


func _build_party() -> void:
	for c in _party_nodes.values():
		c["panel"].queue_free()
	_party_nodes.clear()
	var h := mini(_lh * 4 + 1, int(party_rect.size.y / maxi(1, engine.party.size())))
	for i in engine.party.size():
		var u := engine.party[i]
		var rect := Rect2(
			party_rect.position + Vector2(0, i * h), Vector2(party_rect.size.x, h - 1)
		)
		if party_rect_for.is_valid():
			var r: Variant = party_rect_for.call(u)
			if r is Rect2 and (r as Rect2).has_area():
				rect = r
		var p := _panel(rect, true)
		h = int(rect.size.y) + 1
		var w := rect.size.x
		var ins := CombatUiWidgets.inset_for(p)
		var bw := int(w - 2 * ins.x) - 2
		# Im Spielrahmen ist nur Platz für eine Textzeile und zwei flache Balken
		var bar_y := _lh - 1.0 - ins.y if frameless else _lh + 1.0
		var bar_step := 10 if frameless else _lh
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(_on_party_input.bind(u.id))
		var name_l := _label(p, Vector2(3, -ins.y - 1), C_TEXT)
		name_l.size = Vector2(w - 40, _lh)
		name_l.clip_text = true
		var status_l := _label(p, Vector2(w - 40, -ins.y - 1), C_RED)
		status_l.size = Vector2(37 - 2 * ins.x, _lh)
		status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var hp_bar := _bar(p, Rect2(1, bar_y, bw, 9), UiPalette.RED.darkened(0.25))
		var hp_l := CombatUiWidgets.bar_label(hp_bar[0])
		var mp_bar := _bar(p, Rect2(1, bar_y + bar_step, bw, 9), UiPalette.BLUE.darkened(0.25))
		var mp_l := CombatUiWidgets.bar_label(mp_bar[0])
		# Befehlszeile: eigene Zeile, wenn Platz ist, sonst statt der MP-Zeile.
		var cmd_shares := h < _lh * 4
		var cmd_l := _label(p, Vector2(3, _lh * (2 if cmd_shares else 3)), C_GOLD)
		cmd_l.size = Vector2(w - 6, _lh)
		cmd_l.clip_text = true
		mp_bar[0].visible = u.mp_max > 0
		_party_nodes[u.id] = {
			"panel": p,
			"name": name_l,
			"status": status_l,
			"hp_bar": hp_bar[1],
			"hp": hp_l,
			"mp_bar": mp_bar[1],
			"mp": mp_l,
			"cmd": cmd_l,
			"cmd_shares": cmd_shares,
			"bw": bw,
		}
	move_child(_fx_layer, -1)
	_update_party()


func _update_enemy(unit_id: String) -> void:
	var n: Dictionary = _enemy_nodes.get(unit_id, {})
	var u := engine.get_unit(unit_id) if engine else null
	if n.is_empty() or u == null:
		return
	var hp := int(_shown_hp.get(unit_id, u.hp))
	var bar: ColorRect = n["bar"]
	bar.size.x = roundi(bar.get_parent().size.x * clampf(float(hp) / maxf(1.0, u.hp_max), 0, 1))
	n["root"].visible = hp > 0


func _update_party() -> void:
	if engine == null:
		return
	for u in engine.party:
		var n: Dictionary = _party_nodes.get(u.id, {})
		if n.is_empty():
			continue
		var hp := int(_shown_hp.get(u.id, u.hp))
		n["name"].text = u.display_name
		var ratio := clampf(float(hp) / maxf(1.0, u.hp_max), 0, 1)
		var bw: int = n.get("bw", 60)
		n["hp_bar"].size.x = roundi(bw * ratio)
		n["hp"].text = "%d / %d" % [hp, u.hp_max]
		n["mp_bar"].size.x = roundi(bw * clampf(float(u.mp) / maxf(1.0, u.mp_max), 0, 1))
		n["mp"].text = "%d / %d" % [u.mp, u.mp_max]
		var icons := ""
		for sid in u.status:
			icons += CombatStatus.icon_char(str(sid))
		n["status"].text = icons
		var cmd := engine.get_command(u.id)
		var show_cmd := phase in [Phase.INPUT, Phase.TARGET] and not cmd.is_empty()
		n["cmd"].text = _command_text(cmd) if show_cmd else ""
		var hide_mp: bool = show_cmd and n["cmd_shares"]
		n["mp_bar"].get_parent().visible = u.mp_max > 0 and not hide_mp
		var active := u == _actor and phase in [Phase.INPUT, Phase.TARGET]
		var targeted := phase == Phase.TARGET and _current_target() == u
		var col := C_GOLD if active else (C_GREEN if targeted else C_TEXT)
		if not u.is_alive():
			col = C_DIM
		n["name"].add_theme_color_override("font_color", col)
		var var_name := &"CombatPanelActive" if active else &"CombatPanelSolid"
		if frameless:
			CombatUiWidgets.frameless_row(n, active, targeted)
			var_name = &"FieldActive" if active else &"FieldInset"
		(n["panel"] as Panel).theme_type_variation = var_name


func _command_text(cmd: Dictionary) -> String:
	var a := str(cmd.get("action", ""))
	var s := "> " + str(ACTION_NAMES.get(a, a))
	if a == "spell":
		s = "> " + str(engine.spell_info(str(cmd.get("spell", ""))).get("name", "Zauber"))
	elif a == "item":
		s = "> " + str(CombatData.item(str(cmd.get("item", ""))).get("name", "Item"))
	elif a == "skill":
		s = "> " + str(engine.skill_info(str(cmd.get("skill", ""))).get("name", "Fähigkeit"))
	var t := engine.get_unit(str(cmd.get("target", "")))
	if t != null and a in ["attack", "spell", "item", "skill"]:
		s += " " + t.display_name
	return s


# --- Befehlseingabe ---------------------------------------------------------------------------


func _on_round_ready(round_number: int) -> void:
	if engine == null or engine != Combat.engine:
		return
	var cond := CombatModifiers.conditions_text()
	_round_label.text = "Runde %d%s" % [round_number, (" · " + cond) if not cond.is_empty() else ""]
	_refresh_auto_label()
	# Während des Abspielens übernimmt _after_playback die nächste Eingabe.
	if phase == Phase.PLAYBACK:
		return
	if phase in [Phase.INPUT, Phase.TARGET] and round_number == _last_round:
		return
	_last_round = round_number
	if Combat.auto_mode:
		phase = Phase.PLAYBACK
		_menu_panel.visible = false
		_event_timer = AUTO_ROUND_DELAY
		_events = []
		return
	_next_actor()


func _next_actor() -> void:
	var pending := engine.pending_units()
	if pending.is_empty():
		_resolve()
		return
	_actor = pending[0]
	phase = Phase.INPUT
	_open_menu("main")


func _open_menu(mode: String) -> void:
	_menu_mode = mode
	_menu_items.clear()
	_menu_index = 0
	match mode:
		"main":
			var acts := engine.available_actions(_actor)
			for a in ["attack", "defend", "spell", "skill", "item", "flee"]:
				_menu_items.append({"text": ACTION_NAMES[a], "action": a, "enabled": a in acts})
			_menu_title.text = "%s – Befehl?" % _actor.display_name
		"spell":
			for s in engine.spell_list(_actor):
				(
					_menu_items
					. append(
						{
							"text": "%s (%d)" % [s["name"], s["mp_cost"]],
							"action": "spell",
							"id": s["id"],
							"target": s["target"],
							"enabled": s["castable"],
						}
					)
				)
			_menu_title.text = "%s – Zauber (MP %d)" % [_actor.display_name, _actor.mp]
		"item":
			for it in engine.usable_items():
				(
					_menu_items
					. append(
						{
							"text": "%s ×%d" % [it["name"], it["count"]],
							"action": "item",
							"id": it["id"],
							"target": it["target"],
							"enabled": true,
						}
					)
				)
			_menu_title.text = "%s – Item" % _actor.display_name
		"skill":
			for sk in CombatSkills.skill_list(engine, _actor):
				var entry := {
					"text": str(sk["name"]),
					"action": "skill",
					"id": sk["id"],
					"target": sk["target"],
					"enabled": sk["usable"],
				}
				_menu_items.append(entry)
			_menu_title.text = "%s – Fähigkeit" % _actor.display_name
	while _menu_index < _menu_items.size() - 1 and not _menu_items[_menu_index]["enabled"]:
		_menu_index += 1
	_menu_panel.visible = true
	_refresh_menu()
	_update_party()


func _refresh_menu() -> void:
	if menu_centered:
		_center_menu()
	for i in _menu_labels.size():
		var l := _menu_labels[i]
		if i >= _menu_items.size():
			l.text = ""
			continue
		var it := _menu_items[i]
		var sel := i == _menu_index and phase == Phase.INPUT
		if phase == Phase.TARGET:
			sel = str(it["id"]) == _current_target().id
		l.text = ("> " if sel else "  ") + str(it["text"])
		var col := C_GOLD if sel else C_TEXT
		if not it["enabled"]:
			col = C_DIM
		l.add_theme_color_override("font_color", col)


func _center_menu() -> void:
	var col_w := _menu_labels[0].size.x + 6
	var used := clampi(ceili(float(_menu_items.size()) / menu_rows), 1, 8)
	var left := maxf(8, floorf((_menu_panel.size.x - used * col_w) / 2))
	for i in _menu_labels.size():
		_menu_labels[i].position.x = left + i / menu_rows * col_w
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _choose(index: int) -> void:
	if index < 0 or index >= _menu_items.size():
		return
	if not _menu_items[index]["enabled"]:
		if str(_menu_items[index]["action"]) == "attack":
			_add_log("%s steht hinten und hat keine Fernwaffe." % _actor.display_name)
		return
	var it := _menu_items[index]
	var action := str(it["action"])
	match action:
		"attack":
			_pending_cmd = {"action": "attack"}
			_pending_type = "melee"
			_begin_targeting(engine.melee_targets(_actor), "Ziel für Angriff")
		"defend", "flee":
			_commit({"action": action})
		"spell", "item", "skill":
			if _menu_mode == "main":
				_open_menu(action)
				return
			_pending_cmd = {"action": action}
			_pending_cmd[action] = it["id"]
			var ttype := str(it["target"])
			_pending_type = ttype
			var pool := engine.selectable_targets(_actor, ttype)
			if action == "skill":
				var info := engine.skill_info(str(it["id"]))
				pool = pool.filter(
					func(u: CombatUnit) -> bool: return CombatSkills.target_status_ok(info, u)
				)
			if pool.is_empty():
				_commit(_pending_cmd)
			else:
				var hint := "Ziel"
				if ttype == "enemy_group":
					hint = "Ziel (Gruppe)"
				elif ttype == "enemy_row":
					hint = "Ziel (Reihe)"
				_begin_targeting(pool, hint)


func _begin_targeting(pool: Array[CombatUnit], hint: String) -> void:
	if pool.is_empty():
		return
	# Pfeiltasten laufen von links nach rechts, das erste Ziel bleibt dasselbe
	_targets = pool.duplicate()
	_targets.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return _slot(a) < _slot(b))
	_target_index = _targets.find(pool[0])
	phase = Phase.TARGET
	_menu_title.text = "%s: %s – Klick oder Pfeile + Enter" % [_actor.display_name, hint]
	_refresh_target()


## Platz von links nach rechts; Party-Mitglieder behalten ihre Reihenfolge.
func _slot(u: CombatUnit) -> float:
	if _enemy_nodes.has(u.id):
		return (_enemy_nodes[u.id]["root"] as CombatEnemy).head().x
	return float(engine.party.find(u))


func _current_target() -> CombatUnit:
	if _targets.is_empty():
		return null
	return _targets[clampi(_target_index, 0, _targets.size() - 1)]


func _refresh_target() -> void:
	var t := _current_target()
	var units := engine.party.duplicate() if t in engine.party else engine.alive(engine.enemies)
	units.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return _slot(a) < _slot(b))
	_menu_items.assign(
		CombatTargetView.menu_items(units, _targets, t, _menu_labels.size(), _too_far)
	)
	_refresh_menu()
	var ids := func(list: Array) -> Array:
		return list.map(func(u: CombatUnit) -> String: return u.id)
	var hit := engine.resolve_targets(_actor, _pending_type, t.id)
	_target_view.show_target(t, _enemy_nodes, ids.call(_targets), ids.call(hit))
	_update_party()


## Ziel per Maus: Darüberfahren wählt aus, Klick bestätigt.
func _point_at(event: InputEvent, unit_id: String) -> void:
	for i in _targets.size():
		if _targets[i].id == unit_id:
			if _is_click(event):
				_target_index = i
				_commit(_pending_cmd.duplicate())
			elif event is InputEventMouseMotion and i != _target_index:
				_target_index = i
				_refresh_target()
			return
	if _is_click(event) and _enemy_nodes.has(unit_id):
		var u := engine.get_unit(unit_id)
		var why := "%s steht zu weit hinten: nur Fernwaffe oder Zauber."
		_add_log((why if _too_far(u) else "Das wirkt bei %s nicht.") % u.display_name)


## Hintere Reihe: mit Nahkampf nicht erreichbar, solange vorn noch jemand steht.
func _too_far(u: CombatUnit) -> bool:
	return _pending_type == "melee" and u not in engine.melee_targets(_actor)


func _commit(cmd: Dictionary) -> void:
	var t := _current_target() if phase == Phase.TARGET else null
	if t != null:
		cmd["target"] = t.id
	_targets.clear()
	_target_view.clear(_enemy_nodes)
	if not Combat.submit_command(_actor.id, cmd):
		_add_log("Befehl nicht möglich.")
		phase = Phase.INPUT
		_open_menu("main")
		return
	_update_party()
	_next_actor()


## Esc: Untermenü/Ziel zurück, sonst Befehl des vorigen Charakters aufheben.
func _back() -> void:
	if phase == Phase.TARGET:
		phase = Phase.INPUT
		_targets.clear()
		_target_view.clear(_enemy_nodes)
		_open_menu(_menu_mode)
		return
	if _menu_mode != "main":
		_open_menu("main")
		return
	var needing := engine.units_needing_commands()
	var idx := needing.find(_actor)
	if idx > 0:
		engine.clear_command(needing[idx - 1].id)
		_actor = needing[idx - 1]
		_open_menu("main")


func _resolve() -> void:
	phase = Phase.PLAYBACK
	_menu_panel.visible = false
	_actor = null
	_fast = false
	_events = Combat.resolve_round()
	_event_timer = 0.0
	_update_party()


## Debug: Sieg abspielen. Noch nicht gezeigte Texte der letzten Runde entfallen.
func _win_now() -> void:
	var events := Combat.win_now()
	if not events.is_empty():
		phase = Phase.PLAYBACK
		_menu_panel.visible = false
		_target_view.clear(_enemy_nodes)
		_actor = null
		_events = events
		_event_timer = 0.0


# --- Abspielen -------------------------------------------------------------------------------


func _process(delta: float) -> void:
	if phase == Phase.HIDDEN:
		return
	_animate_fx()
	_anim.step(delta)
	if phase != Phase.PLAYBACK:
		return
	_event_timer -= delta
	if _event_timer > 0.0:
		return
	if not _events.is_empty():
		_play_event(_events.pop_front())
		_event_timer = FAST_DELAY if _fast else EVENT_DELAY
		return
	_after_playback()


func _play_event(ev: Dictionary) -> void:
	var text := str(ev.get("text", ""))
	if not text.is_empty():
		_add_log(text)
		if not ev.get("logged", false):
			Events.log_message(text, "combat")
	_play_sfx(ev)
	if ev.get("logged", false):
		var rects := CombatUiWidgets.vfx_rects(ev, _enemy_nodes, _party_nodes)
		Spells.play_feedback(str(ev.get("spell", "")), rects)
	_anim.on_event(ev)
	for hit: Dictionary in ev.get("hits", []):
		var tid := str(hit["target"])
		_shown_hp[tid] = int(hit["hp"])
		_spawn_number(tid, hit)
		if str(hit["kind"]) == "damage":
			_flashes[tid] = FLASH_FRAMES
		_update_enemy(tid)
	_update_party()


## Kampf-SFX laut docs/assets.md (Audio.sfx). Zauber über Spells spielen selbst.
func _play_sfx(ev: Dictionary) -> void:
	var id := CombatSfx.for_event(engine, ev)
	if not id.is_empty() and Audio.has_method("sfx"):
		Audio.sfx(id)


func _after_playback() -> void:
	if engine == null:
		return
	_last_round = engine.round_number
	for u in engine.all_units():
		_shown_hp[u.id] = u.hp
		_update_enemy(u.id)
	_update_party()
	if engine.is_over():
		phase = Phase.DONE
		var r := engine.result()
		match str(r["result"]):
			"victory":
				_result_label.text = "SIEG!  %d XP – Weiter mit Enter" % int(r["xp"])
			"defeat":
				_result_label.text = "NIEDERLAGE – Enter"
			_:
				_result_label.text = "Entkommen – Enter"
		_result_label.show()
		if Combat.auto_mode:
			_event_timer = 1.2
		return
	if Combat.auto_mode:
		if _events.is_empty() and engine.state == CombatEngine.State.COMMAND:
			_events = Combat.resolve_round()
			_event_timer = AUTO_ROUND_DELAY
		return
	_next_actor()


func _finish() -> void:
	if phase != Phase.DONE:
		return
	if _standalone:
		var res := engine.result()
		Combat.finish()
		_standalone_restart(res)
		return
	Combat.finish()


func _standalone_restart(_res: Dictionary) -> void:
	var party := Combat.party_members()
	for c in party:
		CombatUnit.from_character(c).revive(int(c.hp_max))
		c.hp = c.hp_max
		c.mp = c.mp_max
	var groups := CombatData.group_ids()
	demo_group = str(groups[Combat.rng.randi_range(0, groups.size() - 1)])
	Game.mode = Game.Mode.EXPLORE
	Combat.start_encounter({"group": demo_group, "source": "map", "entity_id": "demo"})


func _spawn_number(unit_id: String, hit: Dictionary) -> void:
	var spec := CombatUiWidgets.hit_label(hit)
	if spec.is_empty():
		return
	var pos := _anchor_for(unit_id)
	if pos == Vector2(-1, -1):
		return
	var l := _label(_fx_layer, pos, spec[1])
	l.text = spec[0]
	l.add_theme_color_override("font_outline_color", C_DARK)
	l.add_theme_constant_override("outline_size", 2)
	l.size = Vector2(80, _lh)
	l.position = pos - Vector2(40, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_numbers.append({"node": l, "frames": NUMBER_FRAMES, "y": l.position.y})


## Bildschirmposition über einer Einheit (Gegner-Sprite bzw. Party-Feld).
func _anchor_for(unit_id: String) -> Vector2:
	if _enemy_nodes.has(unit_id):
		return view_rect.position + (_enemy_nodes[unit_id]["root"] as CombatEnemy).chest()
	if _party_nodes.has(unit_id):
		var p: Panel = _party_nodes[unit_id]["panel"]
		return p.position + Vector2(p.size.x - 30, 10)
	return Vector2(-1, -1)


func _animate_fx() -> void:
	for i in range(_numbers.size() - 1, -1, -1):
		var n := _numbers[i]
		n["frames"] -= 1
		var l: Label = n["node"]
		# ganzzahliger Pixelschritt alle 3 Frames
		l.position.y = float(n["y"]) - float(NUMBER_FRAMES - int(n["frames"])) / 3.0
		l.position.y = floorf(l.position.y)
		if n["frames"] <= 0:
			l.queue_free()
			_numbers.remove_at(i)
	for uid in _flashes.keys():
		var frames := int(_flashes[uid]) - 1
		var node: Dictionary = _enemy_nodes.get(uid, {})
		if not node.is_empty():
			var spr: TextureRect = node["sprite"]
			spr.modulate = Color(C_RED, 1.0) if frames % 4 >= 2 else node["color"]
		elif _party_nodes.has(uid):
			_party_nodes[uid]["panel"].self_modulate = C_RED if frames % 4 >= 2 else Color.WHITE
		if frames <= 0:
			_flashes.erase(uid)
			if not node.is_empty():
				node["sprite"].modulate = node["color"]
			elif _party_nodes.has(uid):
				_party_nodes[uid]["panel"].self_modulate = Color.WHITE
		else:
			_flashes[uid] = frames


func _add_log(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > _max_log:
		_log_lines = _log_lines.slice(_log_lines.size() - _max_log)
	_log_label.text = "\n".join(_log_lines)


func _refresh_auto_label() -> void:
	_auto_label.text = "[T] Auto: %s" % ("AN" if Combat.auto_mode else "AUS")
	_auto_label.add_theme_color_override("font_color", C_GOLD if Combat.auto_mode else C_DIM)


func toggle_auto() -> void:
	Combat.auto_mode = not Combat.auto_mode
	_refresh_auto_label()
	if Combat.auto_mode and phase in [Phase.INPUT, Phase.TARGET]:
		_targets.clear()
		_target_view.clear(_enemy_nodes)
		_resolve()


# --- Eingaben ------------------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.HIDDEN or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_T:
			toggle_auto()
			accept_event()
			return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	match phase:
		Phase.INPUT:
			if event.is_action_pressed("ui_down"):
				_move_menu(1)
			elif event.is_action_pressed("ui_up"):
				_move_menu(-1)
			elif event.is_action_pressed("ui_right"):
				_move_menu(menu_rows)
			elif event.is_action_pressed("ui_left"):
				_move_menu(-menu_rows)
			elif event.is_action_pressed("ui_accept"):
				_choose(_menu_index)
			elif event.is_action_pressed("ui_cancel"):
				_back()
			else:
				return
		Phase.TARGET:
			if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
				_target_index = wrapi(_target_index + 1, 0, _targets.size())
				_refresh_target()
			elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
				_target_index = wrapi(_target_index - 1, 0, _targets.size())
				_refresh_target()
			elif event.is_action_pressed("ui_accept"):
				_commit(_pending_cmd.duplicate())
			elif event.is_action_pressed("ui_cancel"):
				_back()
			else:
				return
		Phase.PLAYBACK:
			if event.is_action_pressed("ui_accept"):
				_fast = true
				_event_timer = minf(_event_timer, FAST_DELAY)
			else:
				return
		Phase.DONE:
			if event.is_action_pressed("ui_accept"):
				_finish()
			else:
				return
	accept_event()


func _move_menu(step: int) -> void:
	if _menu_items.is_empty():
		return
	var i := _menu_index
	for _n in _menu_items.size():
		i = wrapi(i + step, 0, _menu_items.size())
		if _menu_items[i]["enabled"]:
			break
		step = signi(step)
	_menu_index = i
	_refresh_menu()


func _on_menu_label_input(event: InputEvent, index: int) -> void:
	if phase == Phase.TARGET and index < _menu_items.size():
		_point_at(event, str(_menu_items[index]["id"]))
	elif _is_click(event) and phase == Phase.INPUT:
		_menu_index = index
		_choose(index)


func _on_enemy_input(event: InputEvent, unit_id: String) -> void:
	if phase == Phase.TARGET:
		_point_at(event, unit_id)
	elif phase == Phase.DONE and _is_click(event):
		_finish()


func _on_party_input(event: InputEvent, unit_id: String) -> void:
	if phase == Phase.TARGET:
		_point_at(event, unit_id)


func _on_auto_label_input(event: InputEvent) -> void:
	if _is_click(event):
		toggle_auto()


static func _is_click(event: InputEvent) -> bool:
	return (
		event is InputEventMouseButton
		and event.pressed
		and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	)
