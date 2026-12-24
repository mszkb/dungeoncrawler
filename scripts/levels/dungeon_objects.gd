class_name DungeonObjects
extends Node
## Interaktive Dungeon-Objekte (Bereich Levels, #55). Hört auf den Events-Bus:
## - `interact_requested` (Taste vor einem Feld): Türen, Hebel/Schalter, Schilder,
##   Truhen, Gegenstände, Geheimtüren suchen, Fallen entschärfen
## - `cell_entered`: Treppen, Teleporter, Fallen, Druckplatten, Gegenstände,
##   Trigger, Rast-Zonen
## - `player_bumped`: Illusionswände (man läuft hindurch)
## - `player_moved`: Fallen entdecken (Wahrnehmung des Diebs)
## Kartenzustand ändert sich nur über `Game.set_edge()` bzw. Entity-Props +
## `Events.entity_changed` – das Savegame (Game.map_states) speichert ihn mit.
## Props-Referenz: docs/level-design.md, Abschnitt "Objekte".
##
## Ambiente & Ebenenwechsel (#54) übernimmt das Kind `LevelAmbience`.

const SAVE_KEY := "levels"
const SFX := "res://assets/sfx/%s.ogg"
const PIT_DAMAGE := 4
## Wahrscheinlichkeiten (0..1) = Basis + Skill * Faktor - Schwierigkeit * Faktor
const DISARM_BASE := 0.35
const SKILL_FACTOR := 0.08
## Bodenfallen, über die man mit dem Schweben-Zauber hinweggleitet.
const FLOOR_TRAPS := ["pit", "spikes"]
## Geschlossener Kantenwert, wenn eine Kanten-Entity offen startet.
const CLOSED_BY_TYPE := {
	"door": DungeonMap.Edge.DOOR,
	"gate": DungeonMap.Edge.GRATE,
	"secret": DungeonMap.Edge.SECRET,
	"illusion": DungeonMap.Edge.SECRET,
}

## Zugriff auf Party/Inventar (tolerant gegenüber Stub-Autoload).
var party := PartyAccess.new()
## Spiel-Log-Zeilen dieses Objekts (für Tests/Debug, letzte 20).
var last_messages: PackedStringArray = PackedStringArray()
var ambience: LevelAmbience
var flavor: SceneFlavor

## Sammelt beim Benutzen die gesagten Texte (null = nicht sammeln).
var _collect: Variant = null
var _last_cell := Vector2i(-999, -999)
var _last_map_id := ""


func _ready() -> void:
	Events.interact_requested.connect(_on_interact)
	Events.cell_entered.connect(_on_cell_entered)
	Events.player_bumped.connect(_on_player_bumped)
	Events.player_moved.connect(_on_player_moved)
	Events.map_loaded.connect(_on_map_loaded)
	Events.flag_changed.connect(_on_flag_changed)
	SaveSystem.register_provider(SAVE_KEY, self)
	ambience = LevelAmbience.new()
	ambience.name = "LevelAmbience"
	add_child(ambience)
	flavor = SceneFlavor.new()
	flavor.name = "SceneFlavor"
	add_child(flavor)


func _exit_tree() -> void:
	SaveSystem.unregister_provider(SAVE_KEY)


func _map() -> DungeonMap:
	return Game.map


## `show_text` = false: nur ins Log, nicht in den Text-Modus (Routine wie „Tür öffnet sich“).
func _say(text: String, category := "info", show_text := true) -> void:
	if _collect != null and show_text:
		_collect.append(text)
	last_messages.append(text)
	if last_messages.size() > 20:
		last_messages.remove_at(0)
	Events.log_message(text, category)


func _sfx(id: String) -> void:
	Audio.play_sfx(SFX % id)


func _changed(e: Dictionary) -> void:
	Events.entity_changed.emit(str(e.get("id", "")))


# --- Interaktion ------------------------------------------------------------------------


## Benutzen (Leertaste/F): alles, was dabei gesagt wird, geht zusätzlich als ein Text an
## den Text-Modus des unteren Rands (Events.flavor_text, #72) – nicht bei Anlaufen/Fallen.
func _on_interact(cell: Vector2i, dir: int) -> void:
	_collect = []
	_interact_at(cell, dir)
	var lines: Array = _collect
	_collect = null
	if not lines.is_empty():
		Events.flavor_text.emit("\n".join(PackedStringArray(lines)), "")


