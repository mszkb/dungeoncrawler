extends Node
## Autoload "Survival" (Paket D): Fackeln, Dunkelheit, Proviant und Rasten mit
## Überfallrisiko. Regeln: docs/survival.md, Werte: data/survival/survival.json.
##
## Verbraucht wird nur im Modus EXPLORE; Auto-Erkundung, Offline-Zeit, Dialoge und
## Menüs kosten nichts. Ohne Party (Werkzeuge, Tests) ruht alles.

## Anzeige-relevanter Zustand (Fackel, Hunger) hat sich geändert.
signal changed

enum Hunger { SATED, HUNGRY, STARVING }

const DATA_PATH := "res://data/survival/survival.json"
const SAVE_KEY := "survival"
const TORCH_SOURCE := "party_torch"
const HUNGER_NAMES: Array[String] = ["satt", "hungrig", "ausgehungert"]

var config: Dictionary = {}
var rng := RandomNumberGenerator.new()
## Restliche Schritte der angebrannten Fackel (0 = keine) und ob sie brennt.
var torch_left := 0
var torch_lit := false
## Spielminuten seit der letzten Mahlzeit.
var hunger_minutes := 0

## Von Hand gelöscht: bis zum Kartenwechsel nicht selbst wieder anzünden.
var _doused := false
var _starve_counter := 0
## Letzter verrechneter Stand von World.minutes.
var _seen_minutes := 0
var _loaded := false
var _updating := false


func _ready() -> void:
	load_config()
	rng.randomize()
	_seen_minutes = World.minutes
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.player_moved.connect(_on_player_moved)
	Events.map_loaded.connect(_on_map_loaded)
	Events.combat_ended.connect(_on_combat_ended)
	Events.light_bonus_changed.connect(func(_b: float) -> void: _update_light())
	Events.idle_report_ready.connect(func(_r: Dictionary) -> void: _seen_minutes = World.minutes)
	# Der Zeitsprung in die erste Nacht macht nicht hungrig
	Events.first_night_began.connect(func() -> void: _seen_minutes = World.minutes)
	Events.game_loaded.connect(_on_game_loaded)
	Party.rested.connect(_on_rested)


func load_config(path: String = DATA_PATH) -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	config = d if d is Dictionary else {}


## Neues Spiel / Testisolation.
func reset() -> void:
	torch_left = 0
	torch_lit = false
	hunger_minutes = 0
	_doused = false
	_starve_counter = 0
	_seen_minutes = World.minutes
	_update_light()
	changed.emit()


## Ohne Party ruht das Überleben (Werkzeuge, Tests).
func enabled() -> bool:
	return not Party.members.is_empty()


func _cfg(section: String) -> Dictionary:
	return config.get(section, {})


# --- Orte -----------------------------------------------------------------------------


## Karte ohne Tageslicht: Biom mit Decke, je Karte per `meta.dark` festlegbar.
func is_dark_map(m: DungeonMap = Game.map) -> bool:
	if m == null:
		return false
	if m.meta.has("dark"):
		return bool(m.meta["dark"])
	var theme := BiomeTheme.load_biome(m.biome)
	return theme != null and theme.has_ceiling


func in_safe_zone() -> bool:
	return LevelRules.is_safe(Game.map, Game.mover.pos)


## Bringt eine Fackel hier etwas (dunkle Karte oder Nacht im Freien)?
func torch_useful() -> bool:
	if Game.map == null:
		return false
	return is_dark_map() or World.phase() in _cfg("torch").get("outdoor_phases", ["night"])


func has_spell_light() -> bool:
	return Game.light_sources.has("spell")


# --- Fackel ---------------------------------------------------------------------------


func torch_item() -> String:
	return str(_cfg("torch").get("item", "torch"))


func torch_count() -> int:
	return Party.inventory.count(torch_item())


func burn_steps() -> int:
	return maxi(1, int(_cfg("torch").get("burn_steps", 240)))


## Rest der angebrannten Fackel, 0..1.
func torch_fraction() -> float:
	return clampf(float(torch_left) / burn_steps(), 0.0, 1.0)


