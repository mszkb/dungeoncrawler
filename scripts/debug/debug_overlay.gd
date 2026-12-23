class_name DebugOverlay
extends CanvasLayer
## Playtest-/Debug-Overlay (Issue #71). In jedem Build verfügbar:
##   F3  Overlay: Karte, Position, Blickrichtung, Feld/Kante/Entity vor dir, Modus,
##       Build, FPS, fehlende Sprites + 2D-Karte mit Entity-Markern und Legende
##   F4  Bug-Info: Text in die Zwischenablage + zum Markieren anzeigen
##   F1  Tastenübersicht
## Nur bei aktiven Cheats (Debug-Build, --debug, Web: ?debug=1):
##   F6  Cheat-Panel (Teleport, Item, Unverwundbar, Kämpfe aus, Noclip, Karte aufdecken)
##   G   im Kampf: sofort gewinnen (CombatWinCheat)

const CONTROLS := [
	["move_forward", "Vorwärts"],
	["move_back", "Rückwärts"],
	["strafe_left", "Seitenschritt links"],
	["strafe_right", "Seitenschritt rechts"],
	["turn_left", "Drehen links"],
	["turn_right", "Drehen rechts"],
	["interact", "Benutzen / Öffnen / Ansprechen"],
	["toggle_automap", "Karte"],
	["open_inventory", "Inventar"],
	["open_character", "Charakter"],
	["open_spellbook", "Zauberbuch"],
	["open_journal", "Forscherbuch"],
	["rest", "Rasten"],
	["toggle_torch", "Fackel anzünden / löschen"],
	["pause", "Pause / Menü"],
	["quick_save", "Schnellspeichern"],
	["quick_load", "Schnellladen"],
	["debug_toggle", "Debug-Overlay"],
	["bug_report", "Bug-Info kopieren"],
	["show_controls", "Diese Übersicht"],
]

const GROUP := &"debug_overlay"
const DEBUG_FONT := "res://assets/fonts/PublicPixel.ttf"

var _info: Label
var _map_view: MapDebugView
var _legend: Label
var _root: Control
var _popup: PanelContainer


func _ready() -> void:
	layer = 100
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DebugTools.hook_log()
	Events.flag_changed.connect(_on_flag_changed)
	Game.mover.noclip = bool(Game.get_flag("debug_noclip", false))
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = Vector2(0, 0)
	bg.size = Vector2(262, 360)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	_info = _label(Vector2(2, 2))
	_root.add_child(_info)
	_map_view = MapDebugView.new()
	_map_view.cell_px = 4
	_map_view.position = Vector2(2, 120)
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_map_view)
	_legend = _label(Vector2(2, 230))
	_legend.text = _legend_text()
	_root.add_child(_legend)


static func _apply_font(c: Control) -> void:
	if ResourceLoader.exists(DEBUG_FONT):
		c.add_theme_font_override("font", load(DEBUG_FONT))
	c.add_theme_font_size_override("font_size", 8)


func _label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	_apply_font(l)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		_root.visible = not _root.visible
	elif event.is_action_pressed(&"bug_report"):
		show_bug_report()
	elif event.is_action_pressed(&"show_controls"):
		show_controls()
	elif event.is_action_pressed(&"debug_cheats") and DebugTools.cheats_enabled():
		show_cheats()
	else:
		return
	get_viewport().set_input_as_handled()


func is_overlay_visible() -> bool:
	return _root.visible


func _process(_delta: float) -> void:
	if not _root.visible:
		return
	_info.text = overlay_text()
	var bottom := _info.position.y + _info.size.y + 4
	_map_view.position.y = bottom
	var map_h := (Game.map.height if Game.map else 0) * _map_view.cell_px
	_legend.position.y = bottom + map_h + 4


## Inhalt des Overlays (auch für Tests).
func overlay_text() -> String:
	var m := Game.map
	var lines := PackedStringArray()
	lines.append("%s  %d fps" % [DebugTools.build_label(), Engine.get_frames_per_second()])
	(
		lines
		. append(
			(
				"%s  x %d  y %d  %s  [%s]"
				% [
					m.id if m else "-",
					Game.mover.pos.x,
					Game.mover.pos.y,
					Dir.name_of(Game.mover.facing),
					DebugTools.mode_name(),
				]
			)
		)
	)
	var front := Game.mover.front_cell()
	lines.append("vor dir %d,%d: %s" % [front.x, front.y, DebugTools.front_edge_text()])
	for t in DebugTools.front_entities_text():
		lines.append("  " + t)
	var view := DungeonView.find_in(get_tree())
	if view and not view.missing_sprites.is_empty():
		lines.append("FEHLENDE SPRITES: %s" % ", ".join(view.missing_sprites))
	var cheats := PackedStringArray()
	for f in ["debug_god", "debug_no_combat", "debug_noclip"]:
		if Game.get_flag(f, false):
			cheats.append(f.trim_prefix("debug_"))
	if not cheats.is_empty():
		lines.append("Cheats: " + ", ".join(cheats))
	lines.append("F4 Bug-Info  F1 Tasten" + ("  F6 Cheats" if DebugTools.cheats_enabled() else ""))
	return "\n".join(lines)


static func _legend_text() -> String:
	return (
		"Orange Truhe  Hellblau NPC  Rot Gegner\n"
		+ "Hellgelb Item  Grau Hebel  Gruen Treppe\n"
		+ "Kante: Gelb Tuer  Blau Gitter  Lila Geheim"
	)