func _interact_at(cell: Vector2i, dir: int) -> void:
	var map := _map()
	if map == null:
		return
	var here := Game.mover.pos
	# 1. Wand-Objekte an der Wand vor der Party (eigene Zelle, facing == dir)
	for e in map.get_entities_at(here):
		if e.has("facing") and int(e["facing"]) == dir and _use_wall_object(e):
			return
	# 2. Kante vor der Party (Tür, Geheimtür, Gitter)
	if _use_edge(here, dir):
		return
	# 3. Objekte auf dem Feld davor (nur wenn die Kante nicht blockiert)
	if map.edge_blocks_sight(here, dir) and map.get_edge(here, dir) != DungeonMap.Edge.GRATE:
		return
	for e in map.get_entities_at(cell):
		if _use_floor_object(e):
			return


## Benutzt ein Wand-Objekt. true = behandelt.
func _use_wall_object(e: Dictionary) -> bool:
	match str(e.get("type", "")):
		"lever", "switch":
			activate_switch(e)
			return true
		"sign":
			_say(Party.fill_names(str(e.get("props", {}).get("text", "..."))))
			Events.entity_examined.emit(str(e.get("id", "")))
			return true
		"secret":
			var p: Dictionary = e.get("props", {})
			if p.has("edge") and str(p.get("reveal", "button")) == "button":
				reveal_secret(e)
				return true
	return false


func _use_edge(here: Vector2i, dir: int) -> bool:
	var map := _map()
	var edge := map.get_edge(here, dir)
	match edge:
		DungeonMap.Edge.DOOR:
			_try_open_door(here, dir)
			return true
		DungeonMap.Edge.DOOR_OPEN:
			var door := LevelRules.edge_entity_at(map, here, dir, ["door"])
			if door.get("props", {}).get("mechanism", false):
				_say("Die Tür bewegt sich keinen Zoll.")
				return true
			Game.set_edge(here, dir, DungeonMap.Edge.DOOR)
			_sfx("door_close")
			_say("Die Tür schließt sich.", "info", false)
			return true
		DungeonMap.Edge.SECRET:
			var sec := LevelRules.edge_entity_at(map, here, dir, ["secret", "illusion"])
			if sec.is_empty():
				Game.set_edge(here, dir, DungeonMap.Edge.OPEN)
				_sfx("secret")
				_say("Ein Teil der Wand gibt nach: ein Durchgang.")
				return true
			var reveal := str(sec.get("props", {}).get("reveal", "search"))
			if sec.get("type") == "secret" and reveal == "search":
				reveal_secret(sec)
				return true
			return false
		DungeonMap.Edge.GRATE:
			var gate := LevelRules.edge_entity_at(map, here, dir, ["gate"])
			var other := BiomeTheme.load_biome(Game.map.biome).grate_text
			if other.is_empty():
				other = "Ein schweres Gitter versperrt den Weg."
			_say(str(gate.get("props", {}).get("text", other)))
			return true
	return false


func _try_open_door(here: Vector2i, dir: int) -> void:
	var map := _map()
	var door := LevelRules.edge_entity_at(map, here, dir, ["door"])
	var p: Dictionary = door.get("props", {})
	if p.get("mechanism", false):
		_say(str(p.get("text", "Die Tür hat keinen Griff. Irgendwo muss ein Mechanismus sein.")))
		_sfx("door_locked")
		return
	if p.get("locked", false):
		if _asks_password(p) or not _unlock(door, "Tür"):
			return
	Game.set_edge(here, dir, DungeonMap.Edge.DOOR_OPEN)
	_sfx("door_open")
	_say("Die Tür öffnet sich.", "info", false)


## Tür mit Losungswort (`password_dialog`, `password_flag`): Mit dem Schlüssel im Gepäck fragt
## sie im Dialog danach. Das richtige Wort setzt das Flag, das schließt auf (_open_gates).
func _asks_password(p: Dictionary) -> bool:
	var flag := str(p.get("password_flag", ""))
	if flag.is_empty() or Game.get_flag(flag):
		return false
	for k in LevelRules.required_keys(p):
		if not party.has_item(k):
			return false
	_sfx("door_locked")
	return Dialog.start(str(p.get("password_dialog", "")))