## Benutzen aus dem Inventar (Party.use_item). `consume` = false: der Vorrat bleibt,
## weil noch eine angebrannte Fackel da ist.
func use_torch_item() -> Dictionary:
	if torch_lit:
		return {"ok": false, "text": "Es brennt schon eine Fackel."}
	if in_safe_zone():
		return {"ok": false, "text": "Hier brennt schon Licht."}
	if not torch_useful():
		return {"ok": false, "text": "Hier ist es hell genug."}
	var fresh := torch_left <= 0
	if fresh:
		torch_left = burn_steps()
	_set_lit(true)
	var text := "Fackel entzündet." if fresh else "Angebrannte Fackel entzündet."
	return {"ok": true, "text": text, "consume": fresh}


func douse_torch() -> void:
	_doused = true
	_set_lit(false)


## Taste L / Klick auf die Anzeige: anzünden oder löschen.
func toggle_torch() -> void:
	if not enabled() or Game.mode != Game.Mode.EXPLORE:
		return
	if torch_lit:
		douse_torch()
		Events.log_message("Fackel gelöscht.", "info")
		return
	if torch_left <= 0 and torch_count() <= 0:
		Events.log_message("Keine Fackel mehr.", "warning")
		return
	_light_next()


func _light_next() -> void:
	var res := use_torch_item()
	if res["ok"] and res["consume"]:
		Party.inventory.remove_item(torch_item(), 1)
	Events.log_message(res["text"], "info")


func _set_lit(lit: bool) -> void:
	if lit:
		_doused = false
		if not torch_lit:
			Audio.sfx("spell_fire", -14.0)
	torch_lit = lit
	_update_light()
	changed.emit()


## Zündet auf dunklen Karten selbst die nächste Fackel an.
func _auto_light() -> void:
	if (
		torch_lit
		or _doused
		or not bool(_cfg("torch").get("auto_light", true))
		or not is_dark_map()
		or in_safe_zone()
		or has_spell_light()
		or (torch_left <= 0 and torch_count() <= 0)
	):
		return
	_light_next()


func _burn(steps: int) -> void:
	if not torch_lit or steps <= 0:
		return
	if not torch_useful() or in_safe_zone() or has_spell_light():
		return
	var fade := int(_cfg("torch").get("fade_steps", 24))
	var before := torch_left
	torch_left = maxi(0, torch_left - steps)
	if torch_left <= 0:
		torch_lit = false
		var last := torch_count() <= 0
		Events.log_message(
			"Letzte Fackel abgebrannt." if last else "Fackel abgebrannt.",
			"warning" if last else "info"
		)
	elif before > fade and torch_left <= fade:
		Events.log_message("Die Fackel flackert und brennt herunter.", "warning")
	changed.emit()


## Licht-Bonus der Fackel und Sichtweite im Dunkeln an Game weitergeben.
func _update_light() -> void:
	if _updating:
		return
	_updating = true
	var bonus := 0.0
	if enabled() and torch_lit and torch_useful():
		bonus = float(ItemDB.get_item(torch_item()).get("use", {}).get("amount", 1.5))
		if torch_left <= int(_cfg("torch").get("fade_steps", 24)):
			bonus = minf(bonus, float(_cfg("torch").get("fade_bonus", bonus)))
	if not is_equal_approx(float(Game.light_sources.get(TORCH_SOURCE, 0.0)), bonus):
		Game.set_light_bonus(bonus, TORCH_SOURCE)
	var dark := enabled() and is_dark_map() and not in_safe_zone() and Game.light_bonus <= 0.0
	Game.set_sight_limit(
		float(_cfg("dark").get("sight_tiles", Game.MAX_SIGHT)) if dark else Game.MAX_SIGHT
	)
	_updating = false


# --- Proviant -------------------------------------------------------------------------


func food_item() -> String:
	return str(ClassRegistry.progression().get("rest", {}).get("item", "ration"))


func food_count() -> int:
	return Party.inventory.count(food_item())


func hunger_state() -> int:
	if hunger_minutes >= int(float(_cfg("food").get("starving_hours", 36)) * 60):
		return Hunger.STARVING
	if hunger_minutes >= _meal_minutes():
		return Hunger.HUNGRY
	return Hunger.SATED


func _meal_minutes() -> int:
	return int(float(_cfg("food").get("meal_hours", 18)) * 60)


## Rechnet die seit dem letzten Aufruf vergangene Spielzeit als Hunger an.
func _pass_time() -> void:
	var before := hunger_state()
	hunger_minutes += maxi(0, World.minutes - _seen_minutes)
	_seen_minutes = World.minutes
	if hunger_minutes >= _meal_minutes() and food_count() > 0:
		_eat()
	var now := hunger_state()
	if now == before:
		return
	if now == Hunger.HUNGRY:
		Events.log_message("Der Proviant ist aus. Die Gruppe wird hungrig.", "warning")
	elif now == Hunger.STARVING:
		Events.log_message("Der Hunger zehrt an der Gruppe.", "warning")
	changed.emit()


