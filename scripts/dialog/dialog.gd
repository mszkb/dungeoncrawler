extends Node
## Autoload "Dialog": Dialog-Engine (#45) und NPC-Interaktion (#47).
##
## Vertrag (docs/interfaces.md, „Dialog“):
## - Start über `Events.dialog_requested.emit(dialog_id, speaker_id)` oder `start()`.
## - Setzt `Game.mode = DIALOG` (+ Input-Sperre "dialog"), emittiert
##   `Events.dialog_started` und am Ende `Events.dialog_ended`.
## - UI liest `current_node()` und ruft `choose(index)`; `node_changed` meldet jeden
##   neuen Knoten. Knoten ohne Antworten bekommen automatisch „Weiter“/„Ende“.
##
## Datenformat: data/dialogs/README.md. NPCs: Entities vom Typ "npc" mit
## `props.dialog`; angesprochen über `Events.interact_requested` (Feld vor der Party).

## Neuer Knoten (gleiches Format wie current_node()).
signal node_changed(node: Dictionary)

const SAVE_KEY := "dialog"
const INPUT_BLOCK := "dialog"
const MAX_HOPS := 32
const TEXT_DIALOG_ID := "_text"
## Antwort des Gegenübers auf ein unbekanntes Stichwort (ohne eigenes keyword_unknown).
const UNKNOWN_KEYWORD := "Dazu fällt mir nichts ein."

## Optionaler Party-Ersatz (Tests). null = Autoload "Party".
var party: Object = null
## NPC-Interaktion über Events.interact_requested aktiv.
var auto_interact := true

var _cache: Dictionary = {}
var _active := false
var _dialog: Dictionary = {}
var _dialog_id := ""
var _speaker_id := ""
var _node_id := ""
var _raw: Dictionary = {}
var _node: Dictionary = {}
var _choices: Array[Dictionary] = []
var _prev_mode: int = Game.Mode.EXPLORE
var _end_requested := false
var _after_end: Array[Callable] = []
## "dialog_id:node_id" -> Anzahl Besuche (gespeichert)
var _seen: Dictionary = {}
## "dialog_id:node_id:index" -> true für Antworten mit "once" (gespeichert)
var _chosen: Dictionary = {}
## entity_id -> {"on_victory": [...], "on_defeat": [...]} (gespeichert)
var _pending_encounters: Dictionary = {}
## map_id -> bedingte NPC-Entities (Original aus der Kartendatei)
var _conditional_npcs: Dictionary = {}


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.dialog_requested.connect(_on_dialog_requested)
	Events.interact_requested.connect(_on_interact)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: sync_npcs())
	Events.flag_changed.connect(func(_f: String, _v: Variant) -> void: sync_npcs())
	Events.combat_ended.connect(_on_combat_ended)


# --- Daten ---------------------------------------------------------------------------


## Dialogdaten (gecacht). Leeres Dictionary, wenn unbekannt.
func get_dialog(dialog_id: String) -> Dictionary:
	if not _cache.has(dialog_id):
		var d := DialogData.load_dialog(dialog_id)
		if d.is_empty():
			return {}
		_cache[dialog_id] = d
	return _cache[dialog_id]


## Registriert einen Dialog zur Laufzeit (Tests, generierte Mini-Dialoge).
func register_dialog(data: Dictionary) -> void:
	_cache[str(data.get("id", ""))] = data


func clear_cache() -> void:
	_cache.clear()
	_conditional_npcs.clear()


# --- Ablauf ----------------------------------------------------------------------------


func is_active() -> bool:
	return _active


func current_dialog_id() -> String:
	return _dialog_id


func current_speaker_id() -> String:
	return _speaker_id


