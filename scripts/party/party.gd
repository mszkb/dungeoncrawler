extends Node
## Autoload "Party" – Bereich Klassen & Party (#24–#31).
##
## Hält die Charaktere (1–6, Start 4), Formation (row 0 = vorne, 1 = hinten,
## vorne max. 3), gemeinsames Inventar und Gold. Vertrag: docs/interfaces.md.
##
## Bereichsübergreifend: `Events.party_changed`, `Events.character_changed(c)`,
## `Events.party_wiped`. Feinere Signale hier am Autoload.
## Kampfbelohnungen: Party wertet `Events.combat_ended` aus (XP an Lebende
## verteilen, Beute/Gold ins Inventar), solange `auto_award_combat` true ist.

signal member_added(character: Character)
signal member_removed(character: Character)
signal formation_changed
signal gold_changed(gold: int)
## Ein Charakter ist aufgestiegen (Level-Up-UI #19 hört hierauf).
signal character_leveled_up(character: Character, new_level: int)
## Ergebnis von rest() (Idle kann z. B. Zeit/Ressourcen verrechnen).
signal rested(report: Dictionary)

const SAVE_KEY := "party"
## Fähigkeit je Terrain (#81), z. B. Schwimmen; Inhalte folgen mit #79.
const TRAVERSE_SKILLS := {"water": "swim"}

var members: Array[Character] = []
var inventory: Inventory = Inventory.new()
var gold: int = 0
## Kampf-Ergebnisse (XP/Beute) automatisch gutschreiben.
var auto_award_combat := true

var _wiped := false
## Instanz-ID → [[Signal, Callable], ...] zum sauberen Trennen.
var _conns: Dictionary = {}


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.combat_ended.connect(_on_combat_ended)
	Events.map_loaded.connect(_on_map_loaded)


func _cfg() -> Dictionary:
	return ClassRegistry.progression().get("party", {})


func max_size() -> int:
	return int(_cfg().get("max", 6))


func front_max() -> int:
	return int(_cfg().get("front_max", 3))


# --- Mitglieder ------------------------------------------------------------------------


func size() -> int:
	return members.size()


## Namen der Gruppe für Texte mit `{gruppe}` (Gästebuch am Spielstart).
func fill_names(text: String) -> String:
	if not text.contains("{gruppe}"):
		return text
	var names := members.map(func(c: Character) -> String: return c.display_name)
	return text.replace("{gruppe}", ", ".join(names))


func is_full() -> bool:
	return members.size() >= max_size()


func get_member(id: String) -> Character:
	for c in members:
		if c.id == id:
			return c
	return null


func index_of(id: String) -> int:
	for i in members.size():
		if members[i].id == id:
			return i
	return -1


## Fügt ein Mitglied hinzu (false wenn voll). Doppelte IDs werden neu vergeben;
## ist die vordere Reihe voll, rückt es nach hinten.
func add_member(c: Character) -> bool:
	if c == null or is_full() or members.has(c):
		return false
	if c.id == "" or get_member(c.id) != null:
		c.id = CharacterGenerator.make_id(c.display_name)
	if c.row == 0 and get_front_row().size() >= front_max():
		c.row = 1
	members.append(c)
	var conns := [
		[c.changed, _on_character_changed.bind(c)],
		[c.died, _on_character_died.bind(c)],
		[c.leveled_up, _on_character_leveled_up.bind(c)],
	]
	for pair: Array in conns:
		(pair[0] as Signal).connect(pair[1])
	_conns[c.get_instance_id()] = conns
	_wiped = false
	member_added.emit(c)
	Events.party_changed.emit()
	return true


func remove_member(id: String) -> Character:
	var i := index_of(id)
	if i < 0:
		return null
	var c := members[i]
	members.remove_at(i)
	_disconnect(c)
	member_removed.emit(c)
	Events.party_changed.emit()
	return c


func _disconnect(c: Character) -> void:
	var conns: Array = _conns.get(c.get_instance_id(), [])
	for pair: Array in conns:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	_conns.erase(c.get_instance_id())


