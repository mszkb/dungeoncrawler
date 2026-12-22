extends Node
## Autoload "Spells" – Zauber-Datenbank, Mana, Zauberwirkung (Issues #40–#44).
##
## Vertrag "Zauber" (docs/interfaces.md):
##     Spells.get_spell(id) -> Dictionary
##     Spells.known_spells(character) -> Array        (Zauber-IDs)
##     Spells.can_cast(character, id[, context]) -> bool
##     Spells.cast(caster, id, targets, context) -> Dictionary
## Erweiterungen (Mana, Lernen, Erkundung, Effekte): docs/spells.md.
##
## Entscheidung (#40): Mana-Punkte (Character.mp/mp_max) statt Wizardry-Charges.

## Ergebnis eines Zaubers (gleiches Dictionary wie cast()). Bereichsintern.
signal spell_resolved(result: Dictionary)
## Erkundungseffekt (light, levitate) ist abgelaufen.
signal party_effect_expired(effect_id: String)

const SAVE_KEY := "spells"
## Standard: Zauberstufe L ab Charakterlevel 2L-1 (überschreibbar per
## data/classes/<class_id>.json -> "spell_progression": [lvl_für_stufe1, ...]).
const CLASSES_DIR := "res://data/classes"
const MAX_SPELL_LEVEL := 7
## Volle Regeneration ohne Boni in so vielen Sekunden (passiv beim Erkunden).
const FULL_REGEN_SECONDS := 900.0
## Multiplikator beim Rasten (Taste "rest").
const REST_MULTIPLIER := 12.0
## Standard-Rastdauer in Sekunden (Spielzeit-Äquivalent).
const REST_SECONDS := 60.0
## CanvasLayer der Zauber-Effekte (über dem Spiel, unter Menüs mit höherem Layer).
const VFX_LAYER := 5

## Alle Zauber: id -> normalisiertes Dictionary.
var spells: Dictionary = {}
var load_errors: Array[String] = []
var rng := RandomNumberGenerator.new()
## Passive Mana-Regeneration im Erkundungsmodus.
var passive_regen: bool = true
## Globaler Regenerationsfaktor (z. B. Idle-Upgrades, #56–#59).
var regen_multiplier: float = 1.0
## VFX/SFX abspielen (Tests schalten das ab).
var feedback_enabled: bool = true
## Kampf-UI spielt Bild und Ton selbst ab, wenn das Ereignis an der Reihe ist (play_feedback).
var defer_combat_feedback: bool = false
## VFX auch im Headless-Betrieb erzeugen (Tests).
var force_vfx: bool = false

## Gelernte Zauber (Schriftrollen/Lehrer): character_key -> Array[String]
var _learned: Dictionary = {}
## Bruchteile regenerierten Manas: character_key -> float
var _mp_fraction: Dictionary = {}
## Erkundungszustand: {"effects": {...}, "mark": {...}} – siehe SpellUtility.
var _state: Dictionary = {"effects": {}, "mark": {}}
var _progression_cache: Dictionary = {}
var _vfx_layer: CanvasLayer = null


func _ready() -> void:
	rng.randomize()
	reload()
	SaveSystem.register_provider(SAVE_KEY, self)
	Events.cell_entered.connect(_on_cell_entered)
	Events.map_loaded.connect(_on_map_loaded)


func _process(delta: float) -> void:
	if passive_regen and Game.mode == Game.Mode.EXPLORE and not get_tree().paused:
		regenerate_party(delta)


## Lädt die Zauber-Datenbank neu (data/spells/*.json).
func reload(dir_path := SpellData.DATA_DIR) -> void:
	var res := SpellData.load_dir(dir_path)
	spells = res["spells"]
	load_errors = res["errors"]
	for e in load_errors:
		push_warning("Spells: " + e)


# --- Datenbank ------------------------------------------------------------------------


func get_spell(id: String) -> Dictionary:
	return spells.get(id, {})


func has_spell(id: String) -> bool:
	return spells.has(id)


