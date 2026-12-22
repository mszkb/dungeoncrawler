class_name EncounterDirector
extends RefCounted
## Begegnungen auf der Karte (#36): sichtbare Gegner (`monster_spawn`) und
## Zufallszonen (`encounter_zone`). Reine Logik auf einer DungeonMap – der
## Combat-Autoload verdrahtet sie mit Events/DungeonView. Bewegung ohne Tween:
## nach jedem Schritt der Party springt ein Gegner höchstens ein Tile.

const SPAWN_TYPE := "monster_spawn"
const ZONE_TYPE := "encounter_zone"
const DEFAULT_AGGRO := 4
## Rückfall für min_steps aus data/combat/random_encounters.json.
const REST_STEPS := 12
const FLEE_PAUSE := 3

var map: DungeonMap
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## map_id -> [entity_id] dauerhaft besiegter Gegner.
var defeated: Dictionary = {}
## map_id -> [entity Dictionary] besiegte Gegner mit respawn, kehren beim
## nächsten Betreten der Karte zurück.
var respawn_pool: Dictionary = {}
## entity_id -> verbleibende Pausenschritte (nach Flucht).
var paused: Dictionary = {}
## Schritte seit dem letzten Kampf bzw. dem Betreten der Karte.
var steps_since_combat: int = 0
## Regeln für Zufallskämpfe (#83), im Test ersetzbar.
var rules: Dictionary = CombatData.random_rules()


## Karte übernehmen: besiegte entfernen, Respawns zurücklegen, Sprites für
## set_actor umstellen. Gibt die IDs geänderter Entities zurück.
func setup_map(p_map: DungeonMap, entering: bool = true) -> Array:
	map = p_map
	paused.clear()
	var changed: Array = []
	if map == null:
		return changed
	if entering:
		steps_since_combat = 0
	if entering and respawn_pool.has(map.id):
		for e: Dictionary in respawn_pool[map.id]:
			if map.get_entity(str(e.get("id", ""))).is_empty():
				map.add_entity(e.duplicate(true))
				changed.append(str(e.get("id", "")))
		respawn_pool.erase(map.id)
	for eid in defeated.get(map.id, []):
		if map.remove_entity(str(eid)):
			changed.append(str(eid))
	for e in map.get_entities_of_type(SPAWN_TYPE):
		var props: Dictionary = e.get("props", {})
		if props.has("sprite"):
			props["actor_sprite"] = props["sprite"]
			props.erase("sprite")
			changed.append(str(e.get("id", "")))
		props["blocks"] = true
		e["props"] = props
	return changed


func roamers() -> Array[Dictionary]:
	if map == null:
		var none: Array[Dictionary] = []
		return none
	return map.get_entities_of_type(SPAWN_TYPE)


func roamer_at(cell: Vector2i) -> Dictionary:
	for e in roamers():
		if _cell(e) == cell:
			return e
	return {}


static func _cell(e: Dictionary) -> Vector2i:
	return Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))


## Sprite-Pfad eines sichtbaren Gegners (props → Gruppe → Platzhalter).
static func sprite_of(e: Dictionary) -> String:
	var props: Dictionary = e.get("props", {})
	if props.has("actor_sprite"):
		return CombatData.sprite_path(str(props["actor_sprite"]))
	return CombatData.group_sprite(str(props.get("group", "")))


func encounter_for(e: Dictionary, source: String = "map") -> Dictionary:
	var props: Dictionary = e.get("props", {})
	var enc := {
		"group": str(props.get("group", "")), "source": source, "entity_id": e.get("id", "")
	}
	if props.has("level"):
		enc["level"] = int(props["level"])
	elif map != null and map.meta.has("level"):
		enc["level"] = int(map.meta["level"])
	return enc


## Nach einem Schritt der Party: Gegner bewegen, dann Kontakt prüfen.
## Gibt [bewegte Entity-IDs, Begegnung oder {}] zurück.
func on_player_moved(player: Vector2i) -> Array:
	steps_since_combat += 1
	var moved: Array = []
	if map == null:
		return [moved, {}]
	for e in roamers():
		var eid := str(e.get("id", ""))
		if paused.has(eid):
			continue
		if _move_roamer(e, player):
			moved.append(eid)
	for eid in paused.keys():
		paused[eid] = int(paused[eid]) - 1
		if paused[eid] <= 0:
			paused.erase(eid)
	return [moved, contact(player)]


## Benachbarter, nicht pausierter Gegner ohne Wand dazwischen → Begegnung.
func contact(player: Vector2i) -> Dictionary:
	for e in roamers():
		if paused.has(str(e.get("id", ""))):
			continue
		var c := _cell(e)
		var d := c - player
		if absi(d.x) + absi(d.y) != 1:
			continue
		var dir := _dir_of(d)
		if not map.edge_blocks_movement(player, dir):
			return encounter_for(e)
	return {}


static func _dir_of(v: Vector2i) -> int:
	for d in 4:
		if Dir.vec(d) == v:
			return d
	return Dir.N


