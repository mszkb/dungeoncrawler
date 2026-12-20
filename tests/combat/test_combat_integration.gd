extends GutTest
## Kampf gegen die echten Bereiche: Character/Party/Inventory (Klassen & Party),
## Spells, Fähigkeiten aus data/classes/skills.json, Story-Flags (Dialoge).

const H := preload("res://tests/combat/combat_test_helpers.gd")


func before_each() -> void:
	Game.reset()
	Party.reset()
	Combat.reset()
	Combat.auto_without_ui = false
	Game.mode = Game.Mode.EXPLORE


func after_each() -> void:
	if Combat.in_combat():
		Combat.engine.state = CombatEngine.State.FLED
		Combat.finish()
	Combat.reset()
	Combat.auto_without_ui = true
	Party.reset()
	Game.reset()


func _real(char_name: String, class_id: String, row := 0) -> Character:
	return CharacterGenerator.create(char_name, class_id, "human", {}, row)


func _engine_with(heroes: Array, enemies: Array, seed_value := 1) -> CombatEngine:
	var e := H.engine(heroes, enemies, seed_value)
	e.spells = Spells
	return e


func test_real_character_unit_uses_weapon_and_stats() -> void:
	var w := _real("Brann", "warrior")
	var u := CombatUnit.from_character(w)
	assert_true(u.is_real_character())
	assert_eq(u.reach(), w.attack_range())
	assert_eq(u.get_stat("hit"), w.get_stat("hit"))
	var rng := RandomNumberGenerator.new()
	var dr := w.get_damage_range()
	for i in 20:
		var d := u.roll_base_damage(rng)
		assert_between(
			d, dr.x + maxi(0, w.get_stat("attack")), dr.y + maxi(0, w.get_stat("attack"))
		)


func test_resistance_not_applied_twice_for_real_characters() -> void:
	var w := _real("Brann", "warrior")
	w.add_modifier("test", {"resist_fire": 50})
	w.hp_max = 100
	w.hp = 100
	var u := CombatUnit.from_character(w)
	assert_eq(u.take_damage(20, "fire"), 10, "nur Character.take_damage halbiert")


func test_unconscious_real_character_can_be_healed() -> void:
	var w := _real("Brann", "warrior")
	var u := CombatUnit.from_character(w)
	u.take_damage(w.hp + 1)
	assert_true(w.status.has("unconscious"))
	assert_gt(u.heal(5), 0)
	assert_false(w.status.has("unconscious"))


func test_party_awards_rewards_not_combat() -> void:
	var w := _real("Brann", "warrior")
	Party.add_member(w)
	assert_true(Combat.party_awards_rewards())
	Combat.start_encounter({"group": "cellar_rats", "source": "map", "entity_id": "x"})
	for en in Combat.engine.enemies:
		en.take_damage(9999)
	Combat.engine.set_command(w.id, {"action": "defend"})
	var xp_before := w.xp
	Combat.resolve_round()
	assert_false(Combat.in_combat())
	var gained := w.xp - xp_before
	assert_gt(gained, 0)
	var total := 0
	for en in CombatData.build_enemies({"group": "cellar_rats"}, RandomNumberGenerator.new()):
		total = maxi(total, int(en.data["xp"]))
	assert_lte(gained, 5 * total, "XP nur einmal (durch Party) vergeben")


func test_real_items_in_combat() -> void:
	var w := _real("Brann", "warrior")
	w.hp = 3
	var inv := Inventory.new()
	inv.add_item("potion_minor_heal", 1)
	var e := _engine_with([w], [H.enemy(H.monster("rat", 500, 0, 0, 0))])
	e.inventory = inv
	e.begin()
	var items := e.usable_items()
	assert_eq(items.size(), 1)
	assert_true(
		e.set_command(w.id, {"action": "item", "item": "potion_minor_heal", "target": w.id})
	)
	e.resolve_round()
	assert_eq(w.hp, mini(w.hp_max, 23), "Heiltrank +20 HP (flach)")
	assert_eq(inv.count("potion_minor_heal"), 0)


func test_spells_service_cast_in_combat() -> void:
	var cleric := _real("Oswin", "cleric", 1)
	var w := _real("Brann", "warrior")
	w.hp = 2
	var e := _engine_with([w, cleric], [H.enemy(H.monster("rat", 500, 0, 0, 0))])
	e.begin()
	assert_true("heal" in e.spell_ids(e.get_unit(cleric.id)))
	assert_true(e.set_command(w.id, {"action": "defend"}))
	assert_true(e.set_command(cleric.id, {"action": "spell", "spell": "heal", "target": w.id}))
	var mp := cleric.mp
	var events := e.resolve_round()
	assert_gt(w.hp, 2)
	assert_lt(cleric.mp, mp)
	var logged := false
	for ev in events:
		logged = logged or ev.get("logged", false)
	assert_true(logged, "Spells loggt selbst → kein doppeltes Log")