## Alle Zauber-IDs, optional gefiltert (school, class_id, context), sortiert nach
## Schule, Stufe, Name.
func list_spells(school := "", class_id := "", context := "") -> Array[String]:
	var out: Array[String] = []
	for id: String in spells:
		var s: Dictionary = spells[id]
		if not school.is_empty() and s["school"] != school:
			continue
		if not class_id.is_empty() and not class_id in s["classes"]:
			continue
		if not context.is_empty() and not context_allows(s, context):
			continue
		out.append(id)
	out.sort_custom(_compare_spells)
	return out


func _compare_spells(a: String, b: String) -> bool:
	var sa: Dictionary = spells[a]
	var sb: Dictionary = spells[b]
	var ia := SpellData.SCHOOLS.find(sa["school"])
	var ib := SpellData.SCHOOLS.find(sb["school"])
	if ia != ib:
		return ia < ib
	if sa["level"] != sb["level"]:
		return sa["level"] < sb["level"]
	return str(sa["name"]) < str(sb["name"])


static func context_allows(spell: Dictionary, context: String) -> bool:
	var c := str(spell.get("context", "combat"))
	return c == "both" or c == context


## Aktueller Kontext aus Game.mode: "combat" im Kampf, sonst "explore".
func current_context() -> String:
	return "combat" if Game.mode == Game.Mode.COMBAT else "explore"


# --- Lernen & Zauberstufen ---------------------------------------------------------------


## Höchste Zauberstufe, die der Charakter wirken kann (0 = keine).
func max_spell_level(character: Variant) -> int:
	var level := int(SpellEffects.prop(character, "level", 1))
	var prog := _progression(str(SpellEffects.prop(character, "class_id", "")))
	var best := 0
	for i in prog.size():
		if level >= int(prog[i]):
			best = i + 1
	return best


func _progression(class_id: String) -> Array:
	if _progression_cache.has(class_id):
		return _progression_cache[class_id]
	var prog: Array = []
	var path := CLASSES_DIR.path_join(class_id + ".json")
	if not class_id.is_empty() and FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and (d as Dictionary).get("spell_progression") is Array:
			prog = d["spell_progression"]
	if prog.is_empty():
		for l in range(1, MAX_SPELL_LEVEL + 1):
			prog.append(2 * l - 1)
	_progression_cache[class_id] = prog
	return prog


## Darf die Klasse des Charakters den Zauber grundsätzlich lernen (Klasse + Stufe)?
func can_learn(character: Variant, id: String) -> bool:
	var s := get_spell(id)
	if s.is_empty():
		return false
	if not str(SpellEffects.prop(character, "class_id", "")) in s["classes"]:
		return false
	return int(s["level"]) <= max_spell_level(character)


## Zauber lernen (Schriftrolle, Lehrer). Gibt false zurück, wenn nicht möglich
## oder bereits bekannt.
func learn_spell(character: Variant, id: String) -> bool:
	if not can_learn(character, id) or knows(character, id):
		return false
	var key := _char_key(character)
	var list: Array = _learned.get(key, [])
	list.append(id)
	_learned[key] = list
	Events.log_message(
		"%s lernt %s." % [SpellEffects.display_name(character), get_spell(id)["name"]], "info"
	)
	return true


func knows(character: Variant, id: String) -> bool:
	return id in known_spells(character)


## Bekannte Zauber (IDs): Klasse passt, Stufe erreicht und entweder automatisch
## (learn "level") oder gelernt. Zusätzlich ein evtl. Feld `spells` am Charakter.
func known_spells(character: Variant) -> Array:
	var learned: Array = _learned.get(_char_key(character), [])
	var extra: Variant = SpellEffects.prop(character, "spells", [])
	var out: Array = []
	for id in list_spells():
		var s: Dictionary = spells[id]
		var listed: bool = id in learned or (extra is Array and id in extra)
		if listed or (s["learn"] == "level" and can_learn(character, id)):
			out.append(id)
	return out


# --- Wirken -----------------------------------------------------------------------------