## Startet einen Dialog. false, wenn schon einer läuft oder die ID unbekannt ist.
func start(dialog_id: String, speaker_id: String = "") -> bool:
	if _active:
		return false
	var data := get_dialog(dialog_id)
	if data.is_empty():
		push_warning("Dialog: unbekannter Dialog '%s'" % dialog_id)
		return false
	_dialog = data
	_dialog_id = dialog_id
	_speaker_id = speaker_id
	_active = true
	_end_requested = false
	_prev_mode = Game.mode
	if Game.mode == Game.Mode.DIALOG or Game.mode == Game.Mode.COMBAT:
		_prev_mode = Game.Mode.EXPLORE
	Game.push_input_block(INPUT_BLOCK)
	Game.mode = Game.Mode.DIALOG
	Events.dialog_started.emit(dialog_id)
	_goto(str(data.get("start", "")))
	return true


## Mini-Dialog mit einem Text (Schilder, Inschriften, Schriftrollen, einfache NPCs).
## Ein Array zeigt seine Einträge nacheinander („Weiter“).
func show_text(text: Variant, speaker_name: String = "", portrait: String = "") -> bool:
	var pages: Array = text if text is Array else [text]
	var nodes := {}
	for i in pages.size():
		var node := {"speaker": "s", "text": pages[i]}
		if i + 1 < pages.size():
			node["next"] = "text%d" % (i + 1)
		nodes["text%d" % i if i > 0 else "text"] = node
	register_dialog(
		{
			"id": TEXT_DIALOG_ID,
			"start": "text",
			"speakers": {"s": {"name": speaker_name, "portrait": portrait}},
			"nodes": nodes,
		}
	)
	return start(TEXT_DIALOG_ID)


## Aktueller Knoten für die UI:
## {"id", "dialog", "speaker", "speaker_id", "portrait", "text",
##  "choices": [{"text", "enabled", "auto"}], "can_ask", "ask_prompt", "shop"}
## Leeres Dictionary, wenn kein Dialog läuft.
func current_node() -> Dictionary:
	return _node.duplicate(true) if _active else {}


## Wählt die Antwort `index` (Index in current_node().choices). false = ungültig.
func choose(index: int) -> bool:
	if not _active or index < 0 or index >= _choices.size():
		return false
	var c := _choices[index]
	if not c.get("_enabled", true):
		return false
	var orig := int(c.get("_index", -1))
	if orig >= 0:
		_chosen["%s:%s:%d" % [_dialog_id, _node_id, orig]] = true
	apply_effects(c.get("effects", []))
	if _end_requested or not _active:
		end()
		return true
	if c.get("_restore", false):
		_refresh()
		return true
	_goto(str(c.get("next", _raw.get("next", DialogData.END))))
	return true


## Stichwort-Frage (Wizardry-7-Stil). Schlüssel in "keywords" dürfen Alternativen
## mit "|" enthalten („name|wer“). true = Stichwort bekannt.
func ask(keyword: String) -> bool:
	if not _active:
		return false
	var kw := keyword.to_lower().lstrip(" „“\"'").rstrip(" “”\"'.!?")
	if kw.is_empty():
		return false
	var table := _keywords()
	for key: String in table:
		for alt in key.split("|"):
			if alt.strip_edges().to_lower() == kw:
				_goto(str(table[key]))
				return true
	if _dialog.has("keyword_unknown"):
		_goto(str(_dialog["keyword_unknown"]))
		return false
	_show_virtual(UNKNOWN_KEYWORD)
	return false


## Beendet den laufenden Dialog (auch von außen, z. B. Escape in der UI).
func end() -> void:
	if not _active:
		return
	var id := _dialog_id
	_active = false
	_end_requested = false
	_dialog = {}
	_raw = {}
	_node = {}
	_choices.clear()
	_node_id = ""
	_dialog_id = ""
	_speaker_id = ""
	Game.pop_input_block(INPUT_BLOCK)
	if Game.mode == Game.Mode.DIALOG:
		Game.mode = _prev_mode
	Events.dialog_ended.emit(id)
	var actions := _after_end.duplicate()
	_after_end.clear()
	for a: Callable in actions:
		a.call()


func _goto(target: String) -> void:
	var nodes: Dictionary = _dialog.get("nodes", {})
	var id := target
	for _hop in MAX_HOPS:
		if id == DialogData.END or id.is_empty():
			end()
			return
		var node: Variant = nodes.get(id)
		if not node is Dictionary:
			push_warning("Dialog %s: Knoten '%s' fehlt" % [_dialog_id, id])
			end()
			return
		if not (node as Dictionary).has("branch"):
			_enter(id, node)
			return
		id = _pick_branch(node["branch"])
	push_warning("Dialog %s: zu viele Verzweigungen (Schleife?)" % _dialog_id)
	end()


