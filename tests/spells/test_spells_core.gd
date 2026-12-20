extends GutTest

const MockCharacter := preload("res://tests/spells/mocks/mock_character.gd")


func before_each() -> void:
	Spells.reset()
	Spells.feedback_enabled = false
	Spells.rng.seed = 1234
	Game.reset()


func after_each() -> void:
	Spells.reset()


func _monster(hp := 30, defense := 0) -> Dictionary:
	return {"id": "rat", "name": "Ratte", "hp": hp, "hp_max": hp, "defense": defense, "status": {}}


func test_known_spells_by_class_and_level() -> void:
	var mage := MockCharacter.make("anna", "mage", 1)
	var known := Spells.known_spells(mage)
	assert_has(known, "fire_dart")
	assert_has(known, "magic_missile")
	assert_does_not_have(known, "fireball")
	assert_does_not_have(known, "heal")
	mage.level = 3
	assert_has(Spells.known_spells(mage), "fireball")
	var cleric := MockCharacter.make("bert", "cleric", 1)
	assert_has(Spells.known_spells(cleric), "heal")
	assert_does_not_have(Spells.known_spells(cleric), "fire_dart")


func test_max_spell_level_default_progression() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	assert_eq(Spells.max_spell_level(c), 1)
	c.level = 5
	assert_eq(Spells.max_spell_level(c), 3)
	c.level = 7
	assert_eq(Spells.max_spell_level(c), 4)


func test_learn_scroll_spell() -> void:
	var c := MockCharacter.make("a", "mage", 5)
	assert_false(Spells.knows(c, "mark"), "Schriftrollen-Zauber nicht automatisch")
	assert_true(Spells.learn_spell(c, "mark"))
	assert_true(Spells.knows(c, "mark"))
	assert_false(Spells.learn_spell(c, "mark"), "doppelt lernen")
	assert_false(Spells.learn_spell(c, "recall"), "Stufe zu hoch")
	assert_false(Spells.learn_spell(c, "heal"), "falsche Klasse")


func test_can_cast_checks() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	assert_true(Spells.can_cast(c, "fire_dart", "combat"))
	assert_eq(Spells.cast_check(c, "fire_dart", "explore"), "wrong_context")
	c.mp = 1
	assert_eq(Spells.cast_check(c, "fire_dart", "combat"), "no_mp")
	c.mp = 20
	c.status["silence"] = {"turns": 2, "power": 0, "source": "x"}
	assert_eq(Spells.cast_check(c, "fire_dart", "combat"), "silence")
	c.status.clear()
	c.hp = 0
	assert_eq(Spells.cast_check(c, "fire_dart", "combat"), "dead")
	assert_eq(Spells.cast_check(c, "nope", "combat"), "unknown_spell")


func test_cast_damage_spends_mp_and_reports() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	var m := _monster()
	watch_signals(Events)
	var r := Spells.cast(c, "fire_dart", [m], "combat")
	assert_true(r["ok"])
	assert_eq(c.mp, 17)
	assert_eq(r["mp_cost"], 3)
	assert_eq(r["targets"].size(), 1)
	var dmg: int = r["targets"][0]["damage"]
	assert_between(dmg, 6, 10)
	assert_eq(m["hp"], 30 - dmg)
	assert_string_contains(r["log"], "Feuerpfeil")
	assert_signal_emitted(Events, "spell_cast")
	assert_signal_emitted(Events, "message_logged")


func test_failed_cast_costs_nothing() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	c.mp = 0
	var m := _monster()
	var r := Spells.cast(c, "fire_dart", [m], "combat")
	assert_false(r["ok"])
	assert_eq(r["reason"], "no_mp")
	assert_eq(m["hp"], 30)


func test_armor_reduces_but_arcane_ignores() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	var armored := _monster(100, 10)
	var r1 := Spells.cast(c, "magic_missile", [armored], "combat")
	assert_between(r1["targets"][0]["damage"], 4, 6, "Arkan ignoriert Rüstung")
	var r2 := Spells.cast(c, "fire_dart", [armored], "combat")
	assert_between(r2["targets"][0]["damage"], 1, 5, "Feuer wird durch Rüstung gemindert")


func test_resistance_and_undead_bonus() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	var imp := _monster()
	imp["resist"] = {"fire": 0.0}
	var r := Spells.cast(c, "fire_dart", [imp], "combat")
	assert_eq(r["targets"][0]["damage"], 0)
	var cleric := MockCharacter.make("b", "cleric", 3)
	var zombie := _monster(100)
	zombie["tags"] = ["undead"]
	var r2 := Spells.cast(cleric, "holy_smite", [zombie], "combat")
	assert_gte(r2["targets"][0]["damage"], 14)


func test_group_damage_and_kill() -> void:
	var c := MockCharacter.make("a", "mage", 3)
	var a := _monster(3)
	var b := _monster(50)
	var r := Spells.cast(c, "fireball", [a, b], "combat")
	assert_eq(r["targets"].size(), 2)
	assert_true(r["targets"][0]["killed"])
	assert_eq(a["hp"], 0)
	assert_lt(b["hp"], 50)