## Mahlzeit unterwegs: 1 Proviant je Lebendem; reicht es nicht, wird geteilt.
func _eat() -> void:
	var need := Party.rest_cost()
	if need <= 0:
		return
	var n := mini(need, food_count())
	Party.inventory.remove_item(food_item(), n)
	_feed(float(n) / need)
	Events.log_message("Die Gruppe isst im Gehen (%d Proviant)." % n, "info")


func _feed(share: float) -> void:
	hunger_minutes = roundi(hunger_minutes * (1.0 - clampf(share, 0.0, 1.0)))
	_starve_counter = 0
	changed.emit()


## Ausgehungert: alle paar Schritte etwas TP, nie unter `hp_floor`.
func _starve_step() -> void:
	if hunger_state() != Hunger.STARVING:
		return
	_starve_counter += 1
	if _starve_counter < int(_cfg("food").get("starve_steps", 12)):
		return
	_starve_counter = 0
	var dmg := int(_cfg("food").get("starve_damage", 1))
	for c in Party.get_alive():
		var lowest := maxi(1, ceili(c.hp_max * float(_cfg("food").get("hp_floor", 0.5))))
		if c.hp > lowest:
			c.hp = maxi(lowest, c.hp - dmg)
			Events.character_changed.emit(c)


# --- Rasten ---------------------------------------------------------------------------


## Grund, warum hier nicht gerastet werden kann ("" = möglich). Fehlender Proviant
## verhindert die Rast nicht, er begrenzt nur die Erholung.
func rest_block_reason() -> String:
	if not enabled() or Party.is_wiped():
		return "Niemand kann rasten."
	if Game.mode == Game.Mode.COMBAT:
		return "Nicht im Kampf."
	return ""


## Dauer einer ungestörten Rast in Spielstunden.
func rest_hours() -> int:
	return int(ClassRegistry.progression().get("rest", {}).get("hours", 8))


## Warum man hier sicher ist, sonst wo man sicher rasten könnte. Steht immer im
## Rast-Fenster, damit es auch nach einer Spielpause niemand wissen muss.
func safety_text() -> String:
	var text := LevelRules.safe_text(Game.map, Game.mover.pos)
	if text != "":
		return text
	var texts: Dictionary = _cfg("rest").get("texts", {})
	return str(texts.get("unsafe" if float(_ambush_spot()["chance"]) > 0.0 else "cleared", ""))


## Vorschau für das Rast-Fenster: {"chance", "risk", "table", "have", "need", "cap"}.
func rest_info() -> Dictionary:
	var need := Party.rest_cost()
	var have := mini(need, food_count())
	var share := float(have) / need if need > 0 else 1.0
	var spot := _ambush_spot()
	return {
		"chance": spot["chance"],
		"risk": _risk_label(float(spot["chance"])),
		"table": spot["table"],
		"have": have,
		"need": need,
		"cap": lerpf(float(_cfg("rest").get("cap_without_food", 0.5)), 1.0, share),
	}


## Überfallrisiko an der aktuellen Stelle: {"chance": 0..1, "table": ID}.
func _ambush_spot() -> Dictionary:
	var none := {"chance": 0.0, "table": ""}
	var m := Game.map
	if m == null or in_safe_zone() or bool(Game.get_flag("debug_no_combat", false)):
		return none
	var clear_flag := str(m.meta.get("clear_on_flag", ""))
	if clear_flag != "" and bool(Game.get_flag(clear_flag, false)):
		return none
	var cfg := _cfg("rest")
	var area: Dictionary = cfg.get("biomes", {}).get(m.biome, cfg.get("default", {}))
	area = cfg.get("maps", {}).get(m.id, area)
	var table := str(area.get("table", ""))
	if table.is_empty():
		table = str(Combat.director.random_source_at(Game.mover.pos).get("table", ""))
	var chance := float(area.get("chance", 0.0))
	if table.is_empty() or chance <= 0.0:
		return none
	if not is_dark_map():
		for tag in World.tags():
			chance *= float(cfg.get("tags", {}).get(tag, 1.0))
	if _enemy_near(int(cfg.get("enemy_radius", 4))):
		chance += float(cfg.get("enemy_add", 0.25))
	return {"chance": minf(chance, float(cfg.get("chance_max", 0.6))), "table": table}