## Grund, warum nicht gewirkt werden kann ("" = möglich).
func cast_check(character: Variant, id: String, context := "") -> String:
	var s := get_spell(id)
	if s.is_empty():
		return "unknown_spell"
	if context.is_empty():
		context = current_context()
	if not SpellEffects.is_alive(character):
		return "dead"
	for st in SpellEffects.BLOCKING_STATUS:
		if SpellEffects.has_status(character, st):
			return st
	if not knows(character, id):
		return "not_known"
	if not context_allows(s, context):
		return "wrong_context"
	if int(SpellEffects.prop(character, "mp", 0)) < int(s["mp_cost"]):
		return "no_mp"
	return ""


func can_cast(character: Variant, id: String, context := "") -> bool:
	return cast_check(character, id, context).is_empty()


## Deutscher Text zu einem cast_check-Grund.
static func reason_text(reason: String) -> String:
	match reason:
		"unknown_spell":
			return "Diesen Zauber gibt es nicht."
		"dead":
			return "Tote zaubern nicht."
		"silence":
			return "Zum Schweigen gebracht – kein Zauber möglich."
		"sleep":
			return "Schläft und kann nicht zaubern."
		"paralyze":
			return "Gelähmt und kann nicht zaubern."
		"not_known":
			return "Dieser Zauber ist nicht bekannt."
		"wrong_context":
			return "Dieser Zauber wirkt hier nicht."
		"no_mp":
			return "Nicht genug Mana."
	return "Der Zauber misslingt."


## Wirkt einen Zauber. `targets` leer -> automatisch (self/party/none).
## Ergebnis:
##   {"ok", "spell_id", "spell_name", "caster", "context", "mp_cost", "reason",
##    "log": String, "lines": Array[String],
##    "targets": [{"target", "name", "damage", "heal", "status_added",
##                 "status_removed", "resisted", "revived", "killed"}],
##    "utility": Dictionary}
func cast(caster: Variant, id: String, targets: Array = [], context := "") -> Dictionary:
	if context.is_empty():
		context = current_context()
	var s := get_spell(id)
	var result := {
		"ok": false,
		"spell_id": id,
		"spell_name": s.get("name", id),
		"caster": caster,
		"context": context,
		"mp_cost": 0,
		"reason": "",
		"log": "",
		"lines": [],
		"targets": [],
		"utility": {}
	}
	var reason := cast_check(caster, id, context)
	var who := SpellEffects.display_name(caster)
	if not reason.is_empty():
		result["reason"] = reason
		result["log"] = "%s: %s" % [who, reason_text(reason)]
		if not _is_deferred(context):
			_feedback_fail()
		return result
	var cost := int(s["mp_cost"])
	SpellEffects.set_prop(caster, "mp", int(SpellEffects.prop(caster, "mp", 0)) - cost)
	result["mp_cost"] = cost
	var final_targets := resolve_targets(s, caster, targets)
	var lines: Array[String] = ["%s wirkt %s." % [who, s["name"]]]
	var per_target: Dictionary = {}
	var ok := true
	for e: Dictionary in s["effect"]:
		var etype := str(e.get("type", ""))
		if etype in ["light", "detect", "teleport", "levitate"]:
			var u := _apply_utility(etype, e)
			result["utility"].merge(u, true)
			lines.append(str(u.get("text", "")))
			ok = ok and bool(u.get("ok", true))
			continue
		for i in final_targets.size():
			var t: Variant = final_targets[i]
			var r := _apply_effect(etype, e, s, caster, t, i)
			if not r.is_empty():
				_merge_target(per_target, t, r)
	for entry: Dictionary in per_target.values():
		result["targets"].append(entry)
		lines.append(_target_line(entry))
	result["ok"] = ok
	result["lines"] = lines
	result["log"] = " ".join(lines.filter(func(l: String) -> bool: return not l.is_empty()))
	Events.spell_cast.emit(caster, id, final_targets)
	Events.log_message(result["log"], "combat" if context == "combat" else "info")
	if caster is Object:
		Events.character_changed.emit(caster)
	if not _is_deferred(context):
		_feedback(s, final_targets)
	spell_resolved.emit(result)
	return result


