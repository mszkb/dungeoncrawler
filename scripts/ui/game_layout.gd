class_name GameLayout
extends Control
## Hauptlayout im Spiel (#17, #72), Wizardry-7-artig (640×360, docs/ui-layout.md):
## Mitte oben Balken mit Kompass (`UiTopBar`), darunter Ego-Ansicht (DungeonView 400×218),
## links/rechts Party-Panels (vorne/hinten), unten links die Karte, rechts ein freies
## Feld, dazwischen (`UiBottomBar`) Controls-Modus (Log, Aktionen, Pfeilkreuz) oder
## Text-Modus (Dialog-Box).
## Fenster (Inventar, Charakter, Karte, Basis, Pause) liegen im `Screens`-Host.

signal main_menu_requested
signal quit_requested

const COMBAT_UI := "res://scenes/combat/combat_ui.tscn"
const DIALOG_BOX := "res://scenes/dialog/dialog_box.tscn"
const JOURNAL := "res://scenes/dialog/journal.tscn"
const QUICK_SLOT := 1

## [Icon, GridMover.Action, Input-Action, Tooltip]
const MOVE_BUTTONS := [
	["turn_left", GridMover.Action.TURN_LEFT, &"turn_left", "Links drehen"],
	["up", GridMover.Action.FORWARD, &"move_forward", "Vorwärts"],
	["turn_right", GridMover.Action.TURN_RIGHT, &"turn_right", "Rechts drehen"],
	["left", GridMover.Action.STRAFE_LEFT, &"strafe_left", "Seitlich links"],
	["down", GridMover.Action.BACK, &"move_back", "Rückwärts"],
	["right", GridMover.Action.STRAFE_RIGHT, &"strafe_right", "Seitlich rechts"],
]
## [Beschriftung, Methode, Input-Action, Tooltip]
const ACTION_BUTTONS := [
	["Benutzen", "interact", &"interact", "Benutzen / Sprechen"],
	["Inventar", "open_inventory", &"open_inventory", "Inventar & Ausrüstung"],
	["Charakter", "open_character", &"open_character", "Charakterbogen"],
	["Zauber", "open_spellbook", &"open_spellbook", "Zauberbuch"],
]
## Gegenstände im Feld unten rechts (zwei je Reihe): Bild in SHORTCUT_DIR statt Textknopf
const SHORTCUTS := [
	["Karte", "toggle_automap", &"toggle_automap", "Karte", "map"],
	["Rasten", "rest", &"rest", "Rasten", "camp"],
	["Buch", "open_journal", &"open_journal", "Forscherbuch", "book"],
	["Basis", "open_idle", &"", "Basis", "home"],
]
const SHORTCUT_DIR := "res://assets/gfx/ui/shortcuts/"
## Rückfall-Kampfleiste (nur ohne Kampf-UI): Befehle für alle wartenden Charaktere
## über Combat.submit_command, Rest per Auto-Regeln, dann resolve_round().
const COMBAT_BUTTONS := [
	["Angriff", "attack"],
	["Abwehr", "defend"],
	["Auto", "auto"],
	["Fliehen", "flee"],
]

var combat_ui: Node = null
var dialog_box: Node = null
var journal: Node = null
## Wetter-Partikel über der Ego-Ansicht (#77)
var weather_overlay: WeatherOverlay = null
## Charaktere mit Stufenaufstieg, deren Dialog noch aussteht (z. B. nach dem Kampf).
var pending_level_ups: Array = []

@onready var dungeon_view: DungeonView = $DungeonView
@onready var party_bar: UiPartyBar = %PartyBar
@onready var message_log: UiMessageLog = %Log
@onready var mini_map: UiAutomapView = %MiniMap
@onready var compass: UiCompass = %Compass
@onready var move_pad: GridContainer = %MovePad
@onready var combat_bar: GridContainer = %CombatBar
@onready var action_bar: GridContainer = %ActionBar
@onready var action_bar_right: GridContainer = %ActionBarRight
@onready var shortcuts: HFlowContainer = %Shortcuts
@onready var overlay_host: Control = %OverlayHost
@onready var full_overlay: Control = %FullOverlay
@onready var screens: UiScreenHost = %Screens
@onready var bottom: UiBottomBar = %Bottom
@onready var text_host: Control = %TextHost
@onready var game_frame: UiGameFrame = %GameFrame