func _enemy_near(radius: int) -> bool:
	for e in Game.map.get_entities_of_type(EncounterDirector.SPAWN_TYPE):
		var d := Vector2i(int(e.get("x", 0)), int(e.get("y", 0))) - Game.mover.pos
		if absi(d.x) + absi(d.y) <= radius:
			return true
	return false


func _risk_label(chance: float) -> String:
	for entry: Dictionary in _cfg("rest").get("risk_labels", []):
		if chance <= float(entry.get("up_to", 1.0)) + 0.0001:
			return str(entry.get("text", ""))
	return "hoch"


## Rastet hier. Ergebnis wie Party.rest(), zusätzlich "ambush": bool. Bei einem
## Überfall startet der Kampf sofort danach (Events.encounter_triggered).
func rest() -> Dictionary:
	var reason := rest_block_reason()
	if reason != "":
		return {"ok": false, "text": reason, "ambush": false}
	var info := rest_info()
	var full := rest_hours()
	var hours := full
	var group := ""
	if rng.randf() < float(info["chance"]):
		group = CombatData.pick_group(str(info["table"]), rng)
	if group != "":
		var span: Array = _cfg("rest").get("ambush_hours", [2, 6])
		hours = clampi(rng.randi_range(int(span[0]), int(span[1])), 1, full)
	var report := Party.rest({"cost": info["have"], "cap": info["cap"], "hours": hours})
	report["ambush"] = group != ""
	if group != "" and report["ok"]:
		Events.log_message("Überfall nach %d Stunden Rast." % hours, "warning")
		var enc := {"group": group, "source": "rest", "entity_id": ""}
		if Game.map.meta.has("level"):
			enc["level"] = int(Game.map.meta["level"])
		Events.encounter_triggered.emit(enc)
	elif float(info["cap"]) < 1.0:
		Events.log_message("Zu wenig Proviant: Die Rast bringt weniger.", "warning")
	return report


# --- Ereignisse -----------------------------------------------------------------------


func _on_player_moved(_pos: Vector2i, _facing: int) -> void:
	if enabled() and Game.mode == Game.Mode.EXPLORE:
		_burn(1)
		_pass_time()
		_starve_step()
		_auto_light()
	_update_light()


func _on_map_loaded(_m: DungeonMap) -> void:
	_doused = false
	# Biom und Position stehen erst nach dem Laden fest; den Rest macht player_moved.
	_update_light()


func _on_combat_ended(result: Dictionary) -> void:
	if not enabled() or Game.mode != Game.Mode.EXPLORE:
		return
	_burn(int(result.get("rounds", 0)) * int(_cfg("torch").get("burn_per_combat_round", 1)))
	_pass_time()
	_auto_light()
	_update_light()


## Auch bei direktem Party.rest(): Mahlzeit und vergangene Zeit verrechnen.
func _on_rested(report: Dictionary) -> void:
	hunger_minutes += maxi(0, World.minutes - _seen_minutes)
	_seen_minutes = World.minutes
	_feed(float(report.get("cost", 0)) / maxi(1, Party.rest_cost()))
	_update_light()


# --- Speicherstand --------------------------------------------------------------------


func save_data() -> Dictionary:
	return {
		"torch_left": torch_left,
		"torch_lit": torch_lit,
		"doused": _doused,
		"hunger_minutes": hunger_minutes,
	}


func load_data(data: Dictionary) -> void:
	_loaded = true
	torch_left = clampi(int(data.get("torch_left", 0)), 0, burn_steps())
	torch_lit = bool(data.get("torch_lit", false)) and torch_left > 0
	hunger_minutes = maxi(0, int(data.get("hunger_minutes", 0)))
	_doused = bool(data.get("doused", false))
	_starve_counter = 0


func _on_game_loaded(_slot: int) -> void:
	if not _loaded:
		# Stand vor Paket D: satt beginnen, einmalig Fackeln für den Keller
		reset()
		var gift := int(config.get("legacy_torches", 0))
		if enabled() and gift > 0:
			Party.inventory.add_item(torch_item(), gift)
			Events.log_message("Im Gepäck finden sich %d Fackeln." % gift, "loot")
	_loaded = false
	_seen_minutes = World.minutes
	if enabled():
		_auto_light()
	_update_light()
	changed.emit()