## Leert Party, Inventar und Gold (neues Spiel / Testisolation).
func reset() -> void:
	for c in members:
		_disconnect(c)
	members.clear()
	inventory.clear()
	gold = 0
	_wiped = false
	Events.party_changed.emit()


## Neue Party aus dem Generator: ersetzt alles, legt Start-Items und Startgold an.
func start_new_party(new_members: Array, with_start_items := true) -> void:
	reset()
	for c: Character in new_members:
		add_member(c)
		if with_start_items:
			var items := CharacterGenerator.start_items(c.class_id)
			for id: String in items:
				inventory.add_item(id, int(items[id]))
	if with_start_items:
		inventory.add_item("ration", int(_cfg().get("start_rations", 2)) * members.size())
		inventory.add_item("torch", int(_cfg().get("start_torches", 0)))
		set_gold(int(_cfg().get("start_gold", 100)))
		_ensure_keepsakes()


## Gegenstände, die jede Gruppe von Anfang an bei sich trägt (progression.json); ältere
## Spielstände bekommen sie beim Laden.
func _ensure_keepsakes() -> void:
	for id: String in _cfg().get("keepsakes", []):
		if not members.is_empty() and inventory.count(id) == 0:
			inventory.add_item(id, 1)


func get_front_row() -> Array[Character]:
	return members.filter(func(c: Character) -> bool: return c.row == 0)


func get_back_row() -> Array[Character]:
	return members.filter(func(c: Character) -> bool: return c.row != 0)


func get_alive() -> Array[Character]:
	return members.filter(func(c: Character) -> bool: return c.is_alive())


func get_dead() -> Array[Character]:
	return members.filter(func(c: Character) -> bool: return not c.is_alive())


## Alle tot? (Game-Over-Bedingung; UI/Hauptablauf reagiert auf Events.party_wiped)
func is_wiped() -> bool:
	return not members.is_empty() and get_alive().is_empty()


# --- Formation (#25) ----------------------------------------------------------------------


## Setzt die Reihe; false wenn vorne schon front_max Charaktere stehen.
func set_row(id: String, new_row: int) -> bool:
	var c := get_member(id)
	if c == null:
		return false
	new_row = clampi(new_row, 0, 1)
	if c.row == new_row:
		return true
	if new_row == 0 and get_front_row().size() >= front_max():
		return false
	c.row = new_row
	_formation_changed(c)
	return true


## Tauscht Reihe UND Reihenfolge zweier Mitglieder.
func swap_members(id_a: String, id_b: String) -> bool:
	var ia := index_of(id_a)
	var ib := index_of(id_b)
	if ia < 0 or ib < 0 or ia == ib:
		return false
	var a := members[ia]
	var b := members[ib]
	members[ia] = b
	members[ib] = a
	var r := a.row
	a.row = b.row
	b.row = r
	formation_changed.emit()
	Events.party_changed.emit()
	return true


## Verschiebt ein Mitglied an eine Position in der Reihenfolge (Marschordnung/UI).
func move_member(id: String, new_index: int) -> bool:
	var i := index_of(id)
	if i < 0:
		return false
	var c := members[i]
	members.remove_at(i)
	members.insert(clampi(new_index, 0, members.size()), c)
	formation_changed.emit()
	Events.party_changed.emit()
	return true


## Automatische Aufstellung: lebende Frontkämpfer nach vorne (max. front_max),
## danach nach bevorzugter Reihe der Klasse; Tote nach hinten.
func auto_formation() -> void:
	var ranked := members.duplicate()
	ranked.sort_custom(func(a: Character, b: Character) -> bool: return _rank(a) < _rank(b))
	var front := 0
	for c: Character in ranked:
		if c.is_alive() and c.preferred_row() == 0 and front < front_max():
			c.row = 0
			front += 1
		else:
			c.row = 1
	# Lücken vorne mit lebenden Flex-Klassen füllen
	for c: Character in ranked:
		if front >= front_max():
			break
		if c.row == 1 and c.is_alive() and c.class_data().get("role", "") != "back":
			c.row = 0
			front += 1
	formation_changed.emit()
	Events.party_changed.emit()


func _rank(c: Character) -> int:
	return (0 if c.is_alive() else 10) + c.preferred_row() * 2 - (1 if c.is_front_fighter() else 0)


