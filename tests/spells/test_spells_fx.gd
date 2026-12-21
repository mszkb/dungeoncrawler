extends GutTest

const MockCharacter := preload("res://tests/spells/mocks/mock_character.gd")
const MenuScene := preload("res://scenes/spells/spell_menu.tscn")


func before_each() -> void:
	Spells.reset()
	Spells.feedback_enabled = false
	Game.reset()


func after_each() -> void:
	Spells.reset()
	Spells.force_vfx = false


func test_every_style_draws_all_frames() -> void:
	for style in SpellVfx.STYLES:
		var v := SpellVfx.new()
		v.configure({"id": "t_" + style, "school": "fire", "vfx": style})
		v.autoplay = false
		v.size = Vector2(320, 200)
		add_child_autofree(v)
		assert_eq(v.style, style)
		var cfg := {"id": "t_" + style, "school": "fire", "vfx": style}
		if ResourceLoader.exists(SpellVfx.sprite_path(cfg)):
			assert_not_null(v.sprite, "Asset vorhanden -> Sprite-Streifen")
		else:
			assert_null(v.sprite, "ohne Assets prozedural")
		for f in v.frame_count:
			v.set_frame(f)
			await wait_process_frames(1)
		assert_eq(v.frame, v.frame_count - 1)


func test_default_style_and_palette() -> void:
	var v := SpellVfx.new()
	v.configure(Spells.get_spell("heal"))
	assert_eq(v.style, "sparkle")
	assert_eq(v.palette, SpellVfx.PALETTES["holy"])
	v.free()
	assert_eq(SpellVfx.default_style({"category": "protection"}), "shield")
	assert_eq(SpellVfx.sprite_path(Spells.get_spell("fire_dart")), "res://assets/gfx/vfx/fire.png")
	assert_eq(SpellVfx.sprite_path(Spells.get_spell("heal")), "res://assets/gfx/vfx/heal.png")


func test_all_spells_have_valid_vfx_style() -> void:
	for id in Spells.list_spells():
		var s := Spells.get_spell(id)
		assert_has(SpellVfx.STYLES, s["vfx"], "%s: vfx" % id)


func test_autoplay_frees_itself() -> void:
	var v := SpellVfx.new()
	v.configure({"id": "x", "school": "ice", "vfx": "flash"})
	add_child(v)
	watch_signals(v)
	await wait_seconds(0.8)
	assert_false(is_instance_valid(v))


func test_cast_spawns_vfx_overlay() -> void:
	Spells.feedback_enabled = true
	Spells.force_vfx = true
	var c := MockCharacter.make("a", "mage", 1)
	Spells.cast(c, "fire_dart", [{"name": "Ratte", "hp": 10, "status": {}}], "combat")
	var layer := Spells.get_node_or_null("SpellVfxLayer")
	assert_not_null(layer)
	assert_eq(layer.get_child_count(), 1)
	assert_true(layer.get_child(0) is SpellVfx)


func test_procedural_sfx_for_every_key() -> void:
	for key in SpellSfx.KEYS:
		var s := SpellSfx.stream_for_key(key)
		assert_not_null(s, key)
		if s is AudioStreamWAV:
			assert_gt((s as AudioStreamWAV).data.size(), 1000, key)
	assert_eq(SpellSfx.key_for(Spells.get_spell("fireball")), "spell_fire")
	assert_eq(SpellSfx.key_for(Spells.get_spell("heal_all")), "spell_heal")
	assert_eq(SpellSfx.key_for(Spells.get_spell("shield")), "spell_buff")
	assert_eq(SpellSfx.key_for(Spells.get_spell("revive")), "spell_resurrection")
	assert_eq(
		SpellSfx.key_for({"school": "arcane", "effect": {"status": {"id": "poison"}}}),
		"spell_poison"
	)
	assert_eq(SpellSfx.key_for({"school": "poison"}), "spell_poison")
	assert_same(SpellSfx.stream_for_key("spell_ice"), SpellSfx.stream_for_key("spell_ice"))


func test_spell_menu_casts_in_explore() -> void:
	var cleric := MockCharacter.make("bert", "cleric", 1)
	var warrior := MockCharacter.make("wulf", "warrior", 1)
	warrior.hp = 3
	var menu: SpellMenu = MenuScene.instantiate()
	menu.casters = [cleric, warrior]
	add_child_autofree(menu)
	await wait_process_frames(1)
	watch_signals(menu)
	menu.choose(0, "heal", 1)
	assert_signal_emitted(menu, "spell_cast")
	assert_gt(warrior.hp, 3)
	assert_eq(cleric.mp, 17)


func test_spell_menu_select_only_for_combat() -> void:
	var mage := MockCharacter.make("anna", "mage", 1)
	var menu: SpellMenu = MenuScene.instantiate()
	menu.casters = [mage]
	menu.context = "combat"
	menu.cast_directly = false
	add_child_autofree(menu)
	await wait_process_frames(1)
	watch_signals(menu)
	menu.choose(0, "fire_dart")
	assert_signal_emitted_with_parameters(menu, "spell_selected", [mage, "fire_dart"])
	assert_eq(mage.mp, 20)


func test_spell_sfx_assets_exist_and_are_small() -> void:
	# Zauber-Sounds (ElevenLabs, Ausnahme in CREDITS.md): echte Dateien, klein fürs Web
	for key in SpellSfx.KEYS:
		var path := SpellSfx.SFX_DIR.path_join(key + ".ogg")
		assert_true(ResourceLoader.exists(path), path)
		assert_lt(FileAccess.get_file_as_bytes(path).size(), 64 * 1024, path)
		assert_true(SpellSfx.stream_for_key(key) is AudioStreamOggVorbis, key)
