class_name CombatUnit
extends RefCounted
## Einheitlicher Kampfteilnehmer (Party-Charakter oder Monster).
##
## Für Party-Mitglieder ist `source` der echte Charakter (Vertrag `Character`
## bzw. `CombatMockCharacter`): HP, MP und `status` werden direkt dort gelesen
## und geschrieben – der Charakter bleibt die Wahrheit. Monster halten ihre
## Werte selbst. Die Klasse ist duck-typing-kompatibel zum Charakter-Vertrag
## (hp, hp_max, mp, status, take_damage, heal, get_stat, is_alive …), damit
## `Spells.cast(caster, id, targets, "combat")` Monster und Charaktere gleich
## behandeln kann.

enum Side { PARTY, ENEMY }

var id: String = ""
var display_name: String = ""
var side: int = Side.PARTY
## Gegnergruppe (pro Monster-Typ einer Begegnung), bei der Party "party".
var group: String = "party"
var row: int = 0
## Party: Charakter-Objekt. Monster: null.
var source: Object = null
## Monster: Rohdaten aus data/monsters (inkl. Skalierung/Phasen).
var data: Dictionary = {}
var level: int = 1
var defending: bool = false
## Boss: Index der aktiven Phase (-1 = Grundform).
var phase: int = -1
## Zuletzt angewendeter Schaden vor dem HP-Abschneiden (für Schadenszahlen).
var last_damage: int = 0
## Zusatzboni auf abgeleitete Werte (z. B. Idle-Upgrades: attack, defense, magic).
var bonus: Dictionary = {}

var hp: int:
	get:
		return int(source.hp) if source != null else _hp
	set(value):
		if source != null:
			source.hp = value
		else:
			_hp = value
var hp_max: int:
	get:
		return int(source.hp_max) if source != null else _hp_max
	set(value):
		if source != null:
			source.hp_max = value
		else:
			_hp_max = value
var mp: int:
	get:
		return int(source.mp) if source != null else _mp
	set(value):
		if source != null:
			source.mp = value
		else:
			_mp = value
var mp_max: int:
	get:
		return int(source.mp_max) if source != null else _mp_max
var status: Dictionary:
	get:
		return source.status if source != null else _status
var class_id: String:
	get:
		return str(source.class_id) if source != null else "monster"
var attributes: Dictionary:
	get:
		return source.attributes if source != null else {}
## Für Spells (SpellEffects.prop): Status-Immunitäten und Tags. `resist` wird
## bewusst NICHT angeboten – Resistenzen wendet take_damage() an (sonst doppelt).
var immune: Array:
	get:
		return _immune_list()
var tags: Array:
	get:
		return data.get("tags", []) if source == null else []

var _hp: int = 1
var _hp_max: int = 1
var _mp: int = 0
var _mp_max: int = 0
var _status: Dictionary = {}
var _stats: Dictionary = {}


static func from_character(character: Object) -> CombatUnit:
	var u := CombatUnit.new()
	u.source = character
	u.side = Side.PARTY
	u.id = str(character.id)
	u.display_name = str(character.display_name)
	u.row = int(character.row) if "row" in character else 0
	u.level = int(character.level) if "level" in character else 1
	if character.get("status") == null:
		character.status = {}
	return u


## Monster aus Daten; `scale` skaliert HP/Angriff/Verteidigung/XP (Level-Skalierung).
static func from_monster(
	monster: Dictionary, uid: String, p_group: String, scale: float = 1.0
) -> CombatUnit:
	var u := CombatUnit.new()
	u.side = Side.ENEMY
	u.id = uid
	u.group = p_group
	u.data = monster.duplicate(true)
	u.display_name = str(monster.get("name", monster.get("id", "?")))
	u.row = int(monster.get("row", 0))
	u.level = int(monster.get("level", 1))
	u._hp_max = maxi(1, roundi(float(monster.get("hp", 10)) * scale))
	u._hp = u._hp_max
	u._mp_max = int(monster.get("mp", 0))
	u._mp = u._mp_max
	u._stats = {
		"attack": maxi(1, roundi(float(monster.get("attack", 4)) * scale)),
		"defense": maxi(0, roundi(float(monster.get("defense", 0)) * scale)),
		"speed": int(monster.get("speed", 8)),
		"magic": roundi(float(monster.get("magic", 0)) * scale),
		"range": 1 if str(monster.get("ai", "")) == "ranged" else 0,
	}
	u.data["xp"] = roundi(float(monster.get("xp", 0)) * scale)
	return u