## Öffnet auf dieser Karte die Türen, deren Losungswort gerade gesagt wurde.
func _open_gates(flag: String) -> void:
	if _map() == null:
		return
	for e in _map().get_entities_of_type("door"):
		var p: Dictionary = e.get("props", {})
		if str(p.get("password_flag", "")) != flag or not p.get("locked", false):
			continue
		p["locked"] = false
		var edge := LevelRules.entity_edge(e)
		Game.set_edge(edge[0], edge[1], DungeonMap.Edge.DOOR_OPEN)
		_sfx("door_open")
		_changed(e)


## Stände, in denen eine Tür schon offen war, bevor sie ein Losungswort verlangte.
func _remember_open_gates() -> void:
	for m: DungeonMap in Game.map_states.values():
		for e in m.get_entities_of_type("door"):
			var p: Dictionary = e.get("props", {})
			var flag := str(p.get("password_flag", ""))
			if not flag.is_empty() and not p.get("locked", false) and not Game.get_flag(flag):
				Game.set_flag(flag)


## Versucht eine verschlossene Tür/Truhe aufzuschließen (Schlüssel, Flags).
## true = jetzt offen. Meldet selbst, was fehlt.
func _unlock(e: Dictionary, what: String) -> bool:
	var p: Dictionary = e.get("props", {})
	var flag := str(p.get("requires_flag", ""))
	if not flag.is_empty() and not Game.get_flag(flag):
		_say(str(p.get("locked_text", "Die %s ist verschlossen." % what)))
		_sfx("door_locked")
		return false
	if p.has("requires"):  # Dialog-Bedingung, z. B. ein begonnener Auftrag
		if not Dialog.evaluate(p["requires"]):
			_say(str(p.get("locked_text", "Die %s ist verschlossen." % what)))
			_sfx("door_locked")
			return false
		flag = "requires"
	var keys := LevelRules.required_keys(p)
	var missing: Array[String] = []
	for k in keys:
		if not party.has_item(k):
			missing.append(k)
	if keys.is_empty() and flag.is_empty():
		# verschlossen ohne Schlüssel: nur Dietrich (Dieb) oder Mechanismus
		var lp := party.check(PartyAccess.SKILL_LOCKPICK, int(p.get("difficulty", 1)))
		if lp[0]:
			_say("%s knackt das Schloss." % PartyAccess.member_name(lp[1]))
		else:
			_say(str(p.get("locked_text", "Die %s ist verschlossen." % what)))
			_sfx("door_locked")
			return false
	elif not missing.is_empty():
		var n := keys.size()
		if n > 1:
			_say(
				(
					"Verschlossen. %s mit %d Schlössern, %d Schlüssel fehlen."
					% [what, n, missing.size()]
				)
			)
		else:
			_say(str(p.get("locked_text", "Die %s ist verschlossen." % what)))
		_sfx("door_locked")
		return false
	else:
		for k in keys:
			if p.get("consume_key", false):
				party.remove_item(k)
		_say(str(p.get("unlock_text", "%s aufgeschlossen." % what)))
	p["locked"] = false
	e["props"] = p
	_changed(e)
	return true


func _use_floor_object(e: Dictionary) -> bool:
	match str(e.get("type", "")):
		"chest":
			open_chest(e)
			return true
		"sign":
			_say(Party.fill_names(str(e.get("props", {}).get("text", "..."))))
			Events.entity_examined.emit(str(e.get("id", "")))
			return true
		"stairs":
			if e.get("props", {}).get("locked", false):
				try_open_passage(e)
				return true
		"campfire":
			Events.rest_requested.emit()
			return true
		"item":
			pick_up(e)
			return true
		"trap":
			var p: Dictionary = e.get("props", {})
			if p.get("armed", true) and not p.get("hidden", false):
				try_disarm(e)
				return true
		"switch", "lever":
			if not e.has("facing"):
				activate_switch(e)
				return true
	return false