func _pick_branch(branch: Array) -> String:
	for b: Dictionary in branch:
		if evaluate(b.get("if")):
			return str(b.get("node", DialogData.END))
	return DialogData.END


func _enter(node_id: String, node: Dictionary) -> void:
	_node_id = node_id
	_raw = node
	var key := "%s:%s" % [_dialog_id, node_id]
	_seen[key] = int(_seen.get(key, 0)) + 1
	apply_effects(node.get("effects", []))
	if not _active:
		return
	_refresh()


## Baut Antworten + öffentlichen Knoten neu (ohne Effekte erneut auszuführen).
func _refresh() -> void:
	_build_choices()
	var spk_key := str(_raw.get("speaker", _dialog.get("speaker", "")))
	var spk: Dictionary = _dialog.get("speakers", {}).get(spk_key, {})
	var text := DialogData.localize(_raw.get("text", ""))
	if _raw.has("shop") and text.is_empty():
		text = DialogData.localize(_shop().get("greeting", "Was darf es sein?"))
	_set_node(text, spk_key, spk)


func _set_node(text: String, spk_key: String, spk: Dictionary) -> void:
	var pub_choices: Array[Dictionary] = []
	for c in _choices:
		(
			pub_choices
			. append(
				{
					"text": _format(DialogData.localize(c.get("text", ""))),
					"enabled": bool(c.get("_enabled", true)),
					"auto": bool(c.get("_auto", false)),
				}
			)
		)
	_node = {
		"id": _node_id,
		"dialog": _dialog_id,
		"speaker": DialogData.localize(spk.get("name", "")),
		"speaker_id": spk_key,
		"portrait": str(spk.get("portrait", "")),
		"text": _format(text),
		"choices": pub_choices,
		"can_ask": not _keywords().is_empty(),
		"ask_prompt": DialogData.localize(_raw.get("ask_prompt", "")),
		"shop": _raw.has("shop"),
	}
	node_changed.emit(_node.duplicate(true))


func _build_choices() -> void:
	_choices.clear()
	if _raw.has("shop"):
		_build_shop_choices()
	else:
		var raw_choices: Array = _raw.get("choices", [])
		for i in raw_choices.size():
			var c: Dictionary = raw_choices[i]
			if c.get("once", false) and _chosen.has("%s:%s:%d" % [_dialog_id, _node_id, i]):
				continue
			var ok := evaluate(c.get("if"))
			if not ok and not c.get("show_disabled", false):
				continue
			var cc := c.duplicate(true)
			cc["_index"] = i
			cc["_enabled"] = ok
			_choices.append(cc)
	if _choices.is_empty() or _end_requested:
		var nxt := DialogData.END if _end_requested else str(_raw.get("next", DialogData.END))
		var label := "Ende" if nxt == DialogData.END else "Weiter"
		_choices = [{"text": label, "next": nxt, "_index": -1, "_auto": true}]
		_end_requested = false


## Zeigt einen Zwischentext; „Weiter“ kehrt zum aktuellen Knoten zurück.
func _show_virtual(text: String) -> void:
	var spk_key := str(_node.get("speaker_id", ""))
	var spk: Dictionary = _dialog.get("speakers", {}).get(spk_key, {})
	_choices = [{"text": "Weiter", "_index": -1, "_auto": true, "_restore": true}]
	_set_node(text, spk_key, spk)


func _keywords() -> Dictionary:
	var table: Dictionary = (_dialog.get("keywords", {}) as Dictionary).duplicate()
	table.merge(_raw.get("keywords", {}), true)
	return table


func _format(text: String) -> String:
	if not "{" in text:
		return text
	return text.format({"gold": DialogPartyAccess.get_gold(DialogPartyAccess.resolve(party))})


# --- Handel (Shop als Dialog-Knoten) -------------------------------------------------------