## Ziele auflösen: "self" -> [caster], "party" ohne Ziele -> lebende Party,
## "none" -> []. Sonst die übergebenen Ziele (Kampf/UI wählt).
func resolve_targets(spell: Dictionary, caster: Variant, targets: Array) -> Array:
	match str(spell.get("target", "enemy")):
		"self":
			return [caster]
		"none":
			return []
		"party":
			if targets.is_empty():
				var members := party_members()
				return members if not members.is_empty() else [caster]
	return targets


func _apply_effect(
	etype: String, e: Dictionary, s: Dictionary, caster: Variant, t: Variant, i: int
) -> Dictionary:
	match etype:
		"damage":
			var r := SpellEffects.apply_damage(e, s, caster, t, i, rng)
			if r.has("damage") and e.has("apply"):
				r.merge(SpellEffects.apply_status(e["apply"], s, t, rng))
			return r
		"heal":
			return SpellEffects.apply_heal(e, s, caster, t, rng)
		"status":
			return SpellEffects.apply_status(e, s, t, rng)
		"cure":
			return SpellEffects.apply_cure(e, t)
		"revive":
			return SpellEffects.apply_revive(e, t)
	return {}


func _apply_utility(etype: String, e: Dictionary) -> Dictionary:
	match etype:
		"light":
			return SpellUtility.light(e, _state)
		"levitate":
			return SpellUtility.levitate(e, _state)
		"detect":
			return SpellUtility.detect(e)
		"teleport":
			return SpellUtility.teleport(e, _state)
	return {}


static func _merge_target(per_target: Dictionary, t: Variant, r: Dictionary) -> void:
	var key: Variant = t.get_instance_id() if t is Object else per_target.size()
	if t is Dictionary:
		for k in per_target:
			if is_same(per_target[k]["target"], t):
				key = k
	if not per_target.has(key):
		per_target[key] = {
			"target": t,
			"name": SpellEffects.display_name(t),
			"damage": 0,
			"heal": 0,
			"status_added": [],
			"status_removed": [],
			"resisted": [],
			"revived": false,
			"killed": false
		}
	var entry: Dictionary = per_target[key]
	entry["damage"] += int(r.get("damage", 0))
	entry["heal"] += int(r.get("heal", 0))
	for k in ["status_added", "status_removed", "resisted"]:
		entry[k].append_array(r.get(k, []))
	entry["revived"] = entry["revived"] or r.get("revived", false)
	entry["killed"] = entry["killed"] or r.get("killed", false)


static func _target_line(entry: Dictionary) -> String:
	var parts: Array[String] = []
	if entry["revived"]:
		parts.append("kehrt ins Leben zurück")
	if entry["damage"] > 0:
		parts.append("erleidet %d Schaden" % entry["damage"])
	if entry["heal"] > 0 and not entry["revived"]:
		parts.append("erhält %d LP" % entry["heal"])
	for sid in entry["status_added"]:
		parts.append(status_text(sid))
	if not entry["status_removed"].is_empty():
		parts.append(
			(
				"ist geheilt von %s"
				% ", ".join(
					entry["status_removed"].map(func(x: String) -> String: return status_name(x))
				)
			)
		)
	if not entry["resisted"].is_empty():
		parts.append("widersteht")
	if entry["killed"]:
		parts.append("und fällt")
	if parts.is_empty():
		return "%s bleibt unberührt." % entry["name"]
	return "%s %s." % [entry["name"], ", ".join(parts)]


static func status_name(sid: String) -> String:
	var names := {
		"poison": "Gift",
		"sleep": "Schlaf",
		"paralyze": "Lähmung",
		"silence": "Stille",
		"blind": "Blindheit",
		"shield": "Schild",
		"haste": "Eile",
		"bless": "Segen",
		"regen": "Regeneration",
		"slow": "Verlangsamung"
	}
	return names.get(sid, sid)


