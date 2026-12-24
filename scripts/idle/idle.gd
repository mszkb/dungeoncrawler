extends Node
## Autoload "Idle" – Bereich Idle-System (#56–#59).
##
## Dünne Hülle um die reine Logik `IdleEngine`: framerate-unabhängiger Tick
## (feste Schritte), Pause im Menü, Freischalten von Quellen über Events,
## SaveSystem-Provider. Design: docs/idle-design.md, Vertrag: docs/interfaces.md.

## Bereichsinterne Signale (UI bindet sich hier an).
signal resources_changed(resources: Dictionary)
signal rates_changed(rates: Dictionary)
signal source_unlocked(source_id: String)
signal upgrade_bought(upgrade_id: String, level: int)

const SAVE_KEY := "idle"

## Logik + Zustand. Direkter Zugriff für UI erlaubt (Definitionen, Kosten …).
var engine: IdleEngine
## Gibt es die Basis im Spiel? (data/idle/config.json, "enabled".) Aus: kein Ertrag, kein
## Bericht nach der Rückkehr, keine Meldungen und in der UI kein Zugang. Der Stand im
## Spielstand und bereits gekaufte Boni bleiben erhalten.
var enabled: bool = true
## Läuft der Online-Tick? (Zusätzlich pausiert bei Menü/Baum-Pause.)
var running: bool = true

## Vertrag: Ressourcen (ID -> float). Referenz auf den Engine-Zustand.
var resources: Dictionary:
	get:
		return engine.resources
## Vertrag: Raten pro Sekunde (ID -> float).
var rates: Dictionary:
	get:
		return engine.rates

## Auto-Erkundung (#59), Kind-Node dieses Autoloads.
var auto_run: IdleAutoRun
## Letzter Willkommen-zurück-Bericht ({} wenn keiner) – für später geöffnete UI.
var last_report: Dictionary = {}

var _accum: float = 0.0
## "saved_at" aus dem zuletzt geladenen Spielstand (Uhr-Schutz).
var _loaded_saved_at: int = 0


func _init() -> void:
	engine = IdleEngine.load_from_dir()
	enabled = bool(engine.cfg("enabled", true))


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.flag_changed.connect(_on_flag_changed)
	Events.tile_visited.connect(_on_tile_visited)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: check_unlocks())
	Events.game_loaded.connect(_on_game_loaded)
	auto_run = IdleAutoRun.new()
	auto_run.name = "AutoRun"
	auto_run.engine = engine
	auto_run.configure(engine.cfg("auto_explore", {}))
	auto_run.run_finished.connect(_on_run_finished)
	add_child(auto_run)


func _process(delta: float) -> void:
	if not is_ticking():
		return
	_accum += delta
	var step := float(engine.cfg("tick_step", 0.25))
	if _accum < step:
		return
	var steps := floori(_accum / step)
	_accum -= steps * step
	tick(steps * step)


## Läuft der Ertrag gerade? Nicht im Menü und nicht bei pausiertem Baum.
func is_ticking() -> bool:
	return enabled and running and not get_tree().paused and Game.mode != Game.Mode.MENU


# --- Vertrag ---------------------------------------------------------------------------


## Fortschritt um explizite Sekunden. Gibt die Zuwächse zurück.
func tick(seconds: float) -> Dictionary:
	var gains := engine.tick(seconds)
	if not gains.is_empty():
		resources_changed.emit(engine.resources)
	return gains


## Offline-Bericht berechnen (und standardmäßig gutschreiben + an UI melden).
func compute_offline(seconds: float, apply: bool = true, emit_report: bool = true) -> Dictionary:
	var report := engine.compute_offline(seconds, apply)
	if apply:
		resources_changed.emit(engine.resources)
	last_report = report
	if emit_report:
		Events.idle_report_ready.emit(report)
	return report


## Offline-Sekunden aus Zeitstempeln (Unix). Kann NEGATIV sein (Uhr zurückgestellt) –
## compute_offline() wertet das als Hinweis. Basis ist der jüngere der beiden Stempel.
static func offline_seconds(save_timestamp: int, last_seen: int, now: int) -> int:
	var base := maxi(save_timestamp, last_seen)
	if base <= 0:
		return 0
	return now - base


## Offline-Fortschritt für einen geladenen Slot (wird bei Events.game_loaded aufgerufen).
## Gibt den Bericht zurück ({} wenn kein Zeitstempel vorhanden).
func process_offline_for_slot(slot: int, now: int = -1) -> Dictionary:
	if not enabled:
		return {}
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var ts := SaveSystem.get_save_timestamp(slot)
	if ts <= 0 and _loaded_saved_at <= 0:
		return {}
	var seconds := offline_seconds(ts, _loaded_saved_at, now)
	# Erst ab einer Mindestdauer (oder bei Uhr-Hinweis) einen Bericht anzeigen.
	var min_s := int(engine.cfg("report_min_seconds", 60))
	var report := compute_offline(seconds, true, false)
	if seconds >= min_s or not str(report["clock_warning"]).is_empty():
		Events.idle_report_ready.emit(report)
	return report