func test_quiet_simulation_cast_does_not_log() -> void:
	var lines: Array = []
	var cb := func(t: String, _c: String) -> void: lines.append(t)
	Events.message_logged.connect(cb)
	var party := CharacterGenerator.build_preset("classic")
	Combat.simulate("cellar_rats", party, {"seed": 2})
	Events.message_logged.disconnect(cb)
	assert_eq(lines, [], "Simulation ohne Log-Spam")


func test_enemy_row_targets_whole_row() -> void:
	var f1 := H.enemy(H.monster("a", 50), 1, "a#0")
	var f2 := H.enemy(H.monster("b", 50), 1, "b#1")
	var back := H.enemy(H.monster("c", 50, 4, 0, 5, {"row": 1}), 1, "c#2")
	var e := H.engine([H.hero("x")], [f1, f2, back])
	var t := e.resolve_targets(e.get_unit("x"), "enemy_row", f1.id)
	assert_eq(t.size(), 2)
	assert_false(back in t)


func test_warrior_skills_power_strike_and_cooldown() -> void:
	var w := _real("Brann", "warrior")
	w.skills["power_strike"] = 1
	var rat := H.enemy(H.monster("rat", 500, 0, 0, 0))
	var e := _engine_with([w], [rat])
	e.begin()
	var u := e.get_unit(w.id)
	assert_true("skill" in e.available_actions(u))
	assert_true(e.set_command(w.id, {"action": "skill", "skill": "power_strike", "target": rat.id}))
	var events := e.resolve_round()
	assert_eq(events[0]["action"], "skill")
	assert_false(CombatSkills.can_use(e, u, "power_strike"), "Abklingzeit")


func test_taunt_draws_attacks() -> void:
	var w := _real("Brann", "warrior")
	w.skills["taunt"] = 1
	var other := _real("Ilse", "warrior")
	var rat := H.enemy(H.monster("rat", 500, 3, 0, 0))
	var e := _engine_with([w, other], [rat])
	e.begin()
	assert_true(e.set_command(w.id, {"action": "skill", "skill": "taunt"}))
	e.set_command(other.id, {"action": "defend"})
	e.resolve_round()
	if w.status.has("taunt"):
		for i in 10:
			assert_eq(CombatAI.enemy_command(e, rat).get("target", ""), w.id)


func test_turn_undead_only_affects_undead() -> void:
	var cleric := _real("Oswin", "cleric")
	cleric.skills["turn_undead"] = 5
	cleric.attributes["wis"] = 18
	var undead := H.enemy(H.monster("zombie", 30, 1, 0, 0, {"tags": ["undead"]}), 1, "z")
	var beast := H.enemy(H.monster("wolf", 30, 1, 0, 0), 1, "w")
	var e := _engine_with([cleric], [undead, beast], 3)
	e.begin()
	var hits := []
	assert_true(
		e.set_command(cleric.id, {"action": "skill", "skill": "turn_undead", "target": beast.id})
	)
	for ev in e.resolve_round():
		if ev.get("action", "") == "skill":
			hits = ev["hits"]
	assert_eq(beast.hp, 30)
	assert_eq(hits[0]["kind"], "immune")


func test_velmor_weakened_flag() -> void:
	Game.set_flag("velmor_weakened", true)
	Combat.start_encounter(
		{"group": "vault_boss", "source": "dialog", "entity_id": "npc_vault_boss"}
	)
	assert_true(Combat.encounter.get("weakened", false))
	var velmor: CombatUnit = Combat.engine.enemies[-1]
	assert_lt(velmor.hp_max, int(CombatData.monster("velmor")["hp"]))


func test_dialog_entity_id_passed_through() -> void:
	var got: Array = []
	var cb := func(r: Dictionary) -> void: got.append(r)
	Events.combat_ended.connect(cb)
	Combat.start_encounter({"group": "forest_bandits", "source": "dialog", "entity_id": "npc_x"})
	for en in Combat.engine.enemies:
		en.take_damage(9999)
	Combat.engine.auto_fill_commands()
	Combat.resolve_round()
	Events.combat_ended.disconnect(cb)
	assert_eq(got[0]["entity_id"], "npc_x")
	var has_key := false
	for l in got[0]["loot"]:
		has_key = has_key or l["id"] == "cage_key"
	assert_true(has_key, "Anführer lässt den Käfigschlüssel fallen")
