# gdlint: disable=max-public-methods
# (viele öffentliche Methoden sind Vertrag, siehe docs/interfaces.md)
class_name Character
extends Resource
## Ein Party-Mitglied (Vertrag: docs/interfaces.md, Abschnitt Charakter).
##
## Werte sind datengetrieben: Klasse (`data/classes/<id>.json`), Volk
## (`races.json`), Fähigkeiten (`skills.json`) und Formeln (`progression.json`).
## Abgeleitete Werte liefert `get_stat()`; `hp_max`/`mp_max` werden von
## `recalculate()` gepflegt (nach Level-Up, Ausrüstung, Modifikatoren).
##
## Änderungen melden sich über das eingebaute Resource-Signal `changed`
## (`emit_changed()`); der Autoload `Party` leitet das an
## `Events.character_changed(character)` weiter.

## HP sind auf 0 gefallen.
signal died
## Neues Level erreicht (bei mehreren Level-Ups einmal pro Level).
signal leveled_up(new_level: int)

const ATTRIBUTES := ["str", "dex", "con", "int", "wis", "cha"]
const PORTRAIT_DIR := "res://assets/gfx/portraits/"

## Aktuelles Biom (z. B. "forest") für Biom-Boni; setzt `Party` bei `map_loaded`.
static var current_biome: String = ""