static func status_text(sid: String) -> String:
	var texts := {
		"sleep": "schläft ein",
		"paralyze": "erstarrt",
		"silence": "verstummt",
		"blind": "ist geblendet",
		"slow": "wird langsamer",
		"poison": "ist vergiftet",
		"shield": "wird abgeschirmt",
		"haste": "wird schneller",
		"bless": "ist gesegnet",
		"regen": "regeneriert"
	}
	return texts.get(sid, "ist betroffen (%s)" % sid)


# --- Mana -------------------------------------------------------------------------------


## Mana pro Sekunde (ohne Multiplikator): mp_max / FULL_REGEN_SECONDS,
## +5 % je Punkt Attributbonus (Int bzw. Weisheit, der höhere).
func regen_rate(character: Variant) -> float:
	var mp_max := int(SpellEffects.prop(character, "mp_max", 0))
	if mp_max <= 0:
		return 0.0
	var attr := maxi(
		SpellEffects.attribute(character, "int"), SpellEffects.attribute(character, "wis")
	)
	var bonus := 1.0 + maxf(0.0, (attr - 10) / 2.0) * 0.05
	return mp_max / FULL_REGEN_SECONDS * bonus


## Regeneriert Mana für `seconds` Sekunden (Rasten, Idle, Offline). Gibt die
## tatsächlich gewonnenen MP zurück. Tote regenerieren nicht.
func regenerate(character: Variant, seconds: float, multiplier := 1.0) -> int:
	if seconds <= 0.0 or not SpellEffects.is_alive(character):
		return 0
	var mp := int(SpellEffects.prop(character, "mp", 0))
	var mp_max := int(SpellEffects.prop(character, "mp_max", 0))
	var key := _char_key(character)
	if mp >= mp_max:
		_mp_fraction.erase(key)
		return 0
	var amount: float = (
		regen_rate(character) * seconds * multiplier * regen_multiplier
		+ float(_mp_fraction.get(key, 0.0))
	)
	var gained := mini(int(floor(amount)), mp_max - mp)
	_mp_fraction[key] = amount - floor(amount) if mp + gained < mp_max else 0.0
	if gained > 0:
		SpellEffects.set_prop(character, "mp", mp + gained)
		if character is Object:
			Events.character_changed.emit(character)
	return gained


func regenerate_party(seconds: float, multiplier := 1.0) -> int:
	var total := 0
	for c in party_members():
		total += regenerate(c, seconds, multiplier)
	return total


## Rasten (Taste "rest", vom UI/Spielablauf aufgerufen): beschleunigte Regeneration.
func rest(seconds := REST_SECONDS) -> int:
	var gained := regenerate_party(seconds, REST_MULTIPLIER)
	if gained > 0:
		Events.log_message("Die Gruppe rastet und sammelt %d Mana." % gained, "info")
	return gained


## Mana direkt auffüllen (Tränke, Items). Gibt tatsächliche MP zurück.
func restore_mp(character: Variant, amount: int) -> int:
	var mp := int(SpellEffects.prop(character, "mp", 0))
	var gained := clampi(int(SpellEffects.prop(character, "mp_max", 0)) - mp, 0, amount)
	SpellEffects.set_prop(character, "mp", mp + gained)
	if gained > 0 and character is Object:
		Events.character_changed.emit(character)
	return gained


# --- Erkundungseffekte ------------------------------------------------------------------


func has_party_effect(effect_id: String) -> bool:
	return (_state["effects"] as Dictionary).has(effect_id)


## Verbleibende Schritte eines Erkundungseffekts (0 = inaktiv).
func party_effect_steps(effect_id: String) -> int:
	return int((_state["effects"] as Dictionary).get(effect_id, {}).get("steps", 0))


## Für Levels (#43): Gruben/Druckplatten ignorieren, solange die Party schwebt.
func is_levitating() -> bool:
	return has_party_effect("levitate")


func clear_party_effects() -> void:
	if has_party_effect("light"):
		Game.set_light_bonus(0.0, "spell")
	(_state["effects"] as Dictionary).clear()


func get_mark() -> Dictionary:
	return _state["mark"]


