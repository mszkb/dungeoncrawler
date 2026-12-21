extends GutTest
## Kampfmodifikatoren durch Wetter und Tageszeit (#78): neutral ohne Tags, Wirkung je
## Regel, gleich für Party und Gegner, Kombinationen, Balancing-Grenzen, Anzeige.

const ALL_TAGS := [
	"weather:clear",
	"weather:wind",
	"weather:rain",
	"weather:snow",
	"time:dawn",
	"time:day",
	"time:dusk",
	"time:night",
]


func after_each() -> void:
	CombatModifiers.clear()


func _unit(id: String, reach := "melee") -> CombatUnit:
	var u := CombatUnit.new()
	u.id = id
	u.display_name = id
	u.data = {"ai": "ranged" if reach == "ranged" else "melee", "speed": 5}
	u.set("_hp_max", 50)
	u.set("_hp", 50)
	return u


func test_neutral_without_tags() -> void:
	CombatModifiers.clear()
	assert_eq(CombatModifiers.damage_mult("fire", "spell"), 1.0)
	assert_eq(CombatModifiers.hit_add("ranged"), 0)
	assert_eq(CombatModifiers.initiative_add(), 0)
	assert_eq(CombatModifiers.summary_text(), "")


func test_clear_weather_by_day_is_almost_neutral() -> void:
	CombatModifiers.begin(PackedStringArray(["weather:clear", "time:day"]))
	assert_eq(CombatModifiers.damage_mult("fire", "spell"), 1.0)
	assert_eq(CombatModifiers.hit_add("melee"), 0)
	assert_eq(CombatModifiers.initiative_add(), 0)


func test_rain() -> void:
	CombatModifiers.begin(PackedStringArray(["weather:rain", "time:day"]))
	assert_almost_eq(CombatModifiers.damage_mult("fire", "spell"), 0.75, 0.001)
	assert_almost_eq(CombatModifiers.damage_mult("lightning", "spell"), 1.25, 0.001)
	assert_eq(CombatModifiers.damage_mult("physical", "melee"), 1.0)
	assert_eq(CombatModifiers.hit_add("ranged"), -5)
	assert_eq(CombatModifiers.hit_add("melee"), 0)


func test_wind_hurts_ranged_only() -> void:
	CombatModifiers.begin(PackedStringArray(["weather:wind"]))
	assert_eq(CombatModifiers.hit_add("ranged"), -15)
	assert_eq(CombatModifiers.hit_add("melee"), 0)
	assert_eq(CombatModifiers.hit_add("reach"), 0)


func test_snow_and_night_combine() -> void:
	CombatModifiers.begin(PackedStringArray(["weather:snow", "time:night"]))
	assert_almost_eq(CombatModifiers.damage_mult("ice", "spell"), 1.25, 0.001)
	assert_almost_eq(CombatModifiers.damage_mult("fire", "spell"), 0.85, 0.001)
	assert_eq(CombatModifiers.initiative_add(), -2)
	assert_eq(CombatModifiers.hit_add("melee"), -5, "Nacht gilt für alle Angriffe")
	assert_string_contains(CombatModifiers.conditions_text(), "Schnee")
	assert_string_contains(CombatModifiers.conditions_text(), "Nacht")
	assert_string_contains(CombatModifiers.summary_text(), "Eis +25 %")
	var lines := CombatModifiers.summary_lines()
	assert_eq(lines.size(), 2, "eine Zeile je Bedingung")
	assert_true(lines[0].begins_with("Schnee: "))
	assert_true(lines[1].begins_with("Nacht: "))


func test_same_for_both_sides() -> void:
	# Ein Fernkämpfer der Party und ein Fernkampf-Gegner verlieren gleich viel Trefferchance
	var archer := _unit("archer", "ranged")
	var bandit := _unit("bandit_archer", "ranged")
	var target := _unit("dummy")
	var base_a := CombatRules.hit_chance(archer, target)
	var base_b := CombatRules.hit_chance(bandit, target)
	CombatModifiers.begin(PackedStringArray(["weather:wind"]))
	assert_eq(CombatRules.hit_chance(archer, target), base_a - 15)
	assert_eq(CombatRules.hit_chance(bandit, target), base_b - 15)


func test_spell_damage_changes_with_rain() -> void:
	var caster := _unit("mage")
	var effect := {"damage": [10, 10], "element": "fire"}
	var rng := RandomNumberGenerator.new()
	var t1 := _unit("t1")
	rng.seed = 1
	var dry: int = CombatRules.apply_effect(effect, caster, [t1], rng)[0]["amount"]
	CombatModifiers.begin(PackedStringArray(["weather:rain"]))
	var t2 := _unit("t2")
	rng.seed = 1
	var wet: int = CombatRules.apply_effect(effect, caster, [t2], rng)[0]["amount"]
	assert_lt(wet, dry, "Feuer im Regen schwächer")
	assert_almost_eq(float(wet), dry * 0.75, 1.0)


func test_balance_bounds() -> void:
	# Jede Regel klein, jede Kombination aus einem Wetter und einer Tageszeit begrenzt
	for r: Dictionary in CombatModifiers.data()["rules"]:
		var e: Dictionary = r["effect"]
		if e.has("damage_mult"):
			assert_between(float(e["damage_mult"]), 0.7, 1.3, str(r))
		if e.has("hit_add"):
			assert_between(int(e["hit_add"]), -20, 10, str(r))
		if e.has("initiative_add"):
			assert_between(int(e["initiative_add"]), -3, 3, str(r))
	for w in ALL_TAGS.slice(0, 4):
		for t in ALL_TAGS.slice(4):
			CombatModifiers.begin(PackedStringArray([w, t]))
			for el: String in CombatRules.DAMAGE_TYPES:
				assert_between(
					CombatModifiers.damage_mult(el, "spell"), 0.6, 1.5, "%s %s %s" % [w, t, el]
				)
			assert_between(CombatModifiers.hit_add("ranged"), -25, 0, "%s %s" % [w, t])


func test_combat_start_uses_world_tags() -> void:
	World.set_weather("rain", 500)
	CombatModifiers.begin(World.tags())
	assert_true(CombatModifiers.active_tags.has("weather:" + World.weather()))
	assert_true(CombatModifiers.active_tags.has("time:" + World.phase()))