var id: String = ""
var display_name: String = ""
var class_id: String = ""
var race_id: String = "human"
var level: int = 1
var xp: int = 0
var hp: int = 10
var hp_max: int = 10
var mp: int = 0
var mp_max: int = 0
## Basis-Attribute (gewürfelt + verteilt, inkl. Volk/Klasse). Effektiv: get_attribute().
var attributes: Dictionary = {"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10}
## Fähigkeit-ID → Rang.
var skills: Dictionary = {}
## 0 = vorne, 1 = hinten.
var row: int = 0
## effect_id → {"turns": int, "power": int, "source": String} (Schema: Bereich Kampf).
var status: Dictionary = {}
var portrait: Texture2D = null
## Portrait-Schlüssel (Datei `assets/gfx/portraits/<id>.png`, falls vorhanden).
var portrait_id: String = ""
## Slot → Item-ID (Slots: ItemDB.SLOTS).
var equipment: Dictionary = {}
## Unverteilte Punkte aus Level-Ups (#30).
var attribute_points: int = 0
var skill_points: int = 0
## Quelle → {stat/attribut: Wert} (Buffs, Flüche, Idle-Boni …).
var modifiers: Dictionary = {}

# --- Grundzustand ----------------------------------------------------------------------


func is_alive() -> bool:
	return hp > 0


func class_data() -> Dictionary:
	return ClassRegistry.get_class_data(class_id)


func race_data() -> Dictionary:
	return ClassRegistry.get_race(race_id)


func class_display_name() -> String:
	return ClassRegistry.class_name_of(class_id)


func title() -> String:
	return ClassRegistry.title_for(class_id, level)


## Bevorzugte Reihe laut Klasse (0 vorne / 1 hinten).
func preferred_row() -> int:
	return int(class_data().get("preferred_row", 0))


func is_front_fighter() -> bool:
	return str(class_data().get("role", "")) == "front"


func get_portrait() -> Texture2D:
	if portrait == null and portrait_id != "":
		var path := PORTRAIT_DIR.path_join(portrait_id + ".png")
		if ResourceLoader.exists(path):
			portrait = load(path) as Texture2D
	return portrait


# --- Attribute & Stats -----------------------------------------------------------------


## Effektives Attribut: Basis + Ausrüstung + Modifikatoren + Status.
func get_attribute(attr: String) -> int:
	return maxi(1, int(attributes.get(attr, 10)) + int(_bonus(attr)))


## Modifikator eines Attributs relativ zum neutralen Wert (10).
func attribute_mod(attr: String) -> int:
	return get_attribute(attr) - int(_prog().get("attribute_neutral", 10))


## Abgeleitete Werte. Bekannt: attack, defense, speed (Initiative), magic, hit (%),
## evasion (%), crit (%), carry, resist_<typ> (%), hp_max, mp_max, level und alle
## Attribute. Unbekannte Namen liefern nur Boni (Ausrüstung/Modifikatoren), sonst 0.
func get_stat(stat_name: String) -> int:
	match stat_name:
		"hp_max":
			return hp_max
		"mp_max":
			return mp_max
		"hp":
			return hp
		"mp":
			return mp
		"level":
			return level
	if stat_name in ATTRIBUTES:
		return get_attribute(stat_name)
	return int(floor(_base_stat(stat_name) + _bonus(stat_name)))


## Alle bekannten abgeleiteten Werte (für Charakterbogen-UI).
func get_all_stats() -> Dictionary:
	var out := {}
	for key: String in _prog().get("derived", {}):
		out[key] = get_stat(key)
	out["hp_max"] = hp_max
	out["mp_max"] = mp_max
	return out


func _prog() -> Dictionary:
	return ClassRegistry.progression()


## Formel aus progression.json + Klassen- und Volksboni.
func _base_stat(stat_name: String) -> float:
	var v := 0.0
	var f: Dictionary = _prog().get("derived", {}).get(stat_name, {})
	var cd := class_data()
	for key: String in f:
		var coeff := float(f[key])
		match key:
			"base":
				v += coeff
			"level":
				v += coeff * level
			"magic_attr":
				var ma := str(cd.get("magic_attribute", ""))
				if ma != "":
					v += coeff * attribute_mod(ma)
			_:
				v += coeff * attribute_mod(key)
	v += float(cd.get("stat_bonus", {}).get(stat_name, 0))
	v += float(cd.get("stat_per_level", {}).get(stat_name, 0)) * (level - 1)
	v += float(race_data().get("stats", {}).get(stat_name, 0))
	return v


## Summe aller Boni auf einen Wert: Ausrüstung, Modifikatoren, passive Fähigkeiten,
## Statuseffekte, Biom-Boni der Klasse.
func _bonus(stat_name: String) -> float:
	var v := 0.0
	for slot: String in equipment:
		var item := ItemDB.get_item(str(equipment[slot]))
		v += float(item.get("stats", {}).get(stat_name, 0))
	for src: String in modifiers:
		v += float(modifiers[src].get(stat_name, 0))
	for skill_id: String in skills:
		v += _skill_bonus(skill_id, int(skills[skill_id]), stat_name)
	var status_stats: Dictionary = _prog().get("status_stats", {})
	for eff: String in status:
		if status_stats.has(eff):
			var power := float(status[eff].get("power", 1)) if status[eff] is Dictionary else 1.0
			v += float(status_stats[eff].get(stat_name, 0)) * maxf(power, 1.0)
	if current_biome != "":
		v += float(class_data().get("biome_bonus", {}).get(current_biome, {}).get(stat_name, 0))
	return v


func _skill_bonus(skill_id: String, rank: int, stat_name: String) -> float:
	if rank <= 0:
		return 0.0
	var s := ClassRegistry.get_skill(skill_id)
	if s.is_empty() or not _skill_conditions_met(s):
		return 0.0
	var v := float(s.get("stats_per_rank", {}).get(stat_name, 0)) * rank
	var cond: Dictionary = s.get("conditional", {})
	if not cond.is_empty() and hp_max > 0:
		if float(hp) / hp_max < float(cond.get("hp_below", 0)):
			v += float(cond.get("stats_per_rank", {}).get(stat_name, 0)) * rank
	return v


func _skill_conditions_met(s: Dictionary) -> bool:
	var req := str(s.get("requires_equipment", ""))
	if req == "shield" and not _has_shield():
		return false
	if req == "ranged" and attack_range() != "ranged":
		return false
	var biome := str(s.get("biome", ""))
	return biome == "" or biome == current_biome


func _has_shield() -> bool:
	return ItemDB.get_item(str(equipment.get("offhand", ""))).get("category", "") == "shield"


## HP/MP-Maximum neu berechnen (nach Level, Attributen, Ausrüstung). Ohne bekannte
## Klasse bleiben manuell gesetzte Werte unangetastet (Mocks, Tests anderer Bereiche).
func recalculate() -> void:
	var cd := class_data()
	if cd.is_empty():
		return
	var con_mod := attribute_mod("con")
	var hp_per := maxi(1, int(cd.get("hp_per_level", 5)) + int(floor(con_mod / 2.0)))
	var base_hp := int(cd.get("hp_base", 10)) + int(race_data().get("hp_bonus", 0)) + con_mod
	hp_max = maxi(1, base_hp + (level - 1) * hp_per + int(_bonus("hp_max")))
	var mp_total := 0
	var first := _first_spell_level()
	if first > 0 and level >= first:
		var ma := str(cd.get("magic_attribute", ""))
		var mag_mod := attribute_mod(ma) if ma != "" else 0
		var mp_per := maxi(0, int(cd.get("mp_per_level", 0)) + int(floor(mag_mod / 2.0)))
		mp_total = maxi(0, int(cd.get("mp_base", 0)) + mag_mod + (level - first) * mp_per)
	mp_max = maxi(0, mp_total + int(_bonus("mp_max")))
	hp = mini(hp, hp_max)
	mp = mini(mp, mp_max)


func _first_spell_level() -> int:
	var table: Dictionary = class_data().get("spell_levels", {})
	var first := 0
	for key: String in table:
		if int(table[key]) > 0 and (first == 0 or int(key) < first):
			first = int(key)
	return first


## Modifikator setzen/ersetzen (Buff, Fluch, Idle-Bonus). stats: {"attack": 2, "str": 1}.
func add_modifier(source: String, stats: Dictionary) -> void:
	modifiers[source] = stats.duplicate()
	recalculate()
	emit_changed()


func remove_modifier(source: String) -> void:
	if modifiers.erase(source):
		recalculate()
		emit_changed()


# --- Schaden & Heilung -------------------------------------------------------------------


## Wendet Schaden an (Resistenz `resist_<type>` in %, max. resist_cap). Liefert den
## tatsächlichen Schaden. Mindestens 1, wenn amount > 0.
func take_damage(amount: int, type: String = "physical") -> int:
	if not is_alive() or amount <= 0:
		return 0
	if Game.get_flag("debug_god", false):  # Debug-Cheat (#71)
		return 0
	var cap := int(_prog().get("resist_cap", 90))
	var resist := clampi(get_stat("resist_" + type), -100, cap)
	var dmg := maxi(1, int(round(amount * (100 - resist) / 100.0)))
	dmg = mini(dmg, hp)
	hp -= dmg
	if hp <= 0:
		hp = 0
		status.clear()
		died.emit()
	emit_changed()
	return dmg


## Heilt (nicht über hp_max, nicht bei Toten). Liefert tatsächliche Heilung.
func heal(amount: int) -> int:
	if not is_alive() or amount <= 0:
		return 0
	var actual := mini(amount, hp_max - hp)
	hp += actual
	if actual > 0:
		emit_changed()
	return actual


func restore_mp(amount: int) -> int:
	if amount <= 0:
		return 0
	var actual := mini(amount, mp_max - mp)
	mp += actual
	if actual > 0:
		emit_changed()
	return actual


## Zieht MP ab; false (ohne Änderung), wenn nicht genug.
func spend_mp(amount: int) -> bool:
	if amount > mp:
		return false
	mp -= amount
	if amount > 0:
		emit_changed()
	return true


## Holt einen Toten zurück (hp_amount wird auf 1..hp_max begrenzt).
func revive(hp_amount: int = 1) -> bool:
	if is_alive():
		return false
	hp = clampi(hp_amount, 1, hp_max)
	status.clear()
	emit_changed()
	return true


func full_restore() -> void:
	if not is_alive():
		return
	hp = hp_max
	mp = mp_max
	emit_changed()


func has_status(effect_id: String) -> bool:
	return status.has(effect_id)


func clear_status(effect_id: String) -> bool:
	if status.erase(effect_id):
		emit_changed()
		return true
	return false


# --- Erfahrung & Level (#24, #30) ----------------------------------------------------------


func xp_for_next_level() -> int:
	return ClassRegistry.xp_for_level(level + 1)


## Fehlende XP bis zum nächsten Level (0 bei Maximallevel).
func xp_to_next() -> int:
	if level >= ClassRegistry.max_level():
		return 0
	return maxi(0, xp_for_next_level() - xp)


## XP gutschreiben; steigt automatisch auf. Liefert Anzahl gewonnener Level.
func add_xp(amount: int) -> int:
	if amount <= 0 or not is_alive():
		return 0
	xp += amount
	var gained := 0
	while level < ClassRegistry.max_level() and xp >= xp_for_next_level():
		_level_up()
		gained += 1
	emit_changed()
	return gained


func _level_up() -> void:
	var old_hp_max := hp_max
	var old_mp_max := mp_max
	level += 1
	attribute_points += int(_prog().get("attribute_points_per_level", 1))
	skill_points += int(_prog().get("skill_points_per_level", 1))
	recalculate()
	hp += maxi(0, hp_max - old_hp_max)
	mp += maxi(0, mp_max - old_mp_max)
	leveled_up.emit(level)


## Attributpunkt verteilen (bis attribute_max).
func spend_attribute_point(attr: String) -> bool:
	if attribute_points <= 0 or not attr in ATTRIBUTES:
		return false
	if int(attributes.get(attr, 10)) >= int(_prog().get("attribute_max", 25)):
		return false
	attributes[attr] = int(attributes.get(attr, 10)) + 1
	attribute_points -= 1
	var old_hp_max := hp_max
	recalculate()
	hp += maxi(0, hp_max - old_hp_max)
	emit_changed()
	return true


# --- Fähigkeiten -------------------------------------------------------------------------


func get_skill_rank(skill_id: String) -> int:
	return int(skills.get(skill_id, 0))


## Grund, warum die Fähigkeit nicht gelernt werden kann ("" = möglich).
func skill_learn_block_reason(skill_id: String) -> String:
	var entry := ClassRegistry.skill_tree_entry(class_id, skill_id)
	if entry.is_empty():
		return "Nicht im Skillbaum der Klasse."
	var s := ClassRegistry.get_skill(skill_id)
	if get_skill_rank(skill_id) >= int(s.get("max_rank", 1)):
		return "Höchster Rang erreicht."
	if level < int(entry.get("level", 1)):
		return "Benötigt Level %d." % int(entry.get("level", 1))
	for req: String in entry.get("requires", []):
		if get_skill_rank(req) <= 0:
			return "Benötigt %s." % ClassRegistry.get_skill(req).get("name", req)
	if skill_points <= 0:
		return "Keine Fähigkeitspunkte."
	return ""


func can_learn_skill(skill_id: String) -> bool:
	return skill_learn_block_reason(skill_id) == ""


## Rang +1 gegen einen Fähigkeitspunkt.
func learn_skill(skill_id: String) -> bool:
	if not can_learn_skill(skill_id):
		return false
	skill_points -= 1
	skills[skill_id] = get_skill_rank(skill_id) + 1
	recalculate()
	emit_changed()
	return true


## Fähigkeiten, die jetzt gelernt/gesteigert werden können.
func learnable_skills() -> Array:
	var out := []
	for e: Dictionary in class_data().get("skill_tree", []):
		if can_learn_skill(e["skill"]):
			out.append(e["skill"])
	return out


## Aktive Fähigkeit einsetzbar? (gelernt, lebt, genug MP, Ausrüstung passt)
func can_use_skill(skill_id: String) -> bool:
	var s := ClassRegistry.get_skill(skill_id)
	if s.is_empty() or s.get("type") != "active" or get_skill_rank(skill_id) <= 0:
		return false
	if not is_alive() or has_status("sleep") or has_status("paralyze"):
		return false
	if mp < int(s.get("cost", {}).get("mp", 0)):
		return false
	return _skill_conditions_met(s)


## Erfolgschance in % für Utility-Fähigkeiten (Fallen, Schlösser, Geheimtüren).
## 0 wenn ungelernt (außer "untrained": true), max. 95.
func skill_chance(skill_id: String) -> int:
	var s := ClassRegistry.get_skill(skill_id)
	var rank := get_skill_rank(skill_id)
	if s.is_empty() or not s.has("check") or not is_alive():
		return 0
	if rank <= 0 and not s.get("untrained", false):
		return 0
	var c: Dictionary = s["check"]
	var chance := float(c.get("base", 0)) + float(c.get("per_rank", 0)) * rank
	var attr := str(c.get("attribute", ""))
	if attr != "":
		chance += float(c.get("per_attribute", 0)) * attribute_mod(attr)
	chance += _bonus("skill_" + skill_id)
	return clampi(int(chance), 0, 95)


# --- Zauber (Vertrag mit Bereich Zauber) ---------------------------------------------------


func get_spell_schools() -> Array:
	return ClassRegistry.spell_schools(class_id)


## Höchste wirkbare Zauberstufe auf dem aktuellen Level (0 = keine).
func max_spell_level() -> int:
	return ClassRegistry.max_spell_level(class_id, level)


func can_cast_school(school: String) -> bool:
	return school in get_spell_schools() and max_spell_level() > 0


# --- Ausrüstung --------------------------------------------------------------------------


func get_weapon() -> Dictionary:
	return ItemDB.get_item(str(equipment.get("weapon", "")))


## "melee", "reach" (Nahkampf auch aus Reihe 2) oder "ranged".
func attack_range() -> String:
	var w := get_weapon()
	return str(w.get("range", "melee")) if not w.is_empty() else "melee"


## Wizardry-Regel: Nahkampf nur aus der vorderen Reihe.
func can_attack_from_row() -> bool:
	return row == 0 or attack_range() != "melee"


## Waffenschaden (min, max) ohne Angriffsbonus.
func get_damage_range() -> Vector2i:
	var dmg: Dictionary = get_weapon().get("damage", {})
	if dmg.is_empty():
		var un: Array = _prog().get("simulation", {}).get("unarmed_damage", [1, 2])
		return Vector2i(int(un[0]), int(un[1]))
	return Vector2i(int(dmg.get("min", 1)), int(dmg.get("max", 2)))


func get_damage_type() -> String:
	return str(get_weapon().get("damage", {}).get("type", "physical"))


## Darf die Klasse das Item tragen? (Slot, Kategorie, Klassen-Erlaubnis)
func can_equip(item_id: String) -> bool:
	var item := ItemDB.get_item(item_id)
	var slot := str(item.get("slot", ""))
	if item.is_empty() or not slot in ItemDB.SLOTS:
		return false
	if slot == "accessory":
		return true
	var allowed: Dictionary = class_data().get("equipment", {})
	var key := slot if slot in ["weapon", "offhand"] else "armor"
	if class_data().is_empty():
		return true
	return str(item.get("category", "")) in allowed.get(key, [])


## Legt das Item an. Ergebnis {"ok": bool, "removed": [Item-IDs]} – die entfernten
## Teile muss der Aufrufer (meist Party.equip) zurück ins Inventar legen.
func equip(item_id: String) -> Dictionary:
	if not can_equip(item_id):
		return {"ok": false, "removed": []}
	var item := ItemDB.get_item(item_id)
	var slot := str(item["slot"])
	var removed: Array = []
	if equipment.has(slot):
		removed.append(equipment[slot])
	if slot == "weapon" and item.get("two_handed", false) and equipment.has("offhand"):
		removed.append(equipment["offhand"])
		equipment.erase("offhand")
	if slot == "offhand" and get_weapon().get("two_handed", false):
		removed.append(equipment["weapon"])
		equipment.erase("weapon")
	equipment[slot] = item_id
	recalculate()
	emit_changed()
	return {"ok": true, "removed": removed}


## Legt den Slot ab; liefert die Item-ID ("" wenn leer).
func unequip(slot: String) -> String:
	if not equipment.has(slot):
		return ""
	var id_removed: String = equipment[slot]
	equipment.erase(slot)
	recalculate()
	emit_changed()
	return id_removed


func equipment_weight() -> float:
	var w := 0.0
	for slot: String in equipment:
		w += float(ItemDB.get_item(str(equipment[slot])).get("weight", 0))
	return w


# --- Savegame ----------------------------------------------------------------------------


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"class_id": class_id,
		"race_id": race_id,
		"level": level,
		"xp": xp,
		"hp": hp,
		"hp_max": hp_max,
		"mp": mp,
		"mp_max": mp_max,
		"attributes": attributes.duplicate(),
		"skills": skills.duplicate(),
		"row": row,
		"status": status.duplicate(true),
		"portrait_id": portrait_id,
		"equipment": equipment.duplicate(),
		"attribute_points": attribute_points,
		"skill_points": skill_points,
		"modifiers": modifiers.duplicate(true),
	}