func _formation_changed(c: Character) -> void:
	formation_changed.emit()
	Events.character_changed.emit(c)
	Events.party_changed.emit()


# --- Erfahrung -----------------------------------------------------------------------------


## Verteilt XP gleichmäßig auf lebende Mitglieder. Liefert {id: gewonnene Level}.
func award_xp(total: int) -> Dictionary:
	var alive := get_alive()
	var out := {}
	if alive.is_empty() or total <= 0:
		return out
	var share := int(ceil(float(total) / alive.size()))
	for c in alive:
		out[c.id] = c.add_xp(share)
	return out


# --- Gold & Inventar ------------------------------------------------------------------------


func set_gold(value: int) -> void:
	gold = maxi(0, value)
	gold_changed.emit(gold)


func add_gold(amount: int) -> void:
	set_gold(gold + amount)


## Zieht Gold ab; false (ohne Änderung), wenn nicht genug.
func spend_gold(amount: int) -> bool:
	if amount > gold:
		return false
	set_gold(gold - amount)
	return true


## Aufheben (Truhe, Boden, Belohnung): ins Inventar + `Events.item_picked_up` + Log.
## "gold" als ID erhöht das Gold.
func pick_up(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	if item_id == "gold":
		add_gold(amount)
		Events.log_message("%d Gold erhalten." % amount, "loot")
	else:
		inventory.add_item(item_id, amount)
		var item_name := str(ItemDB.get_item(item_id).get("name", item_id))
		var text := "%s erhalten." % item_name
		if amount > 1:
			text = "%d× %s erhalten." % [amount, item_name]
		Events.log_message(text, "loot")
	Events.item_picked_up.emit(item_id, amount)


## Legt ein Item aus dem Inventar an; Abgelegtes wandert zurück ins Inventar.
func equip(c: Character, item_id: String) -> bool:
	if c == null or not inventory.has(item_id) or not c.can_equip(item_id):
		return false
	inventory.remove_item(item_id, 1)
	var res := c.equip(item_id)
	for removed: String in res["removed"]:
		inventory.add_item(removed, 1)
	return true


func unequip(c: Character, slot: String) -> bool:
	if c == null:
		return false
	var removed := c.unequip(slot)
	if removed == "":
		return false
	inventory.add_item(removed, 1)
	return true


## Verbrauchsgegenstand benutzen. Ergebnis {"ok": bool, "text": String}.
## Effekte (`use.effect`): heal, restore_mp, cure, revive, light, rest_supply.
func use_item(item_id: String, target: Character = null) -> Dictionary:
	var item := ItemDB.get_item(item_id)
	var use: Dictionary = item.get("use", {})
	if item.is_empty() or use.is_empty() or not inventory.has(item_id):
		return {"ok": false, "text": "Kann nicht benutzt werden."}
	var res := _apply_item_effect(use, target)
	if res["ok"]:
		if res.get("consume", true):
			inventory.remove_item(item_id, 1)
		Events.log_message(res["text"], "info")
	return res


func _apply_item_effect(use: Dictionary, target: Character) -> Dictionary:
	var effect := str(use.get("effect", ""))
	if str(use.get("target", "ally")) == "ally" and target == null:
		return {"ok": false, "text": "Kein Ziel."}
	var who := target.display_name if target else ""
	var ok := false
	var text := "Kann nicht direkt benutzt werden."
	match effect:
		"heal":
			var n := target.heal(int(use.get("amount", 0)))
			ok = n > 0
			text = "%s heilt %d HP." % [who, n] if ok else "%s braucht keine Heilung." % who
		"restore_mp":
			var n := target.restore_mp(int(use.get("amount", 0)))
			ok = n > 0
			text = "%s erhält %d MP." % [who, n] if ok else "%s hat volles Mana." % who
		"cure":
			for st: String in use.get("status", []):
				ok = target.clear_status(st) or ok
			text = "%s fühlt sich besser." % who if ok else "Keine Wirkung."
		"revive":
			ok = target.revive(int(ceil(target.hp_max * float(use.get("fraction", 0.25)))))
			text = "%s kehrt zurück!" % who if ok else "%s lebt doch." % who
			if ok:
				_wiped = false
		"light":
			# Brenndauer und Dunkelheit verwaltet das Autoload Survival (Paket D)
			return get_node("/root/Survival").call("use_torch_item")
	return {"ok": ok, "text": text}


func total_weight() -> float:
	var w := inventory.total_weight()
	for c in members:
		w += c.equipment_weight()
	return w


func carry_capacity() -> int:
	var cap := 0
	for c in get_alive():
		cap += c.get_stat("carry")
	return cap


# --- Rasten, Wiederbelebung (#25) ---------------------------------------------------------


func _rest_cfg() -> Dictionary:
	return ClassRegistry.progression().get("rest", {})


## Rationen, die eine Rast kostet (1 pro lebendem Mitglied, konfigurierbar).
## Terrain-Freischaltung (#81): Darf die Party `kind` (z. B. "water") betreten?
## Wahr bei Flag `traverse_<kind>` (Story/Debug), bei einem Mitglied mit passender
## Fähigkeit (TRAVERSE_SKILLS, Inhalte folgen mit #79) oder bei einem Item im Inventar
## mit `"traverse": [kind]` (z. B. Boot).
func can_traverse(kind: String) -> bool:
	if bool(Game.get_flag("traverse_" + kind, false)):
		return true
	var skill: String = TRAVERSE_SKILLS.get(kind, "")
	for c: Character in members:
		if not skill.is_empty() and c.skills.has(skill):
			return true
	for item_id: String in inventory.list_ids():
		if ItemDB.get_item(item_id).get("traverse", []).has(kind):
			return true
	return false


func rest_cost() -> int:
	return int(_rest_cfg().get("per_member", 1)) * get_alive().size()


## Grund, warum nicht gerastet werden kann ("" = möglich).
func rest_block_reason() -> String:
	if members.is_empty() or is_wiped():
		return "Niemand kann rasten."
	if Game.mode == Game.Mode.COMBAT:
		return "Nicht im Kampf."
	var item := str(_rest_cfg().get("item", ""))
	if item != "" and inventory.count(item) < rest_cost():
		return "Zu wenig %s (%d benötigt)." % [ItemDB.get_item(item).get("name", item), rest_cost()]
	return ""


## Rasten: verbraucht Proviant, heilt HP/MP (Anteil laut progression.json),
## entfernt Schlaf/Blind/Stille/Lähmung. Tote bleiben tot.
## Ergebnis: {"ok", "text", "hours", "minutes", "healed": {id: hp}, "cost": n}.
## `options` (Survival, Paket D): "cost" = tatsächlich gegessener Proviant (dann ohne
## Vorratsprüfung), "cap" = Obergrenze der Erholung (0..1), "hours" = kürzere Rast mit
## anteiliger Erholung.
func rest(options: Dictionary = {}) -> Dictionary:
	var reason := rest_block_reason()
	if options.has("cost") and not get_alive().is_empty() and Game.mode != Game.Mode.COMBAT:
		reason = ""
	if reason != "":
		return {"ok": false, "text": reason, "hours": 0, "healed": {}, "cost": 0}
	var cfg := _rest_cfg()
	var cost := int(options.get("cost", rest_cost()))
	var full_hours := maxi(1, int(cfg.get("hours", 8)))
	var hours := int(options.get("hours", full_hours))
	var share := float(hours) / full_hours
	var cap := float(options.get("cap", 1.0))
	var item := str(cfg.get("item", ""))
	if item != "" and cost > 0:
		inventory.remove_item(item, cost)
	var healed := {}
	for c in get_alive():
		for st: String in cfg.get("clears_status", []):
			c.status.erase(st)
		var hp_gain := ceili(c.hp_max * float(cfg.get("hp_fraction", 1.0)) * share)
		var mp_gain := ceili(c.mp_max * float(cfg.get("mp_fraction", 1.0)) * share)
		healed[c.id] = c.heal(clampi(ceili(c.hp_max * cap) - c.hp, 0, hp_gain))
		c.restore_mp(clampi(ceili(c.mp_max * cap) - c.mp, 0, mp_gain))
		c.emit_changed()
	var report := {
		"ok": true,
		"text": "Die Gruppe rastet %d Stunden." % hours,
		"hours": hours,
		"minutes": hours * 60,
		"healed": healed,
		"cost": cost,
	}
	Events.log_message(report["text"], "info")
	rested.emit(report)
	return report


## Goldkosten einer Wiederbelebung im Tempel.
func revive_cost(c: Character) -> int:
	var cfg: Dictionary = ClassRegistry.progression().get("revive", {})
	return int(cfg.get("gold_per_level", 50)) * c.level


## Wiederbelebung (z. B. Tempel/Zauber). pay_gold = Tempelkosten abziehen.
func revive(c: Character, pay_gold := false) -> bool:
	if c == null or c.is_alive():
		return false
	if pay_gold and not spend_gold(revive_cost(c)):
		return false
	var cfg: Dictionary = ClassRegistry.progression().get("revive", {})
	var ok := c.revive(int(ceil(c.hp_max * float(cfg.get("hp_fraction", 0.25)))))
	if ok:
		_wiped = false
	return ok


# --- Fähigkeiten-Proben (für Levels: Fallen, Schlösser, Geheimtüren) -----------------------


## Lebendes Mitglied mit der höchsten Chance für eine Utility-Fähigkeit (oder null).
func best_at(skill_id: String) -> Character:
	var best: Character = null
	var best_chance := 0
	for c in get_alive():
		var ch := c.skill_chance(skill_id)
		if ch > best_chance:
			best = c
			best_chance = ch
	return best


## Probe mit dem besten Mitglied. difficulty (in %) senkt die Chance.
## Ergebnis {"success": bool, "character": Character|null, "chance": int}.
func skill_check(
	skill_id: String, difficulty: int = 0, rng: RandomNumberGenerator = null
) -> Dictionary:
	var c := best_at(skill_id)
	if c == null:
		return {"success": false, "character": null, "chance": 0}
	var chance := clampi(c.skill_chance(skill_id) - difficulty, 0, 95)
	var roll := rng.randi_range(1, 100) if rng else Game.rng.randi_range(1, 100)
	return {"success": roll <= chance, "character": c, "chance": chance}


# --- Ereignisse ------------------------------------------------------------------------------


func _on_character_changed(c: Character) -> void:
	Events.character_changed.emit(c)
	_check_wipe()


func _on_character_died(c: Character) -> void:
	Events.log_message("%s ist gefallen!" % c.display_name, "combat")
	_check_wipe()


func _on_character_leveled_up(new_level: int, c: Character) -> void:
	Events.log_message("%s erreicht Level %d!" % [c.display_name, new_level], "info")
	character_leveled_up.emit(c, new_level)


func _check_wipe() -> void:
	if is_wiped():
		if not _wiped:
			_wiped = true
			Events.party_wiped.emit()
	else:
		_wiped = false


func _on_map_loaded(map: DungeonMap) -> void:
	Character.current_biome = map.biome if map else ""


func _on_combat_ended(result: Dictionary) -> void:
	if not auto_award_combat or str(result.get("result", "")) != "victory":
		return
	award_xp(int(result.get("xp", 0)))
	if int(result.get("gold", 0)) > 0:
		pick_up("gold", int(result["gold"]))
	for entry: Variant in result.get("loot", []):
		if entry is String:
			pick_up(entry, 1)
		elif entry is Dictionary:
			pick_up(str(entry.get("id", "")), int(entry.get("count", 1)))


# --- Savegame --------------------------------------------------------------------------------


func save_data() -> Dictionary:
	var list := []
	for c in members:
		list.append(c.to_dict())
	return {"members": list, "inventory": inventory.to_dict(), "gold": gold}


func load_data(data: Dictionary) -> void:
	for c in members:
		_disconnect(c)
	members.clear()
	for d: Dictionary in data.get("members", []):
		add_member(Character.from_dict(d))
	inventory.from_dict(data.get("inventory", {}))
	_ensure_keepsakes()
	set_gold(int(data.get("gold", 0)))
	_wiped = is_wiped()
	Events.party_changed.emit()
