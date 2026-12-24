extends Node
## Autoload "Combat" – Bereich Kampfsystem (#32–#39), Doku: docs/combat.md.
##
## Klebt die reine Kampflogik (CombatEngine & Co.) an das Spiel:
## - startet Kämpfe auf Events.encounter_triggered (Game.mode = COMBAT,
##   Events.combat_started / combat_ended, Belohnung, Tod),
## - steuert sichtbare Gegner und Zufallszonen (EncounterDirector),
## - Auto-Kampf-Regeln und Idle-Simulation (simulate),
## - Savegame-Provider "combat".
## Party/Inventar/Zauber werden per has_method/`in` an den echten Autoloads
## erkannt; fehlen sie, springen Mocks aus scripts/combat/mocks/ ein.

signal round_ready(round_number: int)
signal round_resolved(events: Array)
signal combat_finished(result: Dictionary)

const SAVE_KEY := "combat"
const INPUT_BLOCK := "combat"
const UI_FALLBACK_DELAY := 0.6
const POISON_STEP_INTERVAL := 4

## Laufender Kampf (für die UI), sonst null.
var engine: CombatEngine = null
## Begegnung des laufenden Kampfes (inkl. "enemies"-Zusammenfassung).
var encounter: Dictionary = {}
## Auto-Kampf-Toggle: Party-Befehle kommen aus den Regeln (#39).
var auto_mode: bool = false
## Von der Kampf-UI gesetzt. Ohne Presenter loggt Combat selbst und – falls
## `auto_without_ui` – kämpft automatisch, damit das Spiel nie hängen bleibt.
var presenter: Object = null
var auto_without_ui: bool = true
## Mock-Party, solange Party.members fehlt/leer ist (eigenständige UI, Tests).
var use_mock_party: bool = true
var director := EncounterDirector.new()
var rng := RandomNumberGenerator.new()

var _auto_rules: Dictionary = {}
var _mock_party: Array = []
var _mock_inventory: CombatMockInventory = null
var _actor_ids: Array = []
var _poison_steps: int = 0


func _ready() -> void:
	rng.randomize()
	director.rng.randomize()
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.encounter_triggered.connect(start_encounter)
	Events.map_loaded.connect(_on_map_loaded)
	Events.player_moved.connect(_on_player_moved)
	Events.cell_entered.connect(_on_cell_entered)
	Events.player_bumped.connect(_on_player_bumped)
	Events.interact_requested.connect(_on_interact_requested)
	get_tree().node_added.connect(_on_node_added)


func in_combat() -> bool:
	return engine != null


# --- Party / Dienste -------------------------------------------------------------------


## Party-Mitglieder: Party.members, sonst (falls erlaubt) die Mock-Party.
func party_members() -> Array:
	if "members" in Party and Party.members is Array and not Party.members.is_empty():
		return Array(Party.members)
	if not use_mock_party:
		return []
	if _mock_party.is_empty():
		_mock_party = CombatMockCharacter.default_party()
	return _mock_party


func inventory() -> Object:
	if "inventory" in Party and Party.inventory != null and Party.inventory.has_method("count"):
		return Party.inventory
	if _mock_inventory == null:
		_mock_inventory = CombatMockInventory.starter()
	return _mock_inventory


func _spell_service() -> Object:
	return Spells if Spells.has_method("cast") else null


## Party übernimmt XP/Gold/Beute selbst bei combat_ended (Bereich Klassen & Party)?
func party_awards_rewards() -> bool:
	return (
		"auto_award_combat" in Party
		and bool(Party.auto_award_combat)
		and "members" in Party
		and not Party.members.is_empty()
	)


## Story-Schwächung (z. B. vault_boss bei Flag velmor_weakened) und Kopie.
func _prepare_encounter(enc: Dictionary) -> Dictionary:
	var out := enc.duplicate(true)
	var flag := str(CombatData.group(str(out.get("group", ""))).get("weaken_flag", ""))
	if not flag.is_empty() and Game.get_flag(flag):
		out["weakened"] = true
	return out