func _ready() -> void:
	UiAutomapNotes.get_instance()
	# Fenster (Inventar, Charakter, Karte …) ersetzen Balken und Ego-Ansicht in der Mitte;
	# Party-Panels und unterer Rand bleiben sichtbar (#72)
	screens.content_rect = Rect2(overlay_host.position, overlay_host.size)
	bottom.mode_changed.connect(func(m: int) -> void: game_frame.mode = m)
	game_frame.mode = bottom.mode
	screens.screen_opened.connect(func(_n: String) -> void: _update_covered())
	screens.screen_closed.connect(func(_n: String) -> void: _update_covered())
	_build_buttons()
	party_bar.member_selected.connect(func(i: int) -> void: open_character(i))
	mini_map.cell_clicked.connect(func(_c: Vector2i, _b: int) -> void: toggle_automap())
	_mount_overlays()
	Events.game_mode_changed.connect(_on_mode_changed)
	Events.rest_requested.connect(rest)
	Events.combat_started.connect(_on_combat_started)
	Events.combat_ended.connect(_on_combat_ended)
	Events.party_wiped.connect(show_game_over)
	var party := UiData.autoload("Party")
	if party and party.has_signal("character_leveled_up"):
		party.connect("character_leveled_up", _on_character_leveled_up)
	Events.idle_report_ready.connect(show_offline_report)
	Events.game_saved.connect(
		func(slot: int) -> void:
			Events.log_message("Spiel gespeichert (Platz %d)." % slot, "system")
	)
	_on_mode_changed(Game.mode, Game.mode)
	dungeon_view.palette_enabled = bool(UiSettings.get_value("palette"))


func _build_buttons() -> void:
	for spec: Array in MOVE_BUTTONS:
		var b := UiWidgets.button("", perform_move.bind(spec[1]))
		b.icon = UiIcons.get_icon(spec[0])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = UiInputHints.tip(spec[2], spec[3])
		b.custom_minimum_size = Vector2(25, 20)
		b.focus_mode = Control.FOCUS_NONE
		b.name = "Move%d" % spec[1]
		move_pad.add_child(b)
	move_pad.add_theme_constant_override("h_separation", 2)
	move_pad.add_theme_constant_override("v_separation", 2)
	for bar: GridContainer in [action_bar, action_bar_right]:
		bar.add_theme_constant_override("h_separation", 2)
		bar.add_theme_constant_override("v_separation", 2)
	for i in ACTION_BUTTONS.size():
		var spec: Array = ACTION_BUTTONS[i]
		var b := UiWidgets.button(spec[0], Callable(self, spec[1]))
		b.tooltip_text = UiInputHints.tip(spec[2], spec[3])
		b.custom_minimum_size = Vector2(100, 22)
		b.focus_mode = Control.FOCUS_NONE
		b.name = str(spec[1]).to_pascal_case()
		(action_bar if i < 2 else action_bar_right).add_child(b)
	for spec: Array in SHORTCUTS:
		if spec[1] == "open_idle" and not Idle.enabled:
			continue
		var b := UiShortcutButton.new(SHORTCUT_DIR + str(spec[4]) + ".png", spec[0])
		b.pressed.connect(UiWidgets.sound.bind("ui_click"))
		b.pressed.connect(Callable(self, spec[1]))
		b.tooltip_text = UiInputHints.tip(spec[2], spec[3])
		b.custom_minimum_size = Vector2(54, 47)
		b.name = str(spec[1]).to_pascal_case()
		shortcuts.add_child(b)
		if spec[1] == "open_journal":
			b.add_child(UiNewsMark.new())
	for spec: Array in COMBAT_BUTTONS:
		var b := UiWidgets.button(spec[0], combat_action.bind(spec[1]))
		b.icon = UiIcons.asset_icon(spec[1])
		if b.icon:
			b.text = ""
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = spec[0]
		b.custom_minimum_size = Vector2(39, 20)
		b.focus_mode = Control.FOCUS_NONE
		b.name = str(spec[1]).to_pascal_case()
		combat_bar.add_child(b)


