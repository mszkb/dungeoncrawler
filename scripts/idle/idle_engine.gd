class_name IdleEngine
extends RefCounted
## Reine, deterministische Idle-Logik (ohne Nodes, ohne Uhr, ohne Zufall).
##
## Ressourcen, Quellen, Upgrades, Raten, Tick und Offline-Berechnung.
## Zeit kommt immer explizit als Sekunden herein -> vollständig testbar.
## Formeln und Begründung: docs/idle-design.md. Daten: data/idle/*.json.

const DATA_DIR := "res://data/idle/"
const NOTATION_SUFFIXES: Array[String] = ["", "K", "M", "B", "T"]

## Definitionen (aus JSON). ID -> Dictionary.
var resource_defs: Dictionary = {}
var source_defs: Dictionary = {}
var upgrade_defs: Dictionary = {}
## Reihenfolge der IDs wie in den Dateien (für UI-Listen).
var resource_order: Array[String] = []
var source_order: Array[String] = []
var upgrade_order: Array[String] = []
var config: Dictionary = {}

## Zustand
var resources: Dictionary = {}
var rates: Dictionary = {}
var unlocked_sources: Dictionary = {}
var upgrade_levels: Dictionary = {}
## Quelle -> Anzahl abgeschlossener sichtbarer Auto-Runs.
var mastery: Dictionary = {}
## Gesamtertrag seit Spielbeginn (Statistik).
var lifetime: Dictionary = {}
## Prestige-Hook (docs/idle-design.md), aktuell immer 1.0.
var global_mult: float = 1.0


func _init(data: Dictionary = {}) -> void:
	if not data.is_empty():
		setup(data)


## Lädt alle Definitionen aus data/idle/ (oder einem anderen Verzeichnis).
static func load_from_dir(dir: String = DATA_DIR) -> IdleEngine:
	var data := {
		"resources": _read_json(dir.path_join("resources.json")).get("resources", []),
		"sources": _read_json(dir.path_join("sources.json")).get("sources", []),
		"upgrades": _read_json(dir.path_join("upgrades.json")).get("upgrades", []),
		"config": _read_json(dir.path_join("config.json")),
	}
	return IdleEngine.new(data)


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Idle: Datei fehlt: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	push_warning("Idle: ungültiges JSON: %s" % path)
	return {}


## Setzt Definitionen: {"resources": [...], "sources": [...], "upgrades": [...], "config": {}}.
## Setzt den Zustand zurück.
func setup(data: Dictionary) -> void:
	resource_defs.clear()
	source_defs.clear()
	upgrade_defs.clear()
	resource_order.clear()
	source_order.clear()
	upgrade_order.clear()
	for r: Dictionary in data.get("resources", []):
		resource_defs[r["id"]] = r
		resource_order.append(r["id"])
	for s: Dictionary in data.get("sources", []):
		source_defs[s["id"]] = s
		source_order.append(s["id"])
	for u: Dictionary in data.get("upgrades", []):
		upgrade_defs[u["id"]] = u
		upgrade_order.append(u["id"])
	config = data.get("config", {})
	reset()


## Neues Spiel: alle Ressourcen 0, nur "always"-Quellen aktiv.
func reset() -> void:
	resources.clear()
	lifetime.clear()
	for id in resource_order:
		resources[id] = 0.0
		lifetime[id] = 0.0
	unlocked_sources.clear()
	upgrade_levels.clear()
	mastery.clear()
	global_mult = 1.0
	for id in source_order:
		if source_defs[id].get("unlock", {}).get("always", false):
			unlocked_sources[id] = true
	recompute_rates()


func cfg(key: String, default: Variant) -> Variant:
	return config.get(key, default)


# --- Raten ---------------------------------------------------------------------------


## Summe aller Upgrade-Effekte eines Typs (optional gefiltert nach Feld/Wert).
func effect_sum(effect_type: String, field: String = "", match_value: String = "") -> float:
	var total := 0.0
	for uid in upgrade_levels:
		var lvl := int(upgrade_levels[uid])
		if lvl <= 0 or not upgrade_defs.has(uid):
			continue
		for e: Dictionary in upgrade_defs[uid].get("effects", []):
			if e.get("type", "") != effect_type:
				continue
			if not field.is_empty() and str(e.get(field, "")) != match_value:
				continue
			total += float(e.get("value", 0.0)) * lvl
	return total