func _make_engine(enc: Dictionary, members: Array, p_rng: RandomNumberGenerator) -> CombatEngine:
	var units: Array = []
	for c in members:
		var u := CombatUnit.from_character(c)
		if Idle.has_method("get_bonus"):
			for stat in ["attack", "defense", "magic"]:
				var b := roundi(float(Idle.get_bonus(stat)))
				if b != 0:
					u.bonus[stat] = b
		units.append(u)
	var enemies := CombatData.build_enemies(enc, p_rng)
	if units.is_empty() or enemies.is_empty():
		return null
	var e := CombatEngine.new()
	e.setup(enc, units, enemies, p_rng)
	e.spells = _spell_service()
	e.inventory = inventory()
	for c in members:
		e.auto_rules[str(c.id)] = get_auto_rules(c)
	return e


# --- Kampfablauf -------------------------------------------------------------------------


## Startet einen Kampf. encounter: {"group" | "monsters", "source", "entity_id", "level"?}.
func start_encounter(enc: Dictionary) -> bool:
	if in_combat():
		return false
	var e := _make_engine(_prepare_encounter(enc), party_members(), rng)
	if e == null:
		push_warning("Kampf: Begegnung ohne Gegner/Party: %s" % [enc])
		return false
	engine = e
	encounter = e.encounter
	# Wetter/Tageszeit wirken für die Dauer des Kampfes (#78)
	var world := get_node_or_null("/root/World")
	var tags: PackedStringArray = world.call("tags") if world else PackedStringArray()
	if world:
		tags.append_array(world.call("local_tags"))
	CombatModifiers.begin(tags)
	var summary: Array = []
	for u in e.enemies:
		summary.append(u.to_summary())
	encounter["enemies"] = summary
	Game.push_input_block(INPUT_BLOCK)
	Game.mode = Game.Mode.COMBAT
	_hide_actor(str(enc.get("entity_id", "")))
	e.begin()
	var gname := str(CombatData.group(str(enc.get("group", ""))).get("name", "Gegner"))
	Events.log_message("Kampf! %s greifen an." % gname, "combat")
	Events.combat_started.emit(encounter)
	round_ready.emit(e.round_number)
	_check_presenter.call_deferred()
	return true


func submit_command(unit_id: String, cmd: Dictionary) -> bool:
	return engine != null and engine.set_command(unit_id, cmd)


## Löst die aktuelle Runde auf. Ohne Presenter werden die Texte direkt geloggt
## und der Kampf bei Ende sofort abgeschlossen; mit Presenter ruft die UI
## nach dem Abspielen finish() auf.
func resolve_round() -> Array:
	if engine == null or engine.state != CombatEngine.State.COMMAND:
		return []
	if auto_mode or presenter == null:
		engine.auto_fill_commands()
	var events := engine.resolve_round()
	if presenter == null:
		for ev in events:
			if not str(ev.get("text", "")).is_empty() and not ev.get("logged", false):
				Events.log_message(str(ev["text"]), "combat")
	round_resolved.emit(events)
	if engine.is_over():
		if presenter == null:
			finish()
	else:
		round_ready.emit(engine.round_number)
	return events


## Debug (#71): Kampf sofort gewinnen. Belohnung und Folgen wie bei einem echten Sieg.
func win_now() -> Array:
	if engine == null or not DebugTools.cheats_enabled():
		return []
	var events := engine.win_now()
	if not events.is_empty():
		Events.log_message("[Debug] Kampf gewonnen.", "system")
		round_resolved.emit(events)
		if presenter == null:
			finish()
	return events


## Kampfende: Belohnung, Entity-Zustand, Modus zurück, combat_ended.
func finish() -> void:
	if engine == null or not engine.is_over():
		return
	var e := engine
	var result := e.result()
	var members: Array = []
	for u in e.party:
		members.append(u.source)
	if result["result"] == "victory":
		if not party_awards_rewards():
			apply_rewards(result, members)
		# Immer, egal wer die Belohnung vergibt (#85)
		_on_entity_defeated(str(result.get("entity_id", "")))
	elif result["result"] == "fled":
		director.pause(str(result.get("entity_id", "")))
	e.end()
	engine = null
	CombatModifiers.clear()
	encounter = {}
	director.combat_finished()
	_refresh_actors()
	Game.pop_input_block(INPUT_BLOCK)
	if result["result"] == "defeat":
		Events.log_message("Niederlage.", "combat")
		Game.mode = Game.Mode.MENU
	else:
		Game.mode = Game.Mode.EXPLORE
	for c in members:
		Events.character_changed.emit(c)
	Events.party_changed.emit()
	Events.combat_ended.emit(result)
	combat_finished.emit(result)