func is_party() -> bool:
	return side == Side.PARTY


func is_alive() -> bool:
	return hp > 0 and not status.has("dead")


## Lebendig und nicht durch Schlaf/Lähmung/… handlungsunfähig.
func can_act() -> bool:
	return is_alive() and not CombatStatus.is_incapacitated(self)


## Echter Character (Bereich Klassen & Party) statt Mock: der rechnet Status-
## Boni, Resistenzen und Waffen selbst.
func is_real_character() -> bool:
	return source != null and source.has_method("can_attack_from_row")


## Reichweite des Standardangriffs: "melee", "reach" (aus Reihe 2 auf Reihe 1)
## oder "ranged" (alle Reihen).
func reach() -> String:
	if source != null:
		if source.has_method("attack_range"):
			return str(source.attack_range())
		return "ranged" if base_stat("range") > 0 else "melee"
	if str(data.get("ai", "")) == "ranged" or str(data.get("range", "")) == "ranged":
		return "ranged"
	return str(data.get("range", "melee"))


## Schadensart des Standardangriffs.
func damage_type() -> String:
	if source != null and source.has_method("get_damage_type"):
		return str(source.get_damage_type())
	return str(data.get("attack_type", "physical"))


## Grundschaden eines Standardangriffs (vor Verteidigung).
## Echter Charakter: Waffenschaden + Angriff; sonst Angriff ×0.8–1.2.
func roll_base_damage(rng: RandomNumberGenerator) -> int:
	var atk := get_stat("attack")
	if source != null and source.has_method("get_damage_range"):
		var dr: Vector2i = source.get_damage_range()
		return rng.randi_range(dr.x, maxi(dr.x, dr.y)) + maxi(0, atk)
	return rng.randi_range(ceili(atk * 0.8), ceili(atk * 1.2))


## Ausweichen in Prozentpunkten (echte Charaktere: evasion, Monster: Daten).
func evasion() -> int:
	if is_real_character():
		return get_stat("evasion")
	return int(data.get("evasion", 0))


func _immune_list() -> Array:
	var out: Array = []
	for sid in CombatStatus.defs():
		if is_immune(str(sid)):
			out.append(sid)
	return out


func has_tag(tag: String) -> bool:
	return tag in data.get("tags", [])


## Grundwert ohne Statusmodifikatoren.
func base_stat(stat_name: String) -> int:
	if source == null:
		return int(_stats.get(stat_name, 0))
	if source.has_method("get_stat"):
		return int(source.get_stat(stat_name))
	var a: Dictionary = attributes
	match stat_name:
		"attack":
			return int(a.get("str", 10)) + level
		"defense":
			return int(a.get("con", 10)) / 2
		"speed":
			return int(a.get("dex", 10))
		"magic":
			return maxi(int(a.get("int", 10)), int(a.get("wis", 10)))
	return 0


## Abgeleiteter Wert inkl. Statuseffekte (Eile/Verlangsamung, Schutz).
func get_stat(stat_name: String) -> int:
	var v := base_stat(stat_name) + int(bonus.get(stat_name, 0))
	if is_real_character():
		return v  # Character rechnet Statuseffekte (status_stats) selbst ein
	match stat_name:
		"speed":
			return roundi(v * CombatStatus.speed_mult(self))
		"defense":
			return v + CombatStatus.defense_bonus(self)
	return v


## Schadensmultiplikator für eine Schadensart (0 = immun, 2 = verwundbar).
func resist_mult(damage_type: String) -> float:
	if source != null:
		if source.has_method("get_stat"):
			var pct := int(source.get_stat("resist_" + damage_type))
			return clampf(1.0 - pct / 100.0, 0.0, 3.0)
		return 1.0
	var resist: Dictionary = data.get("resist", {})
	if resist.has(damage_type):
		return float(resist[damage_type])
	if has_tag("undead"):
		if damage_type == "holy":
			return 2.0
		if damage_type == "poison":
			return 0.0
	return 1.0