func _on_cell_entered(_cell: Vector2i) -> void:
	for key in SpellUtility.step(_state):
		party_effect_expired.emit(key)
		Events.log_message(
			"Das magische Licht erlischt." if key == "light" else "Die Gruppe sinkt zu Boden.",
			"info"
		)


func _on_map_loaded(_map: DungeonMap) -> void:
	# Licht wirkt auf neuer Ebene weiter (Game.load_map setzt den Bonus nicht zurück).
	var light: Dictionary = (_state["effects"] as Dictionary).get("light", {})
	if not light.is_empty():
		Game.set_light_bonus(float(light["tiles"]), "spell")


# --- Party-Zugriff ----------------------------------------------------------------------


## Lebende Party-Mitglieder (leer, solange Party noch ein Stub ist).
func party_members() -> Array:
	var members: Variant = Party.get("members")
	if not members is Array:
		return []
	return (members as Array).filter(func(c: Variant) -> bool: return SpellEffects.is_alive(c))


static func _char_key(character: Variant) -> String:
	var id := str(SpellEffects.prop(character, "id", ""))
	if id.is_empty() and character is Object:
		id = "obj_%d" % (character as Object).get_instance_id()
	return id


# --- Effekte (VFX/SFX) ------------------------------------------------------------------


## Spielt SFX und VFX eines Zaubers (abschaltbar über feedback_enabled).
func _feedback(spell: Dictionary, _targets: Array) -> void:
	if not feedback_enabled:
		return
	Audio.play_sfx(SpellSfx.stream_for(spell))
	play_vfx(spell)


func _is_deferred(context: String) -> bool:
	return defer_combat_feedback and context == "combat"


## Ton einmal, Effekt je Rechteck (Bildschirm); ohne Rechtecke mittig über der DungeonView.
func play_feedback(id: String, rects: Array[Rect2] = []) -> void:
	if not feedback_enabled:
		return
	var spell := get_spell(id)
	Audio.play_sfx(SpellSfx.stream_for(spell))
	if rects.is_empty():
		play_vfx(spell)
	for rect in rects:
		play_vfx(spell, rect)


func _feedback_fail() -> void:
	if feedback_enabled:
		Audio.play_sfx(SpellSfx.stream_for_key("spell_fail"))


## Effekt-Overlay über der DungeonView (bzw. über dem ganzen Bild, falls keine da ist).
## Liegt in einer eigenen CanvasLayer dieses Autoloads – keine Nodes in fremden Szenen.
func play_vfx(spell: Dictionary, target := Rect2()) -> SpellVfx:
	if DisplayServer.get_name() == "headless" and not force_vfx:
		return null
	if _vfx_layer == null:
		_vfx_layer = CanvasLayer.new()
		_vfx_layer.name = "SpellVfxLayer"
		_vfx_layer.layer = VFX_LAYER
		add_child(_vfx_layer)
	if target.has_area():
		return SpellVfx.spawn(_vfx_layer, spell, target)
	var rect := get_viewport().get_visible_rect()
	var view := DungeonView.find_in(get_tree())
	if view != null and view.is_visible_in_tree():
		rect = view.get_global_rect()
	return SpellVfx.spawn(_vfx_layer, spell, rect)


# --- Savegame ---------------------------------------------------------------------------


func save_data() -> Dictionary:
	return {
		"learned": _learned.duplicate(true),
		"effects": (_state["effects"] as Dictionary).duplicate(true),
		"mark": (_state["mark"] as Dictionary).duplicate(true),
	}


func load_data(data: Dictionary) -> void:
	_learned = (data.get("learned", {}) as Dictionary).duplicate(true)
	_state = {
		"effects": (data.get("effects", {}) as Dictionary).duplicate(true),
		"mark": (data.get("mark", {}) as Dictionary).duplicate(true),
	}
	_mp_fraction.clear()
	var light: Dictionary = _state["effects"].get("light", {})
	Game.set_light_bonus(float(light.get("tiles", 0.0)), "spell")


## Testisolation / neues Spiel.
func reset() -> void:
	_learned.clear()
	_mp_fraction.clear()
	clear_party_effects()
	_state = {"effects": {}, "mark": {}}