func _check_presenter() -> void:
	if presenter == null and auto_without_ui and in_combat():
		_auto_loop()


## Rückfall ohne Kampf-UI: Runden automatisch im Takt auflösen.
func _auto_loop() -> void:
	while in_combat() and presenter == null:
		await get_tree().create_timer(UI_FALLBACK_DELAY).timeout
		if in_combat() and presenter == null:
			resolve_round()


## XP, Gold, Items, Materialien anwenden (Party/Idle per has_method erkannt).
func apply_rewards(result: Dictionary, members: Array) -> void:
	var xp := int(result.get("xp", 0))
	if xp > 0:
		CombatLoot.distribute_xp(members, xp)
	var gold := int(result.get("gold", 0))
	if gold > 0 and "gold" in Party:
		Party.gold = int(Party.gold) + gold
	var inv := inventory()
	for entry: Dictionary in result.get("loot", []):
		if inv != null and inv.has_method("add_item"):
			inv.add_item(str(entry["item"]), int(entry["count"]))
		Events.item_picked_up.emit(str(entry["item"]), int(entry["count"]))
		var iname := str(CombatData.item(str(entry["item"])).get("name", entry["item"]))
		Events.log_message("Beute: %s ×%d" % [iname, int(entry["count"])], "loot")
	var mats: Dictionary = result.get("materials", {})
	for mid in mats:
		if Idle.has_method("add_resource"):
			Idle.add_resource(str(mid), float(mats[mid]))
	if not mats.is_empty() and Idle.enabled:
		var parts: PackedStringArray = []
		for mid in mats:
			parts.append("%s ×%d" % [mid, int(mats[mid])])
		Events.log_message("Material: " + ", ".join(parts), "loot")


## Wiederbelebung (Kleriker-Zauber, Tempel). hp ≥ 1.
func revive(character: Object, hp: int = 1) -> bool:
	var ok := CombatUnit.from_character(character).revive(hp)
	if ok:
		Events.character_changed.emit(character)
	return ok


# --- Auto-Kampf (#39) ----------------------------------------------------------------------


func list_presets() -> Array:
	return CombatData.presets().values()


## Regeln eines Charakters: gesetzt per set_auto_rules, sonst Preset der Klasse
## (falls vorhanden), sonst "balanced".
func get_auto_rules(character: Object) -> Array:
	var cid := str(character.id)
	var v: Variant = _auto_rules.get(cid, "")
	if v is Array:
		return v
	var presets := CombatData.presets()
	var pid := str(v)
	if pid.is_empty() or not presets.has(pid):
		pid = str(character.class_id) if "class_id" in character else ""
	if not presets.has(pid):
		pid = "balanced"
	return presets.get(pid, {}).get("rules", [])


## rules_or_preset: Array von Regeln oder Preset-ID (String).
func set_auto_rules(character_id: String, rules_or_preset: Variant) -> void:
	_auto_rules[character_id] = rules_or_preset
	if engine != null:
		for c in party_members():
			if str(c.id) == character_id:
				engine.auto_rules[character_id] = get_auto_rules(c)