func _move_roamer(e: Dictionary, player: Vector2i) -> bool:
	var props: Dictionary = e.get("props", {})
	var mode := str(props.get("move", "static"))
	var c := _cell(e)
	var options: Array = []
	match mode:
		"chase":
			var d := player - c
			if absi(d.x) + absi(d.y) > int(props.get("aggro", DEFAULT_AGGRO)):
				return false
			if absi(d.x) + absi(d.y) <= 1:
				return false
			var primary := Vector2i(signi(d.x), 0)
			var secondary := Vector2i(0, signi(d.y))
			if absi(d.y) > absi(d.x):
				var tmp := primary
				primary = secondary
				secondary = tmp
			for v in [primary, secondary]:
				if v != Vector2i.ZERO:
					options.append(v)
		"wander":
			if rng.randf() >= 0.4:
				return false
			var dirs := [0, 1, 2, 3]
			for i in range(dirs.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t: int = dirs[i]
				dirs[i] = dirs[j]
				dirs[j] = t
			for dd in dirs:
				options.append(Dir.vec(dd))
		_:
			return false
	for v: Vector2i in options:
		if _can_step(c, v, player):
			e["x"] = c.x + v.x
			e["y"] = c.y + v.y
			return true
	return false


func _can_step(from: Vector2i, v: Vector2i, player: Vector2i) -> bool:
	var to := from + v
	if to == player or not map.is_walkable(to) or LevelRules.is_safe(map, to):
		return false
	if map.edge_blocks_movement(from, _dir_of(v)):
		return false
	return not map.has_blocking_entity(to)


## Zufallsbegegnung beim Betreten eines Feldes (#83). Eine `encounter_zone` hat
## Vorrang vor der kartenweiten Regel, `chance: 0` macht sie zum sicheren Bereich.
## `tags`: Bedingungen für Modifikatoren (World.tags()).
func on_cell_entered(cell: Vector2i, tags: PackedStringArray = PackedStringArray()) -> Dictionary:
	if map == null or steps_since_combat < min_steps():
		return {}
	var source := random_source_at(cell, tags)
	if source.is_empty() or rng.randf() >= float(source["chance"]) * tension():
		return {}
	var group_id := CombatData.pick_group(str(source["table"]), rng)
	if group_id.is_empty():
		return {}
	var enc := {"group": group_id, "source": "random", "entity_id": source["entity_id"]}
	if source.has("level"):
		enc["level"] = int(source["level"])
	elif map.meta.has("level"):
		enc["level"] = int(map.meta["level"])
	return enc


func min_steps() -> int:
	return int(rules.get("min_steps", REST_STEPS))


## Faktor auf die Chance (#83): 0 in der Ruhephase, danach mit jedem Schritt höher,
## nach `ramp_steps` Schritten 1, höchstens `ramp_max`. Ohne `ramp_steps` konstant 1.
func tension() -> float:
	var over := steps_since_combat - min_steps() + 1
	if over <= 0:
		return 0.0
	var ramp := float(rules.get("ramp_steps", 0))
	if ramp <= 0.0:
		return 1.0
	return minf(over / ramp, float(rules.get("ramp_max", 1.0)))


## Zufallsquelle für ein Feld: {table, chance (0..1), entity_id, level?} oder {}.
func random_source_at(cell: Vector2i, tags: PackedStringArray = PackedStringArray()) -> Dictionary:
	if map == null or _near_npc(cell) or LevelRules.is_safe(map, cell):
		return {}
	var area: Dictionary = rules.get("areas", {}).get(map.id, {})
	var source := {}
	for z in map.get_entities_of_type(ZONE_TYPE):
		var props: Dictionary = z.get("props", {})
		var size := Vector2i(maxi(1, int(props.get("w", 1))), maxi(1, int(props.get("h", 1))))
		if not Rect2i(_cell(z), size).has_point(cell):
			continue
		source = {
			"table": str(props.get("table", "")),
			"chance": float(props.get("chance", 0.05)) * float(area.get("zone_scale", 1.0)),
			"entity_id": z.get("id", ""),
		}
		if props.has("level"):
			source["level"] = props["level"]
		break
	if source.is_empty():
		# Befriedete Karten (meta clear_on_flag) haben auch keine Zufallskämpfe mehr.
		var clear_flag := str(map.meta.get("clear_on_flag", ""))
		if not area.has("table") or (clear_flag != "" and Game.get_flag(clear_flag, false)):
			return {}
		source = {
			"table": str(area["table"]), "chance": float(area.get("chance", 0.0)), "entity_id": ""
		}
	var modifiers: Dictionary = area.get("modifiers", {})
	for tag in tags:
		source["chance"] = float(source["chance"]) * float(modifiers.get(tag, 1.0))
	return source


func _near_npc(cell: Vector2i) -> bool:
	var radius := int(rules.get("npc_safe_radius", 0))
	if radius <= 0:
		return false
	for e in map.get_entities_of_type("npc"):
		var d := _cell(e) - cell
		if absi(d.x) + absi(d.y) <= radius:
			return true
	return false


## Sieg über einen sichtbaren Gegner: Entity entfernen (respawn → Pool).
func defeat(entity_id: String) -> bool:
	if map == null:
		return false
	var e := map.get_entity(entity_id)
	if e.is_empty() or e.get("type", "") != SPAWN_TYPE:
		return false
	if e.get("props", {}).get("respawn", false):
		if not respawn_pool.has(map.id):
			respawn_pool[map.id] = []
		respawn_pool[map.id].append(e.duplicate(true))
	else:
		if not defeated.has(map.id):
			defeated[map.id] = []
		if entity_id not in defeated[map.id]:
			defeated[map.id].append(entity_id)
	map.remove_entity(entity_id)
	return true


func pause(entity_id: String, steps: int = FLEE_PAUSE) -> void:
	paused[entity_id] = steps


func combat_finished() -> void:
	steps_since_combat = 0


func save_data() -> Dictionary:
	return {
		"defeated": defeated.duplicate(true),
		"respawn": respawn_pool.duplicate(true),
		"steps": steps_since_combat,
	}


func load_data(data: Dictionary) -> void:
	defeated = data.get("defeated", {}).duplicate(true)
	respawn_pool = data.get("respawn", {}).duplicate(true)
	steps_since_combat = int(data.get("steps", 0))