func _shop() -> Dictionary:
	return DialogData.load_shop(str(_raw.get("shop", "")))


## Preis nach Rabatt (shop.discount_flag + shop.discount, z. B. 0.2 = 20 %).
func shop_price(shop: Dictionary, entry: Dictionary) -> int:
	var price := int(entry.get("price", 0))
	var flag := str(shop.get("discount_flag", ""))
	if not flag.is_empty() and Game.get_flag(flag):
		price = int(round(price * (1.0 - float(shop.get("discount", 0.0)))))
	return maxi(0, price)


func _build_shop_choices() -> void:
	var shop := _shop()
	var p := DialogPartyAccess.resolve(party)
	var gold := DialogPartyAccess.get_gold(p)
	for entry: Dictionary in shop.get("items", []):
		if entry.has("if") and not evaluate(entry["if"]):
			continue
		var item_id := str(entry.get("item", ""))
		var price := shop_price(shop, entry)
		var item_name := DialogData.localize(entry.get("name", _item_name(item_id)))
		(
			_choices
			. append(
				{
					"text": "%s – %d Gold" % [item_name, price],
					"effects":
					[
						{"take_gold": price},
						{"give_item": item_id, "count": int(entry.get("count", 1))}
					],
					"_index": -1,
					"_enabled": gold >= price,
					"_restore": true,
				}
			)
		)
	(
		_choices
		. append(
			{
				"text": DialogData.localize(shop.get("leave", "Nichts, danke.")),
				"next": str(_raw.get("next", DialogData.END)),
				"_index": -1,
			}
		)
	)


## Anzeigename eines Items (ItemDB, Bereich Klassen & Party), sonst die ID.
func _item_name(item_id: String) -> String:
	return DialogData.item_name(item_id)


# --- Bedingungen -----------------------------------------------------------------------