## Schnelle Simulation ohne UI/Events (Idle, #39). Ergebnisformat wie combat_ended.
## party: Array von Charakteren, Node mit `members` oder null (→ party_members()).
## options: seed (int), max_rounds (int), apply_rewards (bool), inventory (Object),
## log (bool → result["log"] mit allen Texten).
func simulate(enc: Variant, party: Variant = null, options: Dictionary = {}) -> Dictionary:
	var enc_dict: Dictionary = enc if enc is Dictionary else {"group": str(enc)}
	enc_dict = _prepare_encounter(enc_dict)
	if not enc_dict.has("source"):
		enc_dict["source"] = "idle"
	var members: Array = []
	if party is Array:
		members = party
	elif party is Object and "members" in party:
		members = Array(party.members)
	else:
		members = party_members()
	var sim_rng := RandomNumberGenerator.new()
	if options.has("seed"):
		sim_rng.seed = int(options["seed"])
	else:
		sim_rng.randomize()
	var e := _make_engine(enc_dict, members, sim_rng)
	if e == null:
		return {"result": "fled", "xp": 0, "loot": [], "gold": 0, "materials": {}, "rounds": 0}
	e.quiet = true
	if options.has("inventory"):
		e.inventory = options["inventory"]
	e.max_rounds = int(options.get("max_rounds", 100))
	var log_lines: PackedStringArray = []
	# Spells würfelt mit eigenem RNG → für reproduzierbare Simulation mitsetzen.
	var spells_rng: RandomNumberGenerator = null
	var spells_state := 0
	if options.has("seed") and "rng" in Spells and Spells.rng is RandomNumberGenerator:
		spells_rng = Spells.rng
		spells_state = spells_rng.state
		spells_rng.seed = int(options["seed"])
	e.begin()
	while not e.is_over():
		for ev in e.resolve_round():
			if options.get("log", false):
				log_lines.append(str(ev.get("text", "")))
	if spells_rng != null:
		spells_rng.state = spells_state
	var result := e.result()
	if options.get("apply_rewards", false) and result["result"] == "victory":
		apply_rewards(result, members)
	if options.get("log", false):
		result["log"] = log_lines
	e.end()
	return result


## Mehrere Kämpfe hintereinander (Offline-Idle): `source` = Gruppen- oder
## Tabellen-ID (Tabelle → jede Runde neu gewürfelt). Bricht bei Niederlage ab.
## Ergebnis: {"fights", "victories", "defeats", "fled", "xp", "gold",
## "loot": {item_id: n}, "materials": {id: n}, "results": [...]}.
## options wie simulate(); zusätzlich `level` (Begegnungslevel).
func simulate_batch(
	source: String, count: int, party: Variant = null, options: Dictionary = {}
) -> Dictionary:
	var report := {
		"fights": 0,
		"victories": 0,
		"defeats": 0,
		"fled": 0,
		"xp": 0,
		"gold": 0,
		"loot": {},
		"materials": {},
		"results": [],
	}
	var pick_rng := RandomNumberGenerator.new()
	pick_rng.seed = int(options.get("seed", 0)) if options.has("seed") else randi()
	for i in count:
		var group_id := CombatData.pick_group(source, pick_rng)
		if group_id.is_empty():
			break
		var enc := {"group": group_id, "source": "idle"}
		if options.has("level"):
			enc["level"] = int(options["level"])
		var opts := options.duplicate()
		opts["seed"] = pick_rng.randi()
		opts.erase("log")
		var r := simulate(enc, party, opts)
		report["fights"] += 1
		report["results"].append(r)
		match str(r["result"]):
			"victory":
				report["victories"] += 1
				report["xp"] += int(r["xp"])
				report["gold"] += int(r["gold"])
				for entry: Dictionary in r["loot"]:
					var iid := str(entry["item"])
					report["loot"][iid] = int(report["loot"].get(iid, 0)) + int(entry["count"])
				for mid in r["materials"]:
					report["materials"][mid] = (
						int(report["materials"].get(mid, 0)) + int(r["materials"][mid])
					)
			"defeat":
				report["defeats"] += 1
				break
			_:
				report["fled"] += 1
	return report


# --- Begegnungen auf der Karte (#36) ---------------------------------------------------------


func _view() -> DungeonView:
	if not is_inside_tree():
		return null
	return DungeonView.find_in(get_tree())


func _on_map_loaded(map: DungeonMap) -> void:
	_sync_map(map, true)


func _sync_map(map: DungeonMap, entering: bool) -> void:
	var changed := director.setup_map(map, entering)
	for eid in changed:
		Events.entity_changed.emit(str(eid))
	# DungeonView.set_map() leert die Actors nach uns → verzögert setzen.
	_refresh_actors.call_deferred()


func _on_node_added(node: Node) -> void:
	if node is DungeonView:
		_refresh_actors.call_deferred()


## Sichtbare Gegner als Actors in der DungeonView (nur eigene IDs anfassen).
func _refresh_actors() -> void:
	var view := _view()
	if view == null:
		return
	for aid in _actor_ids:
		view.remove_actor(str(aid))
	_actor_ids.clear()
	if view.map != director.map:
		return
	for e in director.roamers():
		var tex := load(EncounterDirector.sprite_of(e)) as Texture2D
		if tex == null:
			continue
		var aid := str(e.get("id", ""))
		var cell := Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))
		view.set_actor(aid, cell, tex, view.sprite_size_for(tex, e.get("props", {})))
		_actor_ids.append(aid)


