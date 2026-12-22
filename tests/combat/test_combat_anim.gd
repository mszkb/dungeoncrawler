extends GutTest
## Gegner-Animation im Kampf (#80): harte Posen, zeitversetzt, abschaltbar.

const UI_SCENE := preload("res://scenes/combat/combat_ui.tscn")

var ui: CombatUI


func before_each() -> void:
	Game.reset()
	Combat.reset()
	Combat.auto_without_ui = false
	UiSettings.set_value(CombatAnim.OPTION, true)
	ui = UI_SCENE.instantiate()
	add_child_autofree(ui)
	ui.set_process(false)
	Combat.start_encounter({"group": "cellar_rat_king"})


func after_each() -> void:
	UiSettings.set_value(CombatAnim.OPTION, true)
	if Combat.in_combat():
		Combat.engine.state = CombatEngine.State.FLED
		Combat.finish()
	Combat.reset()
	Combat.auto_without_ui = true
	Game.reset()


func _sprite(i: int) -> TextureRect:
	return ui._enemy_nodes[Combat.engine.enemies[i].id]["sprite"]


## Zahl der Schritte (à 50 ms), in denen Gegner `i` nicht in Ruhe steht.
func _count_moves(i: int, steps: int) -> int:
	var spr := _sprite(i)
	var rest := Rect2(Vector2.ZERO, ui._anim._units[Combat.engine.enemies[i].id]["size"])
	var moved := 0
	for n in steps:
		ui._anim.step(0.05)
		if spr.get_rect() != rest:
			moved += 1
	return moved


func test_idle_twitches_about_once_per_second() -> void:
	var twitches := 0
	var was := false
	for n in 1000:
		var moving := CombatAnim.idle_pose(n * 0.01, 0) != CombatAnim.REST
		if moving and not was:
			twitches += 1
		was = moving
	assert_between(twitches, 8, 12)


func test_enemies_are_out_of_step() -> void:
	var together := 0
	for n in 100:
		var moving := 0
		for i in 4:
			if CombatAnim.idle_pose(n * 0.05, i) != CombatAnim.REST:
				moving += 1
		if moving == 4:
			together += 1
	assert_lt(together, 5)


func test_idle_keeps_feet_on_ground_and_whole_pixels() -> void:
	for pair: Array in CombatAnim.IDLE_POSES:
		for pose: Array in pair:
			for h: float in [36.0, 48.0, 96.0, 160.0]:
				var r := CombatAnim.pose_rect(Vector2(h, h), pose)
				assert_eq(r.end.y, h)
				assert_eq(r, Rect2(r.position.floor(), r.size.floor()))


## Ohne Zusatzbilder: der Code bewegt das Grundbild selbst.
func _drop_frames() -> void:
	for id: Variant in ui._anim._units:
		ui._anim._units[id]["idle"] = null
		ui._anim._units[id]["attack"] = null


func test_sprite_moves_but_root_stays() -> void:
	_drop_frames()
	var root := _sprite(0).get_parent() as Control
	var before := root.get_rect()
	assert_gt(_count_moves(0, 40), 2)
	assert_eq(root.get_rect(), before)


func test_attack_lunges_flashes_and_returns() -> void:
	_drop_frames()
	var id := Combat.engine.enemies[0].id
	var spr := _sprite(0)
	var size: Vector2 = ui._anim._units[id]["size"]
	var order := ui._enemy_layer.get_children()
	ui._anim.on_event({"type": "action", "actor": id, "action": "attack"})
	var biggest := 0.0
	var brightest := 0.0
	for n in 12:
		ui._anim.step(0.05)
		biggest = maxf(biggest, spr.size.y)
		brightest = maxf(brightest, spr.self_modulate.r)
	assert_gt(biggest, size.y * 1.1)
	assert_gt(brightest, 1.5)
	assert_eq(spr.self_modulate, Color.WHITE)
	assert_eq(ui._enemy_layer.get_children(), order, "Staffelung wiederhergestellt")


func test_defend_and_party_actions_do_not_lunge() -> void:
	var id := Combat.engine.enemies[0].id
	ui._anim.on_event({"type": "action", "actor": id, "action": "defend"})
	ui._anim.on_event({"type": "skip", "actor": id, "action": "attack"})
	ui._anim.on_event({"type": "action", "actor": Combat.engine.party[0].id, "action": "attack"})
	assert_eq(ui._anim._units[id]["attack_time"], -1.0)


func test_option_turns_everything_off() -> void:
	UiSettings.set_value(CombatAnim.OPTION, false)
	var id := Combat.engine.enemies[0].id
	ui._anim.on_event({"type": "action", "actor": id, "action": "attack"})
	assert_eq(_count_moves(0, 60), 0)
	assert_eq(_sprite(0).self_modulate, Color.WHITE)


func test_helpless_enemies_stand_still() -> void:
	Combat.engine.enemies[0].status["sleep"] = {"turns": 3, "power": 1}
	assert_eq(_count_moves(0, 60), 0)


func test_missing_frames_keep_rest_image() -> void:
	var u: Dictionary = ui._anim._units[Combat.engine.enemies[0].id]
	u["idle"] = null
	u["attack"] = null
	ui._anim.on_event({"type": "action", "actor": u["unit"].id, "action": "attack"})
	for n in 40:
		ui._anim.step(0.05)
		assert_eq(_sprite(0).texture, u["rest"])


func test_own_frames_switch_hard_and_keep_scale() -> void:
	var u: Dictionary = ui._anim._units[Combat.engine.enemies[0].id]
	var spr := _sprite(0)
	var size: Vector2 = u["size"]
	var px := Vector2i((u["rest"] as Texture2D).get_size())
	u["idle"] = ImageTexture.create_from_image(Image.create(px.x, px.y, false, Image.FORMAT_RGBA8))
	var big := Image.create(px.x * 3 / 2, px.y * 3 / 2, false, Image.FORMAT_RGBA8)
	u["attack"] = ImageTexture.create_from_image(big)
	var seen := {}
	for n in 40:
		ui._anim.step(0.05)
		seen[spr.texture] = true
		assert_eq(spr.get_rect(), Rect2(Vector2.ZERO, size))
	assert_true(seen.has(u["idle"]) and seen.has(u["rest"]))
	ui._anim.on_event({"type": "action", "actor": u["unit"].id, "action": "attack"})
	var shown := false
	for n in 7:
		ui._anim.step(0.05)
		if spr.texture == u["attack"]:
			shown = true
			assert_eq(spr.size, (size * 1.5).round())
			assert_almost_eq(spr.get_rect().get_center().x, size.x / 2.0, 1.0)
	assert_true(shown)