## Wertet eine Bedingung aus (null = wahr, Liste = alle). Format: data/dialogs/README.md.
func evaluate(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is Array:
		for c: Variant in cond:
			if not evaluate(c):
				return false
		return true
	if not cond is Dictionary:
		return false
	return _evaluate_dict(cond)


func _evaluate_dict(d: Dictionary) -> bool:
	var p := DialogPartyAccess.resolve(party)
	var result := false
	match DialogData._primary_key(d, DialogData.CONDITION_KEYS):
		"flag":
			var v: Variant = Game.get_flag(str(d["flag"]), null)
			if d.has("eq"):
				result = v == d["eq"]
			elif d.has("min"):
				result = (v is int or v is float) and float(v) >= float(d["min"])
			else:
				result = _truthy(v)
		"not":
			result = not evaluate(d["not"])
		"all":
			result = evaluate(d["all"] as Array)
		"any":
			for c: Variant in d["any"]:
				if evaluate(c):
					result = true
					break
		"quest":
			var qid := str(d["quest"])
			result = Quests.get_state(qid) == str(d.get("state", "active"))
			if d.has("stage"):
				result = result and Quests.get_stage(qid) == int(d["stage"])
			if d.has("stage_min"):
				result = result and Quests.get_stage(qid) >= int(d["stage_min"])
		"item":
			result = DialogPartyAccess.count_item(p, str(d["item"])) >= int(d.get("count", 1))
		"gold":
			result = DialogPartyAccess.get_gold(p) >= int(d["gold"])
		"class":
			result = DialogPartyAccess.has_class(p, str(d["class"]))
		"seen":
			var key := str(d["seen"])
			if not ":" in key:
				key = "%s:%s" % [_dialog_id, key]
			result = has_seen(key)
		"reading":
			var r := Research.reading(str(d["reading"]))
			result = r == str(d["is"]) if d.has("is") else not r.is_empty()
		"find":
			result = Research.has_find(str(d["find"]))
		_:
			push_warning("Dialog: unbekannte Bedingung %s" % JSON.stringify(d))
	return result


## Wurde der Knoten "dialog:knoten" schon einmal gezeigt?
func has_seen(key: String) -> bool:
	return int(_seen.get(key, 0)) > 0


static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return not (v as String).is_empty()
	return true


# --- Effekte ---------------------------------------------------------------------------


func apply_effects(effects: Array) -> void:
	for e: Variant in effects:
		if e is Dictionary:
			apply_effect(e)


## Führt einen Effekt aus. Format: data/dialogs/README.md.
func apply_effect(e: Dictionary) -> void:
	var p := DialogPartyAccess.resolve(party)
	var key := DialogData._primary_key(e, DialogData.EFFECT_KEYS)
	match key:
		"set_flag":
			Game.set_flag(str(e["set_flag"]), e.get("value", true))
		"clear_flag":
			Game.set_flag(str(e["clear_flag"]), false)
		"quest_start":
			Quests.start(str(e[key]))
		"quest_stage":
			# Nur vorwärts: Hinweise in beliebiger Reihenfolge setzen nie zurück.
			var qid := str(e[key])
			if Quests.get_stage(qid) < int(e.get("stage", 0)) or not Quests.is_active(qid):
				Quests.set_stage(qid, int(e.get("stage", 0)))
		"quest_advance":
			Quests.advance(str(e[key]))
		"quest_complete":
			Quests.complete(str(e[key]))
		"quest_fail":
			Quests.fail(str(e[key]))
		"give_item":
			var n := int(e.get("count", 1))
			if DialogPartyAccess.add_item(p, str(e[key]), n):
				Events.log_message("Erhalten: %s ×%d" % [_item_name(str(e[key])), n], "loot")
		"take_item":
			DialogPartyAccess.remove_item(p, str(e[key]), int(e.get("count", 1)))
		"give_gold":
			if DialogPartyAccess.add_gold(p, int(e[key])):
				Events.log_message("%d Gold erhalten" % int(e[key]), "loot")
		"take_gold":
			DialogPartyAccess.add_gold(p, -int(e[key]))
		"give_xp":
			DialogPartyAccess.give_xp(p, int(e[key]))
		"heal_party":
			DialogPartyAccess.heal_all(p, true)
			Events.log_message("Leben und Mana voll.", "info")
		"log":
			Events.log_message(DialogData.localize(e[key]), str(e.get("category", "dialog")))
		"encounter":
			_effect_encounter(e)
		"start_dialog":
			var next_id := str(e[key])
			var spk := str(e.get("speaker", _speaker_id))
			if _active:
				_end_requested = true
				_after_end.append(start.bind(next_id, spk))
			else:
				start.call_deferred(next_id, spk)
		"remove_entity":
			var eid := _speaker_id if e[key] is bool else str(e[key])
			if Game.map != null and Game.map.remove_entity(eid):
				Events.entity_changed.emit(eid)
		"find":
			Research.add_find(str(e[key]))
		"end":
			_end_requested = true
		_:
			push_warning("Dialog: unbekannter Effekt %s" % JSON.stringify(e))


## Kampf starten: beendet den Dialog, danach Events.encounter_triggered.
## Optional "on_victory"/"on_defeat": Effekte nach Events.combat_ended.
func _effect_encounter(e: Dictionary) -> void:
	var entity_id := str(e.get("entity_id", _speaker_id))
	var encounter := {"group": str(e["encounter"]), "source": "dialog", "entity_id": entity_id}
	if e.has("on_victory") or e.has("on_defeat"):
		_pending_encounters[entity_id] = {
			"on_victory": e.get("on_victory", []), "on_defeat": e.get("on_defeat", [])
		}
	if _active:
		_end_requested = true
		_after_end.append(func() -> void: Events.encounter_triggered.emit(encounter))
	else:
		Events.encounter_triggered.emit(encounter)


func _on_combat_ended(result: Dictionary) -> void:
	var entity_id := str(result.get("entity_id", ""))
	if not _pending_encounters.has(entity_id):
		return
	var pending: Dictionary = _pending_encounters[entity_id]
	match str(result.get("result", "")):
		"victory":
			_pending_encounters.erase(entity_id)
			apply_effects(pending.get("on_victory", []))
		"defeat":
			_pending_encounters.erase(entity_id)
			apply_effects(pending.get("on_defeat", []))
		_:
			pass  # geflohen: Dialog/Kampf kann erneut begonnen werden


func _on_dialog_requested(dialog_id: String, speaker_id: String) -> void:
	start(dialog_id, speaker_id)


# --- NPCs (#47) ---------------------------------------------------------------------------


## Ist ein NPC gerade anwesend? (props.requires_flag / props.hidden_flag)
static func npc_present(entity: Dictionary) -> bool:
	var props: Dictionary = entity.get("props", {})
	if props.has("requires_flag") and not _truthy(Game.get_flag(str(props["requires_flag"]), null)):
		return false
	if props.has("hidden_flag") and _truthy(Game.get_flag(str(props["hidden_flag"]), null)):
		return false
	return true


## Ansprechbarer NPC im Feld `cell` (Blick von der Party-Position aus), sonst {}.
func npc_at(cell: Vector2i) -> Dictionary:
	if Game.map == null:
		return {}
	for e in Game.map.get_entities_at(cell):
		if e.get("type") == "npc" and npc_present(e):
			return e
	return {}


## Spricht einen NPC an (Dialog aus props.dialog oder Kurztext aus props.text).
func talk_to(npc: Dictionary) -> bool:
	var props: Dictionary = npc.get("props", {})
	if props.has("dialog"):
		return start(str(props["dialog"]), str(npc.get("id", "")))
	if props.has("text"):
		return show_text(props["text"], str(props.get("name", "")), str(props.get("portrait", "")))
	return false


func _on_interact(cell: Vector2i, dir: int) -> void:
	if not auto_interact or _active or Game.map == null:
		return
	# Durch Wände und geschlossene Türen wird nicht geredet (Gitter sind ok).
	if Game.map.edge_blocks_sight(Game.mover.pos, dir):
		return
	var npc := npc_at(cell)
	if not npc.is_empty():
		talk_to(npc)


## Gleicht bedingte NPCs (requires_flag/hidden_flag) der aktuellen Karte mit den
## Flags ab: fügt sie hinzu bzw. entfernt sie (Events.entity_changed).
func sync_npcs() -> void:
	var map := Game.map
	if map == null:
		return
	for e: Dictionary in _conditional_npcs_for(map):
		var eid := str(e.get("id", ""))
		var exists := not map.get_entity(eid).is_empty()
		var present := npc_present(e)
		if present and not exists:
			map.add_entity(e.duplicate(true))
			Events.entity_changed.emit(eid)
		elif not present and exists:
			map.remove_entity(eid)
			Events.entity_changed.emit(eid)


func _conditional_npcs_for(map: DungeonMap) -> Array:
	if _conditional_npcs.has(map.id):
		return _conditional_npcs[map.id]
	var source := map
	if FileAccess.file_exists(MapLoader.MAP_DIR + map.id + ".json"):
		var original := MapLoader.load_map(map.id)
		if original != null:
			source = original
	var list: Array = []
	# Deko darf mitgehen (z. B. der Kahn des Fährmanns)
	for e in source.get_entities_of_type("npc") + source.get_entities_of_type("deco"):
		var props: Dictionary = e.get("props", {})
		if props.has("requires_flag") or props.has("hidden_flag"):
			list.append(e.duplicate(true))
	_conditional_npcs[map.id] = list
	return list


# --- SaveSystem-Provider ------------------------------------------------------------------


func reset() -> void:
	if _active:
		_after_end.clear()
		end()
	_seen.clear()
	_chosen.clear()
	_pending_encounters.clear()


func save_data() -> Dictionary:
	return {
		"seen": _seen.duplicate(),
		"chosen": _chosen.duplicate(),
		"pending_encounters": _pending_encounters.duplicate(true),
	}


func load_data(data: Dictionary) -> void:
	if _active:
		_after_end.clear()
		end()
	_seen = (data.get("seen", {}) as Dictionary).duplicate()
	_chosen = (data.get("chosen", {}) as Dictionary).duplicate()
	_pending_encounters = (data.get("pending_encounters", {}) as Dictionary).duplicate(true)