## Verschlossener Durchgang (stairs mit locked + blocks, z. B. das Turmtor): braucht alle
## Gegenstände aus `key` im Gepäck. `partial_text` = nur ein Teil davon vorhanden.
## Beim Öffnen: `sprite_open` und `open_effects` (Dialog-Effekte). true = jetzt offen.
func try_open_passage(e: Dictionary) -> bool:
	var p: Dictionary = e.get("props", {})
	var keys := LevelRules.required_keys(p)
	var owned := keys.filter(func(k: String) -> bool: return party.has_item(k)).size()
	Events.entity_examined.emit(str(e.get("id", "")))
	if owned < keys.size():
		var text := str(p.get("locked_text", "Verschlossen."))
		_say(str(p.get("partial_text", text)) if owned > 0 else text)
		_sfx("door_locked")
		return false
	p["locked"] = false
	p["blocks"] = false
	if p.has("sprite_open"):
		p["sprite"] = p["sprite_open"]
	e["props"] = p
	_sfx("grate")
	if p.has("open_sfx"):
		Audio.play_sfx(str(p["open_sfx"]))
	_say(str(p.get("unlock_text", "Aufgeschlossen.")))
	Dialog.apply_effects(p.get("open_effects", []))
	_changed(e)
	return true


# --- Schalter, Hebel, Platten, Sequenzen ------------------------------------------------