static func from_dict(d: Dictionary) -> Character:
	var c := Character.new()
	c.id = str(d.get("id", ""))
	c.display_name = str(d.get("display_name", ""))
	c.class_id = str(d.get("class_id", ""))
	c.race_id = str(d.get("race_id", "human"))
	c.level = int(d.get("level", 1))
	c.xp = int(d.get("xp", 0))
	c.hp_max = int(d.get("hp_max", 10))
	c.mp_max = int(d.get("mp_max", 0))
	for a: String in d.get("attributes", {}):
		c.attributes[a] = int(d["attributes"][a])
	for s: String in d.get("skills", {}):
		c.skills[s] = int(d["skills"][s])
	c.row = int(d.get("row", 0))
	c.status = _intify(d.get("status", {}))
	c.portrait_id = str(d.get("portrait_id", ""))
	for slot: String in d.get("equipment", {}):
		c.equipment[slot] = str(d["equipment"][slot])
	c.attribute_points = int(d.get("attribute_points", 0))
	c.skill_points = int(d.get("skill_points", 0))
	c.modifiers = _intify(d.get("modifiers", {}))
	c.hp = int(d.get("hp", c.hp_max))
	c.mp = int(d.get("mp", c.mp_max))
	c.recalculate()
	return c


## JSON liefert Zahlen als float – ganzzahlige Werte (verschachtelt) zurück zu int.
static func _intify(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _intify(v[k])
		return out
	if v is float and is_equal_approx(v, round(v)):
		return int(v)
	return v