func test_chain_lightning_falloff() -> void:
	var c := MockCharacter.make("a", "mage", 5)
	var targets := [_monster(200), _monster(200), _monster(200)]
	var r := Spells.cast(c, "chain_lightning", targets, "combat")
	assert_eq(r["targets"].size(), 3)
	assert_true(r["ok"])


func test_status_effect_schema() -> void:
	var c := MockCharacter.make("a", "mage", 3)
	Spells.rng.seed = 1
	var m := _monster()
	Spells.cast(c, "sleep", [m], "combat")
	for i in 10:
		if m["status"].has("sleep"):
			break
		c.mp = 20
		Spells.cast(c, "sleep", [m], "combat")
	assert_true(m["status"].has("sleep"))
	var st: Dictionary = m["status"]["sleep"]
	assert_eq(st["turns"], 3)
	assert_eq(st["source"], "sleep")
	assert_true(st.has("power"))


func test_immune_status() -> void:
	var c := MockCharacter.make("a", "mage", 3)
	var m := _monster()
	m["immune"] = ["sleep"]
	var r := Spells.cast(c, "sleep", [m], "combat")
	assert_false(m["status"].has("sleep"))
	assert_has(r["targets"][0]["resisted"], "sleep")


func test_heal_cure_revive() -> void:
	var cleric := MockCharacter.make("b", "cleric", 7)
	var ally := MockCharacter.make("c", "warrior", 1)
	ally.hp = 5
	var r := Spells.cast(cleric, "heal", [ally], "explore")
	assert_true(r["ok"])
	assert_gt(ally.hp, 5)
	ally.status["poison"] = {"turns": 3, "power": 2, "source": "rat"}
	Spells.cast(cleric, "cure_poison", [ally], "combat")
	assert_false(ally.status.has("poison"))
	ally.status["sleep"] = {"turns": 3, "power": 0, "source": "x"}
	ally.status["blind"] = {"turns": 3, "power": 0, "source": "x"}
	ally.status["shield"] = {"turns": 3, "power": 3, "source": "x"}
	Spells.cast(cleric, "purify", [ally], "combat")
	assert_eq(ally.status.keys(), ["shield"], "nur negative Effekte entfernt")
	ally.hp = 0
	assert_false(Spells.knows(cleric, "revive"), "Wiederbeleben über Lehrer")
	Spells.learn_spell(cleric, "revive")
	cleric.mp = 20
	var r2 := Spells.cast(cleric, "revive", [ally], "combat")
	assert_true(r2["targets"][0]["revived"])
	assert_eq(ally.hp, 5)


func test_buff_party_without_party_autoload_uses_caster() -> void:
	var cleric := MockCharacter.make("b", "cleric", 1)
	var r := Spells.cast(cleric, "bless", [], "explore")
	assert_true(r["ok"])
	assert_true(cleric.status.has("bless"))
	assert_eq(cleric.status["bless"]["power"], 2)


func test_explicit_party_targets() -> void:
	var cleric := MockCharacter.make("b", "cleric", 5)
	var a := MockCharacter.make("x", "warrior", 1)
	var b := MockCharacter.make("y", "rogue", 1)
	Spells.cast(cleric, "barrier", [a, b], "combat")
	assert_true(a.status.has("shield"))
	assert_true(b.status.has("shield"))


func test_regenerate_mana() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	c.mp = 0
	var gained := Spells.regenerate(c, Spells.FULL_REGEN_SECONDS / 2.0)
	assert_eq(gained, 10)
	assert_eq(c.mp, 10)
	assert_eq(Spells.regenerate(c, 10000.0), 10, "gedeckelt bei mp_max")
	assert_eq(c.mp, 20)


func test_regenerate_accumulates_fractions() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	c.mp = 0
	var total := 0
	for i in 90:  # 90 x 1 s = 2 MP bei 20 MP / 900 s
		total += Spells.regenerate(c, 1.0)
	assert_eq(total, 2)


func test_regenerate_bonus_and_dead() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	c.attributes["int"] = 20
	assert_almost_eq(Spells.regen_rate(c), 20.0 / 900.0 * 1.25, 0.0001)
	c.hp = 0
	c.mp = 0
	assert_eq(Spells.regenerate(c, 1000.0), 0)


func test_restore_mp() -> void:
	var c := MockCharacter.make("a", "mage", 1)
	c.mp = 15
	assert_eq(Spells.restore_mp(c, 10), 5)
	assert_eq(c.mp, 20)


func test_save_roundtrip() -> void:
	var c := MockCharacter.make("a", "mage", 5)
	Spells.learn_spell(c, "mark")
	var data := Spells.save_data()
	Spells.reset()
	assert_false(Spells.knows(c, "mark"))
	Spells.load_data(JSON.parse_string(JSON.stringify(data)))
	assert_true(Spells.knows(c, "mark"))