## Hebel/Schalter umlegen (öffentlich, z. B. für Zauber "Telekinese").
func activate_switch(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	if p.get("once", false) and p.get("used", false):
		_say(str(p.get("used_text", "Es rührt sich nichts mehr.")))
		return
	var on := not bool(p.get("on", false))
	p["on"] = on
	p["used"] = true
	if p.has("sprite_on"):
		if not p.has("sprite_off"):
			p["sprite_off"] = p.get("wall_sprite", p.get("sprite", ""))
		var key := "wall_sprite" if e.has("facing") else "sprite"
		p[key] = p["sprite_on"] if on else p["sprite_off"]
	e["props"] = p
	_changed(e)
	_sfx("lever")
	if p.has("text"):
		_say(str(p["text"]))
	elif e.get("type") == "lever":
		_say("Der Hebel ist umgelegt. Etwas rumpelt.")
	else:
		_say("Klick.", "info", false)
	if p.has("sequence"):
		_sequence_input(str(p["sequence"]), str(e.get("id", "")))
	else:
		apply_targets(e, "toggle" if not p.has("action") else str(p["action"]))


func _activate_plate(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	if p.get("once", false) and p.get("used", false):
		return
	p["used"] = true
	p["on"] = true
	e["props"] = p
	_sfx("lever")
	_say(str(p.get("text", "Klick. Eine Bodenplatte senkt sich.")))
	if p.has("sequence"):
		_sequence_input(str(p["sequence"]), str(e.get("id", "")))
	else:
		apply_targets(e, str(p.get("action", "toggle")))


func _release_plate(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	if not p.get("momentary", false) or not p.get("on", false):
		return
	p["on"] = false
	e["props"] = p
	apply_targets(e, "toggle")


func _sequence_input(seq_id: String, switch_id: String) -> void:
	var seq := _map().get_entity(seq_id)
	if seq.is_empty():
		return
	var p: Dictionary = seq.get("props", {})
	if p.get("solved", false):
		return
	var order: Array = p.get("order", [])
	var progress: Array = p.get("progress", [])
	if progress.size() < order.size() and str(order[progress.size()]) == switch_id:
		progress.append(switch_id)
	else:
		progress = []
		if str(order[0]) == switch_id:
			progress.append(switch_id)
		else:
			_say(str(p.get("fail_text", "Die Runen flackern und erlöschen.")))
	p["progress"] = progress
	if progress.size() == order.size():
		p["solved"] = true
		_sfx("secret")
		_say(str(p.get("text", "Die Runen leuchten auf – ein Mechanismus setzt sich in Gang!")))
		seq["props"] = p
		apply_targets(seq, str(p.get("action", "open")))
	seq["props"] = p
	_changed(seq)


## Wendet die Ziele eines Aktivators an. action: "toggle" | "open" | "close".
func apply_targets(source: Dictionary, action: String) -> void:
	for t in LevelRules.targets_of(source):
		apply_target(t, action)


func apply_target(target: String, action: String) -> void:
	var map := _map()
	var pt := LevelRules.parse_target(target)
	match pt["kind"]:
		"flag":
			var f: String = pt["flag"]
			var v := not bool(Game.get_flag(f)) if action == "toggle" else action == "open"
			Game.set_flag(f, v)
		"edge":
			_operate_edge(pt["cell"], pt["dir"], action, {})
		"entity":
			var e := map.get_entity(pt["id"])
			if e.is_empty():
				push_warning("Ziel '%s' fehlt auf Karte '%s'" % [target, map.id])
				return
			var t := str(e.get("type", ""))
			var p: Dictionary = e.get("props", {})
			if t in LevelRules.EDGE_TYPES:
				var ed := LevelRules.entity_edge(e)
				if not ed.is_empty():
					_operate_edge(ed[0], ed[1], action, e)
			elif t == "trap":
				p["armed"] = action == "close" or (action == "toggle" and not p.get("armed", true))
				e["props"] = p
				_changed(e)
			elif t in ["lever", "switch"]:
				activate_switch(e)
			elif t == "trigger":
				_fire_trigger(e, true)
			else:
				# Teleporter, Treppen, Deko-Blocker ...: aktiv umschalten
				var active := LevelRules.is_active(e)
				active = not active if action == "toggle" else action == "open"
				p["active"] = active
				if p.has("blocks_when_active"):
					p["blocks"] = active
				if p.has("sprite_inactive") or p.has("sprite_active"):
					p["sprite"] = p.get("sprite_active" if active else "sprite_inactive", "")
					if str(p["sprite"]).is_empty():
						p.erase("sprite")
				e["props"] = p
				_changed(e)


## Öffnet/schließt eine Kante. Der geschlossene Wert wird in der Entity gemerkt
## (props.closed_edge), damit z. B. ein Gitter wieder zum Gitter wird.
func _operate_edge(cell: Vector2i, dir: int, action: String, e: Dictionary) -> void:
	var map := _map()
	var cur := map.get_edge(cell, dir)
	var p: Dictionary = e.get("props", {})
	var closed := int(p.get("closed_edge", -1))
	if closed < 0:
		closed = cur
		if LevelRules.is_open_edge(cur):
			closed = CLOSED_BY_TYPE.get(str(e.get("type", "")), DungeonMap.Edge.WALL)
		if not e.is_empty():
			p["closed_edge"] = closed
			e["props"] = p
	var is_open := LevelRules.is_open_edge(cur)
	var want_open := not is_open if action == "toggle" else action == "open"
	if want_open == is_open:
		return
	if want_open:
		if closed == DungeonMap.Edge.DOOR and p.get("locked", false):
			p["locked"] = false
		Game.set_edge(cell, dir, LevelRules.opened_edge(closed))
		_sfx("grate" if closed == DungeonMap.Edge.GRATE else "door_open")
	else:
		Game.set_edge(cell, dir, closed)
		_sfx("grate" if closed == DungeonMap.Edge.GRATE else "door_close")
	if not e.is_empty():
		_changed(e)


# --- Geheimtüren & Illusionen -----------------------------------------------------------


func reveal_secret(e: Dictionary) -> void:
	var ed := LevelRules.entity_edge(e)
	if ed.is_empty():
		return
	var p: Dictionary = e.get("props", {})
	if _map().get_edge(ed[0], ed[1]) != DungeonMap.Edge.SECRET:
		_say("Hier ist nichts mehr zu finden.")
		return
	Game.set_edge(ed[0], ed[1], DungeonMap.Edge.OPEN)
	p["revealed"] = true
	e["props"] = p
	_changed(e)
	_sfx("secret")
	_say(str(p.get("text", "Ein Stein gibt nach – eine Geheimtür öffnet sich!")))


func _on_player_bumped(pos: Vector2i, dir: int, reason: String) -> void:
	var map := _map()
	if map == null or reason != "wall":
		return
	if map.get_edge(pos, dir) != DungeonMap.Edge.SECRET:
		return
	var ill := LevelRules.edge_entity_at(map, pos, dir, ["illusion"])
	if ill.is_empty():
		return
	Game.set_edge(pos, dir, DungeonMap.Edge.OPEN)
	var p: Dictionary = ill.get("props", {})
	p["revealed"] = true
	ill["props"] = p
	_changed(ill)
	_say(str(p.get("text", "Der Stein ist keiner. Die Hand geht hindurch.")))
	Game.mover.step(dir)


# --- Truhen & Gegenstände ---------------------------------------------------------------


func open_chest(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	if p.get("opened", false):
		_say("Die Truhe ist leer.")
		return
	if p.get("locked", false) and not _unlock(e, "Truhe"):
		return
	var trap: Variant = p.get("trap", null)
	if trap is Dictionary and (trap as Dictionary).get("armed", true):
		_say("Eine Falle schnappt zu!", "warning")
		_trap_effect(trap, str(e.get("id", "")))
		trap["armed"] = false
		p["trap"] = trap
	p["opened"] = true
	if p.has("sprite_open"):
		p["sprite"] = p["sprite_open"]
	e["props"] = p
	_sfx("chest_open")
	var loot: Array = p.get("loot", [])
	if loot.is_empty():
		_say("Die Truhe ist leer.")
	for entry in loot:
		_give(LevelRules.parse_loot(entry))
	_changed(e)


func pick_up(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	_give([str(p.get("item", "")), int(p.get("count", 1))], str(p.get("name", "")))
	_map().remove_entity(str(e.get("id", "")))
	_changed(e)


func _give(loot: Array, display := "") -> void:
	var item_id: String = loot[0]
	var n: int = loot[1]
	if item_id.is_empty():
		return
	if party.add_item(item_id, n):
		_sfx("pickup_gold" if item_id == "gold" else "pickup_item")
		return
	if item_id == "gold":
		_sfx("pickup_gold")
		_say("%d Gold" % n, "loot")
	else:
		_sfx("pickup_item")
		var label := display if not display.is_empty() else item_id
		_say("Gefunden: %s%s" % [label, " x%d" % n if n > 1 else ""], "loot")


# --- Fallen -----------------------------------------------------------------------------


func _trigger_trap(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	if not p.get("armed", true):
		return
	var was_hidden: bool = p.get("hidden", false)
	p["hidden"] = false
	if p.get("once", true) and str(p.get("kind", "spikes")) != "pit":
		p["armed"] = false
	e["props"] = p
	_changed(e)
	if was_hidden:
		_say("Eine versteckte Falle!", "warning")
	_trap_effect(p, str(e.get("id", "")))


func _trap_effect(p: Dictionary, source_id: String) -> void:
	var dmg := int(p.get("damage", 5))
	_sfx("trap")
	match str(p.get("kind", "spikes")):
		"pit":
			_sfx("fall")
			_say(str(p.get("text", "Der Boden bricht ein.")), "warning")
			party.damage(dmg, "physical", "all")
			if p.has("target_map"):
				Events.map_change_requested.emit(
					str(p["target_map"]),
					Vector2i(int(p.get("target_x", -1)), int(p.get("target_y", -1))),
					Dir.parse(p.get("target_facing", "N"))
				)
		"arrow":
			_say(str(p.get("text", "Pfeile zischen aus der Wand!")), "warning")
			party.damage(dmg, "physical", "one")
		"gas":
			_say(str(p.get("text", "Giftiges Gas strömt aus!")), "warning")
			party.damage(dmg, "poison", "all")
			for c: Object in party.alive_members():
				if "status" in c and c.get("status") is Dictionary:
					var st: Dictionary = c.get("status")
					st["poison"] = {"turns": 5, "power": maxi(1, dmg / 2), "source": source_id}
		"fire":
			_say(str(p.get("text", "Flammen schlagen empor!")), "warning")
			party.damage(dmg, "fire", "front")
		"alarm":
			_say(str(p.get("text", "Ein Gong hallt durch die Gänge!")), "warning")
			if p.has("group"):
				Events.encounter_triggered.emit(
					{"group": str(p["group"]), "source": "map", "entity_id": source_id}
				)
		_:
			_say(str(p.get("text", "Spitze Dornen schießen aus dem Boden!")), "warning")
			party.damage(dmg, "physical", "front")


## Entschärfen durch den Dieb (Party-Skill "disarm_traps"). true = entschärft.
## skill_override >= 0: feste Fertigkeit statt Party-Probe (Tests, Zauber).
func try_disarm(e: Dictionary, skill_override: int = -1) -> bool:
	var p: Dictionary = e.get("props", {})
	var difficulty := int(p.get("difficulty", 1))
	var ok := false
	var who_name := "Jemand"
	if skill_override >= 0:
		if skill_override == 0:
			_say("Niemand in der Gruppe versteht sich aufs Entschärfen.")
			return false
		ok = _roll(DISARM_BASE, skill_override, difficulty)
	else:
		var res := party.check(PartyAccess.SKILL_DISARM, difficulty)
		if res[1] == null:
			_say("Niemand in der Gruppe versteht sich aufs Entschärfen.")
			return false
		ok = res[0]
		who_name = PartyAccess.member_name(res[1])
	if ok:
		p["armed"] = false
		e["props"] = p
		_changed(e)
		_say("%s entschärft die Falle." % who_name)
		return true
	_say("%s scheitert an der Falle." % who_name, "warning")
	if Game.rng.randf() < 0.25:
		_trigger_trap(e)
	return false


func _roll(base: float, skill: int, difficulty: int) -> bool:
	var chance := clampf(base + skill * SKILL_FACTOR - difficulty * SKILL_FACTOR, 0.05, 0.95)
	return Game.rng.randf() < chance


## Wahrnehmung: versteckte Fallen in Sichtweite (2 Felder) einmalig prüfen.
func _detect_traps() -> void:
	var map := _map()
	for c in map.visible_cells(Game.mover.pos, Game.mover.facing, 2, 0):
		for e in map.get_entities_at(c):
			var p: Dictionary = e.get("props", {})
			if e.get("type") != "trap" or not p.get("hidden", false) or p.get("checked", false):
				continue
			var res := party.check(PartyAccess.SKILL_PERCEPTION, int(p.get("difficulty", 1)))
			if res[1] == null:
				return
			p["checked"] = true
			if res[0]:
				p["hidden"] = false
				p["detected"] = true
				_say("%s bemerkt eine Falle." % PartyAccess.member_name(res[1]), "warning")
				_changed(e)
			e["props"] = p


# --- Betreten von Feldern -----------------------------------------------------------------


func _on_player_moved(_pos: Vector2i, _facing: int) -> void:
	if _map() != null:
		_detect_traps()


func _on_map_loaded(m: DungeonMap) -> void:
	_give_missing_ruler()
	_remember_open_gates()
	_last_cell = Game.mover.pos
	_last_map_id = m.id
	# Auch nach dem Laden oder einer Treppe sagen, dass man hier sicher ist (Paket D)
	if LevelRules.is_safe(m, _last_cell):
		_say_safe(m, _last_cell)


## Rastplatz: jedes Mal ins Log, beim ersten Mal auch als Fenster.
func _say_safe(m: DungeonMap, cell: Vector2i) -> void:
	var text := LevelRules.safe_text(m, cell)
	_say(text)
	flavor.show_place(str(LevelRules.safe_zone_at(m, cell).get("id", "")), text)


## Stände, in denen Velmor vor Einführung des Turms besiegt wurde: Das Lineal steckt im Buch.
func _give_missing_ruler() -> void:
	if not Game.get_flag("velmor_defeated") or party.has_item("iron_ruler"):
		return
	if party.add_item("iron_ruler", 1):
		_say("Im Buch der Namen steckt ein Lineal aus Eisen.", "loot", false)


func _on_cell_entered(cell: Vector2i) -> void:
	var map := _map()
	if map == null:
		return
	var prev := _last_cell
	_last_cell = cell
	if map.in_bounds(prev) and _last_map_id == map.id:
		for e in map.get_entities_at(prev):
			if e.get("type") == "plate":
				_release_plate(e)
	_last_map_id = map.id
	if LevelRules.is_safe(map, cell) and not LevelRules.is_safe(map, prev):
		_say_safe(map, cell)
	elif not LevelRules.is_safe(map, prev) and LevelRules.is_beside_camp(map, cell):
		_say("Feuerschein nebenan. Sicherer Rastplatz.")
	var floating := is_levitating()
	var has_trap := false
	# Kopie, da Gegenstände beim Aufheben entfernt werden
	for e in map.get_entities_at(cell).duplicate():
		var p: Dictionary = e.get("props", {})
		match str(e.get("type", "")):
			"stairs", "teleporter":
				if LevelRules.is_active(e):
					_transport(e)
					return
			"trap":
				has_trap = true
				if floating and str(p.get("kind", "spikes")) in FLOOR_TRAPS:
					continue
				_trigger_trap(e)
			"plate":
				if not floating:
					_activate_plate(e)
			"item":
				if p.get("auto_pickup", true):
					pick_up(e)
			"trigger":
				_fire_trigger(e, false)
	if not has_trap and not floating and map.get_cell(cell) == DungeonMap.Cell.PIT:
		_say("Eine Grube.", "warning")
		party.damage(PIT_DAMAGE, "physical", "all")


func _transport(e: Dictionary) -> void:
	var p: Dictionary = e.get("props", {})
	var map := _map()
	var target_map := str(p.get("target_map", map.id))
	var target := Vector2i(int(p.get("target_x", -1)), int(p.get("target_y", -1)))
	var facing := Dir.parse(p.get("target_facing", Dir.name_of(Game.mover.facing)))
	if p.get("clears_area", false):
		clear_area(map.id)
	if e.get("type") == "teleporter":
		_sfx("secret")
		_say_if_text(p)
	else:
		_sfx("stairs")
		_say_if_text(p)
	Events.map_change_requested.emit(target_map, target, facing)


func _say_if_text(p: Dictionary) -> void:
	if p.has("text"):
		_say(str(p["text"]))


## Trigger: props.text, set_flag, dialog, encounter (Gruppe), once, requires_flag.
func _fire_trigger(e: Dictionary, forced: bool) -> void:
	var p: Dictionary = e.get("props", {})
	if p.get("once", true) and p.get("fired", false):
		return
	var need := str(p.get("requires_flag", ""))
	if not forced and not need.is_empty() and not Game.get_flag(need):
		return
	# Zufallskampf auf demselben Schritt: Dialog (z. B. Notiz) bleibt für später liegen.
	if p.has("dialog") and Game.mode == Game.Mode.COMBAT:
		return
	p["fired"] = true
	e["props"] = p
	if p.has("text"):
		_say(str(p["text"]), str(p.get("category", "info")))
	flavor.show_place(str(e.get("id", "")), str(p.get("text", "")))
	Events.entity_examined.emit(str(e.get("id", "")))
	if p.has("set_flag"):
		Game.set_flag(str(p["set_flag"]), p.get("flag_value", true))
	if p.has("dialog"):
		Events.dialog_requested.emit(str(p["dialog"]), str(p.get("speaker", "")))
	if p.has("encounter"):
		Events.encounter_triggered.emit(
			{"group": str(p["encounter"]), "source": "map", "entity_id": str(e.get("id", ""))}
		)
	if p.has("targets"):
		apply_targets(e, str(p.get("action", "open")))


# --- Gebiete, Zauber ------------------------------------------------------------------------


## Gebiet abgeschlossen -> Flag "area_cleared_<map_id>" (Idle schaltet Quellen frei).
func clear_area(map_id: String) -> void:
	var flag := "area_cleared_%s" % map_id
	if not Game.get_flag(flag):
		Game.set_flag(flag, true)


## Karten-meta "clear_on_flag": sobald dieses Flag gesetzt wird, gilt die Karte als
## abgeschlossen (z. B. vault_1 bei "velmor_defeated").
func _on_flag_changed(flag: String, value: Variant) -> void:
	if not value or flag.begins_with("area_cleared_"):
		return
	_open_gates(flag)
	var maps: Array = Game.map_states.values()
	if Game.map != null and not Game.map in maps:
		maps.append(Game.map)
	for m: DungeonMap in maps:
		if str(m.meta.get("clear_on_flag", "")) == flag:
			clear_area(m.id)


## Schweben-Zauber aktiv? (Spells.is_levitating, tolerant falls Zauber fehlt)
func is_levitating() -> bool:
	var spells := get_node_or_null("/root/Spells")
	return spells != null and spells.has_method("is_levitating") and spells.call("is_levitating")


# --- Öffentliche Abfragen -------------------------------------------------------------------


## Darf die Party hier rasten? (Rast-Zone der aktuellen Karte)
func can_rest_here() -> bool:
	return LevelRules.is_safe(_map(), Game.mover.pos)


# --- SaveSystem-Provider --------------------------------------------------------------------


func save_data() -> Dictionary:
	return {"party_fallback": party.save_data()}


func load_data(data: Dictionary) -> void:
	party.load_data(data.get("party_fallback", {}))
