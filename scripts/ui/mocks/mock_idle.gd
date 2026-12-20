class_name UiMockIdle
extends RefCounted
## Mock des Idle-Autoloads (docs/interfaces.md: resources, rates, tick,
## compute_offline), plus `get_upgrades()` / `buy_upgrade(id)` für den Basis-Screen.

const NAMES := {"gold": "Gold", "xp": "Erfahrung", "wood": "Holz", "ore": "Erz"}

var resources: Dictionary = {"gold": 120.0, "xp": 40.0, "wood": 12.0, "ore": 3.0}
var rates: Dictionary = {"gold": 0.5, "xp": 0.2, "wood": 0.1, "ore": 0.02}
var upgrades: Array = [
	{
		"id": "mine",
		"name": "Erzmine",
		"level": 1,
		"max_level": 10,
		"cost": {"gold": 50.0, "wood": 10.0},
		"description": "+0,02 Erz/s je Stufe",
		"rate": {"ore": 0.02},
	},
	{
		"id": "lumber",
		"name": "Holzfäller",
		"level": 2,
		"max_level": 10,
		"cost": {"gold": 30.0},
		"description": "+0,1 Holz/s je Stufe",
		"rate": {"wood": 0.1},
	},
	{
		"id": "training",
		"name": "Übungsplatz",
		"level": 0,
		"max_level": 5,
		"cost": {"gold": 200.0, "ore": 5.0},
		"description": "+0,2 Erfahrung/s je Stufe",
		"rate": {"xp": 0.2},
	},
]


func tick(seconds: float) -> void:
	for res in rates:
		resources[res] = float(resources.get(res, 0.0)) + float(rates[res]) * seconds


func compute_offline(seconds: int) -> Dictionary:
	var gains := {}
	for res in rates:
		gains[res] = float(rates[res]) * seconds
	return {"seconds": seconds, "gains": gains, "events": ["Die Mine hat neue Adern freigelegt."]}


func display_name(res_id: String) -> String:
	return NAMES.get(res_id, res_id.capitalize())


func get_upgrades() -> Array:
	return upgrades


func can_buy(upgrade_id: String) -> bool:
	var u := _find(upgrade_id)
	if u.is_empty() or int(u.level) >= int(u.max_level):
		return false
	for res in u.cost:
		if float(resources.get(res, 0.0)) < float(u.cost[res]):
			return false
	return true


func buy_upgrade(upgrade_id: String) -> bool:
	if not can_buy(upgrade_id):
		return false
	var u := _find(upgrade_id)
	for res in u.cost:
		resources[res] = float(resources[res]) - float(u.cost[res])
		u.cost[res] = roundf(float(u.cost[res]) * 1.5)
	u.level = int(u.level) + 1
	for res in u.get("rate", {}):
		rates[res] = float(rates.get(res, 0.0)) + float(u.rate[res])
	return true


func _find(upgrade_id: String) -> Dictionary:
	for u: Dictionary in upgrades:
		if u.id == upgrade_id:
			return u
	return {}