func _on_flag_changed(flag: String, value: Variant) -> void:
	if flag == "debug_noclip":
		Game.mover.noclip = bool(value)


# --- Popups -------------------------------------------------------------------------------


func _open_popup(title: String, body: Control) -> void:
	_close_popup()
	_popup = PanelContainer.new()
	_popup.position = Vector2(40, 20)
	_popup.custom_minimum_size = Vector2(400, 230)
	var box := VBoxContainer.new()
	_popup.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t := Label.new()
	t.text = title
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close := Button.new()
	close.text = "Schließen"
	close.pressed.connect(_close_popup)
	head.add_child(close)
	box.add_child(body)
	add_child(_popup)
	Game.push_input_block("debug_popup")


func _close_popup() -> void:
	if _popup and is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null
	Game.pop_input_block("debug_popup")


func _input(event: InputEvent) -> void:
	if _popup and event.is_action_pressed(&"pause"):
		_close_popup()
		get_viewport().set_input_as_handled()


func show_bug_report() -> String:
	var text := DebugTools.bug_report_text()
	DisplayServer.clipboard_set(text)
	var te := TextEdit.new()
	te.text = text
	te.editable = false
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.custom_minimum_size = Vector2(390, 190)
	_apply_font(te)
	_open_popup("Bug-Info (in die Zwischenablage kopiert – sonst markieren)", te)
	te.select_all()
	Events.log_message("Bug-Info kopiert.", "system")
	return text


static func controls_text() -> String:
	var lines := PackedStringArray()
	for c: Array in CONTROLS:
		if InputMap.has_action(c[0]):
			lines.append("%-12s %s" % [UiInputHints.key_for(c[0]), c[1]])
	lines.append("Text unten (Dialog, Schild, Truhe): Leertaste/F/Enter = weiter,")
	lines.append("  1–9 oder W/S + Enter = Antwort, Maus = Klick")
	lines.append("Kampf: Befehle unten links, Pfeile/Enter oder Maus, T = Auto-Kampf")
	if DebugTools.cheats_enabled():
		lines.append("Kampf (Debug): G = sofort gewinnen")
	return "\n".join(lines)


func show_controls() -> void:
	var l := Label.new()
	l.text = controls_text()
	_apply_font(l)
	_open_popup("Tastenübersicht", l)


func show_cheats() -> void:
	var box := VBoxContainer.new()
	var toggles := HBoxContainer.new()
	box.add_child(toggles)
	for f: Array in [
		["debug_god", "Unverwundbar"], ["debug_no_combat", "Kämpfe aus"], ["debug_noclip", "Noclip"]
	]:
		var cb := CheckBox.new()
		cb.text = f[1]
		cb.button_pressed = bool(Game.get_flag(f[0], false))
		cb.toggled.connect(func(_on: bool) -> void: DebugTools.toggle_flag(f[0]))
		toggles.add_child(cb)
	var reveal := Button.new()
	reveal.text = "Karte aufdecken"
	reveal.pressed.connect(DebugTools.reveal_map)
	box.add_child(reveal)
	box.add_child(_cheat_line("Teleport (karte x y):", _do_teleport))
	box.add_child(_cheat_line("Item (id anzahl):", _do_give))
	box.add_child(_cheat_line("Uhrzeit (hh[:mm] oder +min):", _do_time))
	box.add_child(_cheat_line("Wetter (clear/wind/rain/snow):", _do_weather))
	_open_popup("Dev-Cheats", box)


func _cheat_line(caption: String, action: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = caption
	row.add_child(l)
	var edit := LineEdit.new()
	edit.custom_minimum_size = Vector2(160, 0)
	edit.text_submitted.connect(func(t: String) -> void: action.call(t))
	row.add_child(edit)
	var go := Button.new()
	go.text = "OK"
	go.pressed.connect(func() -> void: action.call(edit.text))
	row.add_child(go)
	return row


## Zeit setzen (#76): "21", "6:30" oder "+90" (Minuten vorspulen).
func _do_time(text: String) -> void:
	var world := get_node_or_null("/root/World")
	var t := text.strip_edges()
	if world == null or t.is_empty():
		return
	if t.begins_with("+"):
		world.call("advance", int(t.substr(1)))
	else:
		var parts := t.split(":")
		var h := float(parts[0]) + (float(parts[1]) / 60.0 if parts.size() > 1 else 0.0)
		world.call("set_time_of_day", h)
	Events.log_message("[Debug] %s" % world.call("clock_text"), "system")


func _do_weather(text: String) -> void:
	var world := get_node_or_null("/root/World")
	if world:
		world.call("set_weather", text.strip_edges().to_lower())
		Events.log_message("[Debug] Wetter: %s" % world.call("weather"), "system")


func _do_teleport(text: String) -> void:
	var p := text.split(" ", false)
	if p.size() == 2:
		p.insert(0, Game.map.id if Game.map else "")
	if p.size() < 3:
		Events.log_message("[Debug] Format: karte x y", "warning")
		return
	if DebugTools.teleport(p[0], Vector2i(int(p[1]), int(p[2]))):
		_close_popup()


func _do_give(text: String) -> void:
	var p := text.split(" ", false)
	if p.is_empty():
		return
	var n := int(p[1]) if p.size() > 1 else 1
	if DebugTools.give_item(p[0], n):
		Events.log_message("[Debug] %dx %s erhalten." % [n, p[0]], "system")
