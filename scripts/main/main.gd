extends Node
## Einstiegspunkt & Spielablauf (#21): Titel -> Party-Erstellung -> Spiel.
##
## Läuft die Szene als Hauptszene, erscheint der Titelbildschirm. Eingebettet
## (Tests, Tools) oder mit `-- --skip-menu` startet sofort ein Spiel mit
## Standard-Party auf `game/start_map`.
## Die Nodes PlayerController, DungeonObjects und DebugOverlay bleiben erhalten.

const CHARACTER_CREATION := "res://scenes/party/character_creation.tscn"
## Mögliche Signalnamen des Charakter-Generators (#31) – Duck-Typing.
const CREATION_DONE_SIGNALS := ["finished", "party_created", "completed", "confirmed", "done"]
const CREATION_CANCEL_SIGNALS := ["cancelled", "canceled", "back", "aborted"]

@export var start_map: String = "test_16"
## Titelmenü zeigen, wenn diese Szene die Hauptszene ist.
@export var show_title_menu: bool = true
## Titelmenü auch eingebettet erzwingen (Tests).
var force_title := false
## Szene des Charakter-Generators ("" = Platzhalter verwenden).
var character_creation_path := CHARACTER_CREATION
var creation_scene: Node = null

@onready var layout: GameLayout = $GameLayout
@onready var menus: UiScreenHost = $Menus/MenuScreens


func _ready() -> void:
	UiSettings.apply_all()
	layout.main_menu_requested.connect(show_title)
	layout.quit_requested.connect(quit_game)
	Events.game_loaded.connect(_on_game_loaded)
	Events.map_change_requested.connect(_on_map_change_requested)
	if should_show_title():
		show_title()
	else:
		start_game()


func _input(event: InputEvent) -> void:
	# Eingabe-Hinweise folgen dem zuletzt benutzten Gerät (#23)
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		UiInputHints.prefer_joypad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		UiInputHints.prefer_joypad = false


func should_show_title() -> bool:
	if force_title:
		return true
	if not show_title_menu or "--skip-menu" in OS.get_cmdline_user_args():
		return false
	return get_tree().current_scene == self


func get_start_map() -> String:
	return ProjectSettings.get_setting("game/start_map", start_map)


## Karte nach der Gruppenerstellung (docs/story.md). `game/start_map` bleibt der Heimatort.
func get_opening_map() -> String:
	return ProjectSettings.get_setting("game/opening_map", get_start_map())


# --- Titel ------------------------------------------------------------------------------


func show_title() -> void:
	get_tree().paused = false
	layout.screens.close_all()
	Game.mode = Game.Mode.MENU
	layout.visible = false
	layout.process_mode = Node.PROCESS_MODE_DISABLED  # keine HUD-/Journal-Tasten im Menü
	var title := menus.open("title") as UiTitleMenu
	if title and not title.new_game_requested.is_connected(begin_new_game):
		title.continue_requested.connect(continue_game)
		title.new_game_requested.connect(begin_new_game)
		title.load_requested.connect(func() -> void: menus.open("save_slots", "load"))
		title.idle_requested.connect(func() -> void: menus.open("idle"))
		title.options_requested.connect(func() -> void: menus.open("options"))
		title.credits_requested.connect(func() -> void: menus.open("credits"))
		title.quit_requested.connect(_ask_quit)


func continue_game() -> void:
	var slot := UiTitleMenu.latest_save_slot()
	if slot >= 0:
		SaveSystem.load_game(slot)


func _ask_quit() -> void:
	var dlg := UiConfirm.ask(menus, "Spiel beenden?")
	if await dlg.answered:
		quit_game()


func quit_game() -> void:
	get_tree().quit()


# --- Neues Spiel --------------------------------------------------------------------------


## Neues Spiel: Charakter-Generator (#31), falls vorhanden, sonst Platzhalter.
func begin_new_game() -> void:
	creation_scene = (
		UiData.instantiate_if_exists(character_creation_path)
		if not character_creation_path.is_empty()
		else null
	)
	if creation_scene:
		_connect_creation(creation_scene)
		$Menus.add_child(creation_scene)
		menus.close("title")
		return
	var setup := menus.open("party_setup") as UiPartySetup
	if setup and not setup.confirmed.is_connected(_on_party_ready):
		setup.confirmed.connect(_on_party_ready)
		setup.cancelled.connect(show_title)


func _connect_creation(node: Node) -> void:
	for sig: Dictionary in node.get_signal_list():
		var n: int = sig.args.size()
		if sig.name in CREATION_DONE_SIGNALS:
			node.connect(sig.name, _on_party_ready.unbind(n) if n > 0 else _on_party_ready)
		elif sig.name in CREATION_CANCEL_SIGNALS:
			var cb := _on_creation_cancelled
			node.connect(sig.name, cb.unbind(n) if n > 0 else cb)


func _on_creation_cancelled() -> void:
	_free_creation()
	show_title()


func _free_creation() -> void:
	if creation_scene and is_instance_valid(creation_scene):
		creation_scene.queue_free()
	creation_scene = null


func _on_party_ready() -> void:
	_free_creation()
	if UiData.members().is_empty():
		UiData.create_default_party()
	start_game(false, get_opening_map())


## Startet ein Spiel auf `map_id` ("" = Startkarte). `default_party`: Standard-Party anlegen.
func start_game(default_party := true, map_id := "") -> void:
	Game.reset()
	# Vor dem Laden der Karte: Gespräche, Zusagen und Buch gehören zum alten Spiel
	Dialog.reset()
	Quests.reset()
	Research.reset()
	if default_party and (not UiData.has_real_party() or UiData.members().is_empty()):
		UiData.create_default_party()
	UiAutomapNotes.get_instance().clear()
	menus.close_all()
	Game.mode = Game.Mode.EXPLORE
	Game.load_map(get_start_map() if map_id.is_empty() else map_id)
	_enter_game()


func _enter_game() -> void:
	get_tree().paused = false
	menus.close_all()
	layout.process_mode = Node.PROCESS_MODE_INHERIT
	layout.visible = true
	layout.party_bar.refresh()
	layout.mini_map.sync()


func _on_game_loaded(_slot: int) -> void:
	Game.mode = Game.Mode.EXPLORE
	_enter_game()
	Events.log_message("Spielstand geladen.", "system")


## Autosave beim Ebenenwechsel (Platz 0), nach dem Laden der neuen Karte.
func _on_map_change_requested(_id: String, _p: Vector2i, _f: int) -> void:
	if Game.mode != Game.Mode.EXPLORE:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	SaveSystem.save_game(SaveSystem.AUTOSAVE_SLOT)