# --- Erweiterte API ---------------------------------------------------------------------


func upgrade_cost(upgrade_id: String) -> Dictionary:
	return engine.upgrade_cost(upgrade_id)


func can_buy_upgrade(upgrade_id: String) -> bool:
	return engine.can_buy_upgrade(upgrade_id)


func buy_upgrade(upgrade_id: String) -> bool:
	if not engine.buy_upgrade(upgrade_id):
		return false
	var lvl := engine.upgrade_level(upgrade_id)
	upgrade_bought.emit(upgrade_id, lvl)
	resources_changed.emit(engine.resources)
	rates_changed.emit(engine.rates)
	var u_name: String = engine.upgrade_defs[upgrade_id].get("name", upgrade_id)
	Events.log_message("%s ausgebaut (Stufe %d)." % [u_name, lvl], "system")
	return true


## Dungeon-Bonus aus dem Lager (z. B. "attack", "defense", "hp_max", "magic", "light").
func get_bonus(key: String) -> float:
	return engine.get_bonus(key)


func unlock_source(source_id: String) -> bool:
	if not engine.unlock_source(source_id):
		return false
	_announce_unlock(source_id)
	rates_changed.emit(engine.rates)
	return true


## Prüft Freischaltbedingungen (Flags, Erkundungsgrad) aller Quellen.
func check_unlocks() -> Array[String]:
	var newly := engine.check_unlocks(Game.get_flag, explored_ratio)
	for sid in newly:
		_announce_unlock(sid)
	if not newly.is_empty():
		rates_changed.emit(engine.rates)
	return newly


func _announce_unlock(source_id: String) -> void:
	source_unlocked.emit(source_id)
	if not enabled:
		return
	var s_name: String = engine.source_defs[source_id].get("name", source_id)
	Events.log_message("Neue Idle-Quelle: %s" % s_name, "system")


## Anteil betretener begehbarer Zellen einer Karte (0..1). Nutzt Game.map_states.
func explored_ratio(map_id: String) -> float:
	var m: DungeonMap = Game.map_states.get(map_id)
	if m == null and Game.map != null and Game.map.id == map_id:
		m = Game.map
	return IdleExplorer.entered_ratio(m) if m != null else 0.0


## Startet die sichtbare Auto-Erkundung auf der aktuellen Karte (#59).
## `source_id` leer = Quelle der aktuellen Karte. true bei Erfolg.
func start_auto_explore(source_id: String = "") -> bool:
	return auto_run.start(source_id)


func stop_auto_explore(reason: String = "stopped") -> void:
	auto_run.stop(reason)


func is_auto_exploring() -> bool:
	return auto_run.is_active()


## "" wenn ein Auto-Run auf der aktuellen Karte möglich ist, sonst ein Grund-Code
## ("no_map", "no_source", "locked", "busy", "no_route", "active", "wrong_map").
func can_auto_explore(source_id: String = "") -> String:
	return auto_run.check_start(source_id)


## Formatiert große Zahlen (1.23K, 4.50M …) – für die UI.
func format_number(value: float) -> String:
	return IdleEngine.format_number(value)


## Neues Spiel.
func reset() -> void:
	if auto_run != null:
		auto_run.stop("reset")
	engine.reset()
	_accum = 0.0
	_loaded_saved_at = 0
	last_report = {}
	resources_changed.emit(engine.resources)
	rates_changed.emit(engine.rates)


# --- Events ------------------------------------------------------------------------------


func _on_run_finished(_summary: Dictionary) -> void:
	resources_changed.emit(engine.resources)
	rates_changed.emit(engine.rates)


func _on_game_loaded(slot: int) -> void:
	process_offline_for_slot(slot)


func _on_flag_changed(_flag: String, _value: Variant) -> void:
	check_unlocks()


func _on_tile_visited(_map_id: String, _pos: Vector2i) -> void:
	check_unlocks()


# --- SaveSystem-Provider -----------------------------------------------------------------


func save_data() -> Dictionary:
	var d := engine.to_dict()
	d["saved_at"] = int(Time.get_unix_time_from_system())
	return d


func load_data(data: Dictionary) -> void:
	if auto_run != null:
		auto_run.stop("load")
	engine.from_dict(data)
	_loaded_saved_at = int(data.get("saved_at", 0))
	_accum = 0.0
	resources_changed.emit(engine.resources)
	rates_changed.emit(engine.rates)
