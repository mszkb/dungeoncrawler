extends GutTest
## Ebenenwechsel & Ambiente (#54) mit echten Karten über Game.load_map.

var objs: DungeonObjects
var logs: Array = []


func before_each() -> void:
	Game.reset()
	Game.mode = Game.Mode.EXPLORE
	logs.clear()
	Events.message_logged.connect(_on_log)
	objs = DungeonObjects.new()
	add_child_autofree(objs)


func after_each() -> void:
	Events.message_logged.disconnect(_on_log)
	Game.pop_input_block(LevelAmbience.INPUT_BLOCK)
	Game.reset()


func _on_log(text: String, _cat: String) -> void:
	logs.append(text)


func test_enter_text_and_audio_on_load() -> void:
	assert_true(Game.load_map("forest_1"))
	assert_true(logs.any(func(t: String) -> bool: return t.contains("Düsterwald")))
	assert_eq(objs.ambience.current_map_id, "forest_1")
	var theme := BiomeTheme.load_biome("forest")
	assert_eq(objs.ambience.current_music, theme.music)
	assert_false(Game.is_input_blocked(), "kein Fade beim ersten Laden")


func test_stairs_change_level_with_fade() -> void:
	Game.load_map("forest_1")
	# Party vor die Brunnentreppe stellen und hineinlaufen
	Game.mover.place(Vector2i(21, 2), Dir.N)
	assert_true(Game.mover.step(Dir.N))
	await wait_process_frames(2)
	assert_eq(Game.map.id, "cellar_1")
	assert_eq(Game.mover.pos, Vector2i(2, 2))
	assert_eq(Game.mover.facing, Dir.E)
	assert_true(Game.is_input_blocked(), "Schwarz-Fade sperrt kurz die Eingabe")
	await wait_seconds(LevelAmbience.FADE_TIME + 0.2)
	assert_false(Game.is_input_blocked())
	# zurück: Zustand der ersten Karte bleibt erhalten
	Game.mover.place(Vector2i(1, 2), Dir.N)
	assert_true(Game.mover.step(Dir.N))
	await wait_process_frames(2)
	assert_eq(Game.map.id, "forest_1")
	assert_eq(Game.mover.pos, Vector2i(21, 2))


func test_pit_trap_drops_to_lower_level() -> void:
	Game.load_map("cellar_1")
	Game.mover.place(Vector2i(3, 19), Dir.W)
	assert_true(Game.mover.step(Dir.W))
	await wait_process_frames(2)
	assert_eq(Game.map.id, "cellar_2")
	assert_eq(Game.mover.pos, Vector2i(16, 12))


func test_ambience_override_theme() -> void:
	var m := MapLoader.load_map("cellar_2")
	var t := LevelAmbience.themed(m)
	var base := BiomeTheme.load_biome("cellar")
	assert_almost_eq(t.light_full, 0.3, 0.001)
	assert_eq(t.light_radius, base.light_radius, "Sichtgrenze bleibt")
	assert_ne(t, base)
	# Original-Resource unverändert
	assert_almost_eq(BiomeTheme.load_biome("cellar").light_full, base.light_full, 0.001)


func test_no_override_returns_base() -> void:
	var m := MapLoader.load_map("forest_1")
	assert_eq(LevelAmbience.themed(m), BiomeTheme.load_biome("forest"))


func test_full_walkthrough_reaches_vault() -> void:
	# Kette über alle Treppen bis ins Gewölbe (ohne Kampf/Schlüssel – nur Übergänge)
	var hops := [
		["forest_1", "stairs_well", "cellar_1"],
		["cellar_1", "stairs_down_sewers", "cellar_2"],
		["cellar_2", "stairs_down_vault", "vault_1"],
	]
	for hop in hops:
		Game.load_map(hop[0])
		var st := Game.map.get_entity(hop[1])
		Game.mover.place(Vector2i(int(st["x"]), int(st["y"])), Dir.N)
		Events.cell_entered.emit(Game.mover.pos)
		await wait_process_frames(2)
		assert_eq(Game.map.id, hop[2])
	await wait_seconds(LevelAmbience.FADE_TIME + 0.2)