# --- Eingaben ---------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if Game.mode == Game.Mode.MENU or not visible:
		return
	var handled := true
	if event.is_action_pressed(&"pause"):
		if screens.any_open():
			screens.close_all()
		else:
			open_pause()
	elif event.is_action_pressed(&"toggle_automap"):
		toggle_automap()
	elif event.is_action_pressed(&"open_inventory"):
		_toggle_or_open("inventory", open_inventory)
	elif event.is_action_pressed(&"open_character"):
		_toggle_or_open("character", open_character)
	elif event.is_action_pressed(&"open_spellbook"):
		open_spellbook()
	elif event.is_action_pressed(&"rest"):
		rest()
	elif event.is_action_pressed(&"toggle_torch"):
		Survival.toggle_torch()
	elif event.is_action_pressed(&"quick_save"):
		quick_save()
	elif event.is_action_pressed(&"quick_load"):
		quick_load()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _toggle_or_open(screen_name: String, opener: Callable) -> void:
	if screens.is_open(screen_name):
		screens.close(screen_name)
	else:
		opener.call()


## Fenster nur außerhalb von Kampf/Dialog (Pause geht immer).
func can_open_screens() -> bool:
	return Game.mode == Game.Mode.EXPLORE or Game.mode == Game.Mode.IDLE


func perform_move(action: int) -> bool:
	var ctrl := _controller()
	if ctrl:
		return ctrl.perform(action)
	if Game.mode == Game.Mode.EXPLORE and not Game.is_input_blocked() and Game.map:
		return Game.mover.perform(action)
	return false


func interact() -> void:
	var ctrl := _controller()
	if ctrl:
		ctrl.interact()


func _controller() -> PlayerController:
	var p := get_parent()
	if p == null:
		return null
	for child in p.get_children():
		if child is PlayerController:
			return child
	return null


# --- Aktionen ---------------------------------------------------------------------------


func open_inventory(member_index: int = 0) -> void:
	if can_open_screens():
		screens.open("inventory", member_index)


func open_character(member_index: int = 0) -> void:
	if can_open_screens():
		screens.open("character", member_index)


func toggle_automap() -> void:
	if screens.is_open("automap"):
		screens.close("automap")
	elif can_open_screens():
		screens.open("automap")


func open_idle() -> void:
	if can_open_screens() and Idle.enabled:
		screens.open("idle")


func open_pause() -> void:
	var s := screens.open("pause")
	if s and not s.is_connected("main_menu_requested", _on_pause_main_menu):
		s.connect("main_menu_requested", _on_pause_main_menu)
		s.connect("quit_requested", func() -> void: quit_requested.emit())
		s.connect("journal_requested", open_journal)


func _on_pause_main_menu() -> void:
	screens.close_all()
	main_menu_requested.emit()


func open_spellbook() -> void:
	if can_open_screens():
		screens.toggle("spellbook")


func open_journal() -> void:
	if journal and journal.has_method("open"):
		screens.close_all()
		journal.call("open")


## Rasten (Paket D): öffnet das Rast-Fenster mit Risiko und Proviant, ein zweiter
## Aufruf (Taste R) bestätigt. Ohne echte Party rastet der Mock sofort.
func rest() -> void:
	if not can_open_screens():
		return
	if UiData.has_real_party():
		if screens.is_open("rest"):
			(screens.get_screen("rest") as UiRestScreen).confirm()
			return
		var reason: String = Survival.rest_block_reason()
		if reason.is_empty():
			screens.open("rest")
		else:
			Events.log_message(reason, "warning")
		return
	var p := UiData.party()
	if p == null or not p.has_method("rest"):
		Events.log_message("Rasten ist noch nicht möglich.", "system")
		return
	var res: Variant = p.call("rest")
	if res is Dictionary and not res.get("ok", true):
		Events.log_message(str(res.get("text", "Rasten nicht möglich.")), "warning")
		return
	party_bar.refresh()


