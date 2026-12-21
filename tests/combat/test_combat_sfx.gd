extends GutTest
## Kampf-SFX: eigene Monsterlaute mit Fallback auf generische IDs.

const H := preload("res://tests/combat/combat_test_helpers.gd")


func _engine() -> CombatEngine:
	var enemies := [H.enemy(H.monster("wolf")), H.enemy(H.monster("gibt_es_nicht"))]
	return H.engine([H.hero("held")], enemies)


func _ev(target: String, extra := {}) -> Dictionary:
	var hit := {"target": target, "kind": "damage"}
	hit.merge(extra, true)
	return {"type": "attack", "hits": [hit]}


func test_monster_death_uses_own_sound() -> void:
	var e := _engine()
	var wolf: CombatUnit = e.enemies[0]
	assert_eq(CombatSfx.for_event(e, _ev(wolf.id, {"dead": true})), "monster/wolf")


func test_monster_death_falls_back_without_file() -> void:
	var e := _engine()
	var other: CombatUnit = e.enemies[1]
	assert_eq(CombatSfx.for_event(e, _ev(other.id, {"dead": true})), "monster_die")


func test_monster_tick_uses_own_sound_or_fallback() -> void:
	var e := _engine()
	var tick := _ev(e.enemies[0].id)
	tick["type"] = "tick"
	assert_eq(CombatSfx.for_event(e, tick), "monster/wolf")
	var tick2 := _ev(e.enemies[1].id)
	tick2["type"] = "tick"
	assert_eq(CombatSfx.for_event(e, tick2), "monster_hurt")


func test_normal_hit_stays_generic() -> void:
	var e := _engine()
	assert_eq(CombatSfx.for_event(e, _ev(e.enemies[0].id)), "hit")


func test_monster_sfx_id_is_playable() -> void:
	var id := CombatSfx.monster_sfx(_engine().enemies[0], "monster_die")
	assert_true(ResourceLoader.exists(Audio.sfx_path(id)), id)
	assert_eq(CombatSfx.monster_sfx(null, "monster_die"), "monster_die")