## Ertragsfaktor einer Quelle durch Meisterschaft.
func mastery_mult(source_id: String) -> float:
	var runs := mini(int(mastery.get(source_id, 0)), int(cfg("mastery_max_runs", 20)))
	return 1.0 + float(cfg("mastery_per_run", 0.05)) * runs


func resource_mult(resource_id: String) -> float:
	return (
		1.0
		+ effect_sum("rate_mult", "resource", resource_id)
		+ effect_sum("rate_mult", "resource", "*")
	)


## Rechnet `rates` neu (nach Upgrade, Freischaltung, Meisterschaft, Laden).
func recompute_rates() -> void:
	var base := {}
	for id in resource_order:
		base[id] = 0.0
	for sid in source_order:
		if not unlocked_sources.get(sid, false):
			continue
		var m := mastery_mult(sid)
		var src_rates: Dictionary = source_defs[sid].get("rates", {})
		for r in src_rates:
			base[r] = float(base.get(r, 0.0)) + float(src_rates[r]) * m
	rates.clear()
	for r in base:
		rates[r] = float(base[r]) * resource_mult(r) * global_mult


# --- Tick ----------------------------------------------------------------------------


## Fortschritt um `seconds` (explizit, keine Uhr). Gibt die Zuwächse zurück.
func tick(seconds: float) -> Dictionary:
	return _apply_rates(seconds, 1.0)


func _apply_rates(seconds: float, factor: float) -> Dictionary:
	var gains := {}
	if seconds <= 0.0:
		return gains
	for r in rates:
		var g := float(rates[r]) * seconds * factor
		if g == 0.0:
			continue
		gains[r] = g
	add_resources(gains)
	return gains


func add_resources(amounts: Dictionary) -> void:
	for r in amounts:
		var v := float(amounts[r])
		resources[r] = float(resources.get(r, 0.0)) + v
		if v > 0.0:
			lifetime[r] = float(lifetime.get(r, 0.0)) + v


# --- Offline -------------------------------------------------------------------------


func offline_cap_seconds() -> int:
	return int(float(cfg("offline_cap_seconds", 28800)) + effect_sum("offline_cap"))


func offline_efficiency() -> float:
	var eff := float(cfg("offline_efficiency", 0.5)) + effect_sum("offline_efficiency")
	return clampf(eff, 0.0, float(cfg("offline_max_efficiency", 0.95)))


## Offline-Bericht für `seconds` Abwesenheit (darf negativ/riesig sein -> Uhr-Schutz).
## `apply` = Ressourcen gutschreiben. Format: docs/interfaces.md (Idle) und
## data/idle/example_report.json.
func compute_offline(seconds: float, apply: bool = true) -> Dictionary:
	var warning := ""
	var raw := seconds
	if raw < 0.0:
		warning = "negative"
		raw = 0.0
	elif raw > float(cfg("suspicious_seconds", 2592000)):
		warning = "too_large"
	var cap := offline_cap_seconds()
	var counted := minf(raw, float(cap))
	var eff := offline_efficiency()
	var gains := {}
	for r in rates:
		var g := float(rates[r]) * counted * eff
		if g != 0.0:
			gains[r] = g
	if apply:
		add_resources(gains)
	var runs := {}
	for sid in source_order:
		if not unlocked_sources.get(sid, false):
			continue
		var run_s := float(source_defs[sid].get("run_seconds", 0))
		if run_s > 0.0:
			runs[sid] = int(floor(counted * eff / run_s))
	var report := {
		"seconds_raw": int(seconds),
		"seconds_counted": int(counted),
		"cap_seconds": cap,
		"capped": raw > float(cap),
		"efficiency": eff,
		"gains": gains,
		"runs": runs,
		"clock_warning": warning,
		"applied": apply,
		"resources_after": resources.duplicate(),
	}
	report["lines"] = report_lines(report)
	return report