func show_game_over() -> void:
	var s := screens.open("game_over")
	if s and not s.is_connected("main_menu_requested", _on_pause_main_menu):
		s.connect("main_menu_requested", _on_pause_main_menu)


func _on_character_leveled_up(c: Object, _level: int) -> void:
	if not pending_level_ups.has(c):
		pending_level_ups.append(c)
	_show_pending_level_up.call_deferred()


## Öffnet den Level-Up-Dialog für den nächsten wartenden Charakter (nur beim Erkunden).
func _show_pending_level_up() -> void:
	if pending_level_ups.is_empty() or not can_open_screens() or screens.any_open():
		return
	var c: Object = pending_level_ups.pop_front()
	var idx := UiData.members().find(c)
	if idx < 0 or UiCharacterScreen.unspent_points(c) <= 0:
		_show_pending_level_up()
		return
	var dlg := screens.open("level_up", idx)
	if dlg and not dlg.closed.is_connected(_show_pending_level_up):
		dlg.closed.connect(func() -> void: _show_pending_level_up.call_deferred())


func quick_save() -> void:
	if Game.mode == Game.Mode.EXPLORE:
		SaveSystem.save_game(QUICK_SLOT)


func quick_load() -> void:
	if not SaveSystem.has_save(QUICK_SLOT):
		Events.log_message("Kein Schnellspeicherstand vorhanden.", "warning")
		return
	screens.close_all()
	if SaveSystem.load_game(QUICK_SLOT) == OK:
		Game.mode = Game.Mode.EXPLORE
		Events.log_message("Schnellspeicherstand geladen.", "system")
		party_bar.refresh()


func combat_action(action_id: String) -> void:
	var combat := UiData.autoload("Combat")
	if combat and combat.has_method("request_action"):
		combat.call("request_action", action_id)
		return
	if combat == null or not combat.has_method("in_combat") or not combat.call("in_combat"):
		Events.log_message("Gerade findet kein Kampf statt.", "system")
		return
	if action_id == "auto":
		combat.set("auto_mode", not bool(combat.get("auto_mode")))
		Events.log_message(
			"Auto-Kampf %s." % ("an" if combat.get("auto_mode") else "aus"), "system"
		)
		return
	var engine: Object = combat.get("engine")
	if engine == null:
		return
	if action_id in ["defend", "flee"] and engine.has_method("pending_units"):
		for u: Object in engine.call("pending_units"):
			combat.call("submit_command", str(u.get("id")), {"action": action_id})
	if engine.has_method("auto_fill_commands"):
		engine.call("auto_fill_commands")
	combat.call("resolve_round")


func show_offline_report(report: Dictionary) -> void:
	var s := screens.open("offline_report")
	if s:
		s.call("show_report", report)


# --- Modi, Kampf, Dialog -------------------------------------------------------------------


func _on_mode_changed(_old: int, new_mode: int) -> void:
	var in_combat := new_mode == Game.Mode.COMBAT
	move_pad.visible = not in_combat
	# Eigene Kampfleiste nur ohne Kampf-UI (die hat ein eigenes Befehlsmenü)
	combat_bar.visible = in_combat and combat_ui == null
	# Die Kampf-UI zeichnet Menü und Log in den unteren Rand und Party-Felder über die Slots
	var combat_overlay := in_combat and combat_ui != null
	bottom.set_combat(combat_overlay)
	party_bar.set_bars_visible(not combat_overlay)
	for b in action_bar.get_children() + action_bar_right.get_children() + shortcuts.get_children():
		(b as BaseButton).disabled = not (
			new_mode == Game.Mode.EXPLORE or new_mode == Game.Mode.IDLE
		)
	if new_mode == Game.Mode.EXPLORE:
		_show_pending_level_up.call_deferred()