## Der angreifende Gegner wird im Kampf als 2D-Sprite gezeigt – Billboard ausblenden.
func _hide_actor(entity_id: String) -> void:
	var view := _view()
	if view != null and entity_id in _actor_ids:
		view.remove_actor(entity_id)
		_actor_ids.erase(entity_id)


func _on_player_moved(pos: Vector2i, _facing: int) -> void:
	if Game.get_flag("debug_no_combat", false):  # Debug-Cheat (#71)
		return
	if in_combat() or Game.mode != Game.Mode.EXPLORE:
		return
	_tick_poison()
	var res := director.on_player_moved(pos)
	if not (res[0] as Array).is_empty():
		_refresh_actors()
	var enc: Dictionary = res[1]
	if not enc.is_empty():
		Events.encounter_triggered.emit(enc)


func _on_cell_entered(cell: Vector2i) -> void:
	if Game.get_flag("debug_no_combat", false):  # Debug-Cheat (#71)
		return
	if in_combat() or Game.mode != Game.Mode.EXPLORE:
		return
	var enc := director.on_cell_entered(cell, World.tags() + World.local_tags())
	if not enc.is_empty():
		Events.encounter_triggered.emit(enc)


func _on_player_bumped(pos: Vector2i, dir: int, reason: String) -> void:
	if Game.get_flag("debug_no_combat", false):  # Debug-Cheat (#71)
		return
	if reason == "blocker":
		_engage_at(pos + Dir.vec(dir))


func _on_interact_requested(cell: Vector2i, _dir: int) -> void:
	if Game.get_flag("debug_no_combat", false):  # Debug-Cheat (#71)
		return
	_engage_at(cell)


func _engage_at(cell: Vector2i) -> void:
	if in_combat() or Game.mode != Game.Mode.EXPLORE:
		return
	var e := director.roamer_at(cell)
	if not e.is_empty():
		Events.encounter_triggered.emit(director.encounter_for(e))


func _on_entity_defeated(entity_id: String) -> void:
	if entity_id.is_empty() or not director.defeat(entity_id):
		return
	var view := _view()
	if view != null:
		view.remove_actor(entity_id)
	_actor_ids.erase(entity_id)
	Events.entity_changed.emit(entity_id)


## Gift wirkt auch außerhalb des Kampfes: alle 4 Schritte 1 Schaden (nie tödlich).
func _tick_poison() -> void:
	_poison_steps += 1
	if _poison_steps < POISON_STEP_INTERVAL:
		return
	_poison_steps = 0
	for c in party_members():
		if c.status.has("poison") and int(c.hp) > 1:
			c.hp = int(c.hp) - 1
			Events.character_changed.emit(c)


# --- Savegame ---------------------------------------------------------------------------------


func save_data() -> Dictionary:
	var d := director.save_data()
	d["auto_rules"] = _auto_rules.duplicate(true)
	d["auto_mode"] = auto_mode
	if not _mock_party.is_empty():
		var mp: Array = []
		for c in _mock_party:
			mp.append(c.to_dict())
		d["mock_party"] = mp
	if _mock_inventory != null:
		d["mock_inventory"] = _mock_inventory.items.duplicate()
	return d


func load_data(data: Dictionary) -> void:
	director.load_data(data)
	_auto_rules = data.get("auto_rules", {}).duplicate(true)
	auto_mode = bool(data.get("auto_mode", false))
	_mock_party.clear()
	for d in data.get("mock_party", []):
		_mock_party.append(CombatMockCharacter.from_dict(d))
	if data.has("mock_inventory"):
		_mock_inventory = CombatMockInventory.new()
		_mock_inventory.items = data["mock_inventory"].duplicate()
	if Game.map != null:
		_sync_map(Game.map, false)


## Testisolation / neues Spiel.
func reset() -> void:
	engine = null
	CombatModifiers.clear()
	encounter = {}
	presenter = null
	auto_mode = false
	_auto_rules.clear()
	_mock_party.clear()
	_mock_inventory = null
	_actor_ids.clear()
	director = EncounterDirector.new()
	director.rng.randomize()
	Game.pop_input_block(INPUT_BLOCK)