## Deutsche Textzeilen für den Willkommen-zurück-Bericht.
func report_lines(report: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	lines.append("Willkommen zurück! Du warst %s weg." % format_duration(report["seconds_raw"]))
	if report.get("clock_warning", "") == "negative":
		lines.append("Hinweis: Die Systemuhr scheint zurückgestellt worden zu sein.")
	elif report.get("clock_warning", "") == "too_large":
		lines.append("Hinweis: Ungewöhnlich lange Abwesenheit – bitte Systemuhr prüfen.")
	if report.get("capped", false):
		lines.append(
			(
				"Dein Lager hat nur %s Vorrat gesammelt (Deckel)."
				% format_duration(report["cap_seconds"])
			)
		)
	lines.append("Effizienz unterwegs: %d %%" % roundi(float(report["efficiency"]) * 100.0))
	var gains: Dictionary = report.get("gains", {})
	if gains.is_empty():
		lines.append("Keine Erträge.")
	for r in resource_order:
		if gains.has(r):
			lines.append("+%s %s" % [format_number(gains[r]), resource_name(r)])
	return lines


# --- Quellen -------------------------------------------------------------------------


func is_source_unlocked(source_id: String) -> bool:
	return unlocked_sources.get(source_id, false)


## Schaltet eine Quelle frei. true, wenn sie neu ist.
func unlock_source(source_id: String) -> bool:
	if not source_defs.has(source_id) or is_source_unlocked(source_id):
		return false
	unlocked_sources[source_id] = true
	recompute_rates()
	return true


## Prüft die Freischaltbedingungen aller Quellen.
## `flag_getter`: func(flag: String) -> Variant, `explored_ratio`: func(map_id) -> float.
## Gibt neu freigeschaltete IDs zurück.
func check_unlocks(flag_getter: Callable, explored_ratio: Callable) -> Array[String]:
	var newly: Array[String] = []
	for sid in source_order:
		if is_source_unlocked(sid):
			continue
		var u: Dictionary = source_defs[sid].get("unlock", {})
		var ok: bool = u.get("always", false)
		if not ok and u.has("flag") and flag_getter.is_valid():
			ok = bool(flag_getter.call(str(u["flag"])))
		if not ok and u.has("explored") and explored_ratio.is_valid():
			var ex: Dictionary = u["explored"]
			ok = float(explored_ratio.call(str(ex.get("map", "")))) >= float(ex.get("ratio", 1.0))
		if ok:
			unlocked_sources[sid] = true
			newly.append(sid)
	if not newly.is_empty():
		recompute_rates()
	return newly


## Quelle, die zu einer Karte gehört ("" wenn keine).
func source_for_map(map_id: String) -> String:
	for sid in source_order:
		if str(source_defs[sid].get("map", "")) == map_id:
			return sid
	return ""


## Vollständiger sichtbarer Auto-Run: Belohnung + Meisterschaft. Gibt die Belohnung zurück.
func complete_run(source_id: String) -> Dictionary:
	if not source_defs.has(source_id):
		return {}
	var reward: Dictionary = source_defs[source_id].get("run_reward", {}).duplicate()
	for r in reward:
		reward[r] = float(reward[r]) * resource_mult(r) * global_mult
	add_resources(reward)
	mastery[source_id] = int(mastery.get(source_id, 0)) + 1
	recompute_rates()
	return reward


# --- Upgrades ------------------------------------------------------------------------


func upgrade_level(upgrade_id: String) -> int:
	return int(upgrade_levels.get(upgrade_id, 0))


func is_upgrade_maxed(upgrade_id: String) -> bool:
	var max_level := int(upgrade_defs.get(upgrade_id, {}).get("max_level", 0))
	return max_level > 0 and upgrade_level(upgrade_id) >= max_level


## Kosten der nächsten Stufe: base * growth^level (abgerundet). {} wenn unbekannt.
func upgrade_cost(upgrade_id: String) -> Dictionary:
	var u: Dictionary = upgrade_defs.get(upgrade_id, {})
	if u.is_empty():
		return {}
	var factor := pow(float(u.get("growth", 1.15)), upgrade_level(upgrade_id))
	var cost := {}
	var base: Dictionary = u.get("cost", {})
	for r in base:
		cost[r] = floorf(float(base[r]) * factor)
	return cost


func can_afford(cost: Dictionary) -> bool:
	for r in cost:
		if float(resources.get(r, 0.0)) < float(cost[r]):
			return false
	return true


func can_buy_upgrade(upgrade_id: String) -> bool:
	return (
		upgrade_defs.has(upgrade_id)
		and not is_upgrade_maxed(upgrade_id)
		and can_afford(upgrade_cost(upgrade_id))
	)


## Kauft die nächste Stufe. true bei Erfolg.
func buy_upgrade(upgrade_id: String) -> bool:
	if not can_buy_upgrade(upgrade_id):
		return false
	var cost := upgrade_cost(upgrade_id)
	for r in cost:
		resources[r] = float(resources.get(r, 0.0)) - float(cost[r])
	upgrade_levels[upgrade_id] = upgrade_level(upgrade_id) + 1
	recompute_rates()
	return true


## Dungeon-Bonus aus Upgrades (Effekt "bonus"), z. B. "attack", "hp_max", "light".
func get_bonus(key: String) -> float:
	return effect_sum("bonus", "key", key)


# --- Anzeige -------------------------------------------------------------------------


func resource_name(resource_id: String) -> String:
	return str(resource_defs.get(resource_id, {}).get("name", resource_id))


## Große Zahlen: 999, 1.23K, 45.6M, 7.89B, 1.00T, danach aa, ab, … zz.
static func format_number(value: float) -> String:
	var v := absf(value)
	var prefix := "-" if value < 0.0 and v >= 1.0 else ""
	if v < 1000.0:
		return prefix + str(int(floor(v)))
	var tier := 0
	var max_tier := NOTATION_SUFFIXES.size() - 1 + 26 * 26
	while v >= 1000.0 and tier < max_tier:
		v /= 1000.0
		tier += 1
	# Rundung kann 1000 ergeben (999.6K -> 1.00M).
	if v >= 999.5 and tier < max_tier:
		v /= 1000.0
		tier += 1
	var digits := 2 if v < 9.995 else (1 if v < 99.95 else 0)
	return prefix + ("%." + str(digits) + "f") % v + _suffix(tier)


@warning_ignore("integer_division")
static func _suffix(tier: int) -> String:
	if tier < NOTATION_SUFFIXES.size():
		return NOTATION_SUFFIXES[tier]
	var i := tier - NOTATION_SUFFIXES.size()
	var a := "abcdefghijklmnopqrstuvwxyz"
	return a[mini(i / 26, 25)] + a[i % 26]


## "3 h 12 min", "45 min", "12 s".
@warning_ignore("integer_division")
static func format_duration(seconds: float) -> String:
	var s := maxi(0, int(seconds))
	var d := s / 86400
	var h := (s % 86400) / 3600
	var m := (s % 3600) / 60
	if d > 0:
		return "%d d %d h" % [d, h]
	if h > 0:
		return "%d h %d min" % [h, m]
	if m > 0:
		return "%d min" % m
	return "%d s" % s


# --- Savegame ------------------------------------------------------------------------


func to_dict() -> Dictionary:
	return {
		"resources": resources.duplicate(),
		"lifetime": lifetime.duplicate(),
		"unlocked": unlocked_sources.keys(),
		"upgrades": upgrade_levels.duplicate(),
		"mastery": mastery.duplicate(),
		"global_mult": global_mult,
	}


func from_dict(d: Dictionary) -> void:
	reset()
	var res: Dictionary = d.get("resources", {})
	for r in res:
		resources[r] = float(res[r])
	var lt: Dictionary = d.get("lifetime", {})
	for r in lt:
		lifetime[r] = float(lt[r])
	for sid in d.get("unlocked", []):
		if source_defs.has(sid):
			unlocked_sources[sid] = true
	var ups: Dictionary = d.get("upgrades", {})
	for uid in ups:
		if upgrade_defs.has(uid):
			upgrade_levels[uid] = int(ups[uid])
	var ms: Dictionary = d.get("mastery", {})
	for sid in ms:
		mastery[sid] = int(ms[sid])
	global_mult = float(d.get("global_mult", 1.0))
	recompute_rates()