func _mount_overlays() -> void:
	# Kampf-UI (#38) blendet sich selbst ein; Rechtecke an dieses Layout anpassen
	combat_ui = UiData.instantiate_if_exists(COMBAT_UI)
	if combat_ui:
		combat_ui.name = "CombatUI"
		if "view_rect" in combat_ui:
			combat_ui.set("frameless", true)
			combat_ui.set("view_rect", Rect2(dungeon_view.position, dungeon_view.size))
			combat_ui.set("party_rect", Rect2(party_bar.right_rect))
			# Unterer Rand, Mitte: oben Kampf-Log, darunter die Befehle (#84)
			var x := dungeon_view.position.x
			var w := dungeon_view.size.x
			var top := float(UiGameFrame.COMBAT_ROW + UiGameFrame.GAP)
			combat_ui.set("log_rect", Rect2(x, bottom.position.y, w, top - bottom.position.y - 4))
			combat_ui.set("menu_rect", Rect2(x, top, w, bottom.position.y + bottom.size.y - top))
			combat_ui.set("menu_rows", 3)
			combat_ui.set("menu_centered", true)
			# Party-Felder liegen über den Party-Slots (links vorne, rechts hinten)
			combat_ui.set("party_rect_for", combat_party_rect)
		full_overlay.add_child(combat_ui)
	# Dialog-Box im Text-Modus des unteren Rands; blendet sich selbst ein/aus (auto_bind)
	dialog_box = UiData.instantiate_if_exists(DIALOG_BOX)
	if dialog_box:
		dialog_box.name = "DialogBox"
		text_host.add_child(dialog_box)
		# Dialog ohne eigene Kästchen, direkt auf dem Steingrund
		(dialog_box.get_node("Box") as Panel).theme_type_variation = &"FrameGround"
		(dialog_box.get_node("Box/PortraitFrame") as Panel).theme_type_variation = &"FieldInset"
	weather_overlay = WeatherOverlay.new()
	weather_overlay.name = "WeatherOverlay"
	# Nur über der Ansicht, nicht über dem Balken darüber
	weather_overlay.position = dungeon_view.position - overlay_host.position
	weather_overlay.size = dungeon_view.size
	overlay_host.add_child(weather_overlay)
	journal = UiData.instantiate_if_exists(JOURNAL)
	if journal:
		journal.name = "Journal"
		# Das aufgeschlagene Buch (400×250) füllt genau die Mitte
		overlay_host.add_child(journal)
		(journal as Control).visibility_changed.connect(_update_covered)


func _update_covered() -> void:
	bottom.set_covered(screens.any_open() or (journal != null and journal.visible))


## Kampf-Feld einer Einheit im Party-Slot (für die Kampf-UI), sonst leer.
func combat_party_rect(unit: Object) -> Rect2:
	var c: Object = unit.get("source") if unit else null
	var slot := party_bar.slot_for(c) if c else null
	if slot == null:
		return Rect2()
	# Unter Portrait/Name/Klasse des Slots (die bleiben sichtbar), über TP/MP
	var top := UiPartySlot.PAD + UiPartySlot.PORTRAIT
	var pos := slot.global_position - global_position + Vector2(0, top)
	return Rect2(pos, Vector2(slot.size.x, slot.size.y - top))


func _on_combat_started(_encounter: Dictionary) -> void:
	screens.close_all()
	if combat_ui == null:
		Events.log_message("Ein Kampf beginnt!", "combat")


func _on_combat_ended(result: Dictionary) -> void:
	party_bar.refresh()
	if str(result.get("result", "")) == "defeat":
		show_game_over.call_deferred()
	match str(result.get("result", "")):
		"victory":
			Events.log_message("Sieg! %d EP." % int(result.get("xp", 0)), "combat")
		"fled":
			Events.log_message("Die Gruppe ist geflohen.", "combat")
		"defeat":
			Events.log_message("Die Gruppe wurde besiegt …", "combat")