func is_immune(effect_id: String) -> bool:
	if effect_id in ["dead", "unconscious"]:
		return false
	if source != null:
		return source.has_method("get_stat") and int(source.get_stat("immune_" + effect_id)) > 0
	if effect_id in data.get("immune", []):
		return true
	if has_tag("undead") and effect_id in ["poison", "sleep", "fear"]:
		return true
	if has_tag("boss") and effect_id in ["sleep", "paralyze", "stun"]:
		return true
	return false


## Schaden nach Resistenz und Verteidigen. Gibt den tatsächlichen HP-Verlust zurück.
## Bei 0 HP: Monster tot; Party bewusstlos bzw. tot bei hohem Überschuss.
func take_damage(amount: int, damage_type: String = "physical") -> int:
	last_damage = 0
	if amount <= 0:
		return 0
	if is_party() and Game.get_flag("debug_god", false):  # Debug-Cheat (#71)
		return 0
	if not is_alive():
		if is_party() and status.has("unconscious"):
			_set_dead()
		return 0
	# Echte Charaktere wenden resist_<typ> in take_damage selbst an.
	var mult := 1.0 if is_real_character() else resist_mult(damage_type)
	var final := roundi(amount * mult)
	if defending:
		final = final / 2
	last_damage = maxi(final, 0)
	if final <= 0:
		return 0
	var before := hp
	if source != null and source.has_method("take_damage"):
		source.take_damage(final, damage_type)
	else:
		hp = maxi(0, hp - final)
	var dealt := before - hp
	if hp <= 0:
		_on_zero_hp(final - dealt)
	elif status.has("sleep") and CombatStatus.def("sleep").get("wake_on_damage", false):
		status.erase("sleep")
	return dealt


## Sofort besiegt, ohne Resistenz und Verteidigung (Debug: Kampf gewinnen).
func defeat() -> void:
	if is_alive():
		_on_zero_hp(0)


func heal(amount: int) -> int:
	if amount <= 0 or status.has("dead"):
		return 0
	var before := hp
	if hp <= 0:
		# Bewusstlose: Character.heal() heilt nur Lebende → direkt setzen.
		hp = mini(hp_max, amount)
	elif source != null and source.has_method("heal"):
		source.heal(amount)
	else:
		hp = mini(hp_max, hp + amount)
	if hp > 0:
		status.erase("unconscious")
	return hp - before


## Tote zurückholen (Kleriker-Zauber, Tempel).
func revive(revive_hp: int = 1) -> bool:
	if is_alive():
		return false
	status.erase("dead")
	status.erase("unconscious")
	hp = clampi(revive_hp, 1, hp_max)
	return true


func spend_mp(amount: int) -> bool:
	if mp < amount:
		return false
	mp -= amount
	return true


func hp_ratio() -> float:
	return float(hp) / maxf(1.0, float(hp_max))


func _on_zero_hp(overkill: int) -> void:
	hp = 0
	if not is_party():
		_set_dead()
	elif status.has("unconscious") or overkill >= hp_max / 2:
		_set_dead()
	else:
		for k in status.keys():
			if k != "poison":
				status.erase(k)
		status["unconscious"] = {"turns": -1, "power": 0, "source": "combat"}


func _set_dead() -> void:
	status.clear()
	status["dead"] = {"turns": -1, "power": 0, "source": "combat"}
	hp = 0


## Boss-Phasen: Felder der Phase überschreiben die Grunddaten.
func apply_phase(index: int, phase_data: Dictionary) -> void:
	phase = index
	for k in phase_data:
		if k in ["attack", "defense", "speed", "magic"]:
			_stats[k] = int(phase_data[k])
		elif k not in ["hp_below", "text"]:
			data[k] = phase_data[k]


func to_summary() -> Dictionary:
	return {
		"id": id,
		"name": display_name,
		"side": side,
		"group": group,
		"row": row,
		"hp": hp,
		"hp_max": hp_max,
		"sprite": str(data.get("sprite", "")),
		"tint": str(data.get("tint", "")),
	}
