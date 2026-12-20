extends GutTest
## Audio-Autoload: Pool, Cooldown, Crossfade, Busse, Einstellungen, Biom-Automatik.

const TMP_CFG := "user://test_audio.cfg"

var _saved_volumes := {}


func before_each() -> void:
	for bus in Audio.BUSES:
		_saved_volumes[bus] = Audio.get_bus_volume(bus)
	Audio.stop_all_sfx()


func after_each() -> void:
	for bus in _saved_volumes:
		Audio.set_bus_volume(bus, _saved_volumes[bus])
		Audio.set_bus_mute(bus, false)
	Audio.stop_music(0.0)
	Audio.stop_ambient(0.0)
	Audio.stop_all_sfx()


func after_all() -> void:
	if FileAccess.file_exists(TMP_CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP_CFG))


func test_buses_exist() -> void:
	for bus in Audio.BUSES:
		assert_gt(AudioServer.get_bus_index(bus), -1, String(bus))


func test_sfx_by_id_plays() -> void:
	var p := Audio.sfx("door_open")
	assert_not_null(p)
	if p:
		assert_eq(p.bus, &"SFX")
		assert_eq(p.stream.resource_path, "res://assets/sfx/door_open.ogg")


func test_unknown_sfx_returns_null() -> void:
	assert_null(Audio.sfx("gibt_es_nicht"))
	assert_null(Audio.play_sfx(null))


func test_same_sfx_cooldown() -> void:
	assert_not_null(Audio.sfx("hit"))
	assert_null(Audio.sfx("hit"), "gleicher Sound im selben Moment wird verworfen")


func test_voice_pool_is_bounded() -> void:
	var ids := ["hit", "swing", "miss", "block", "door_open", "door_close", "lever", "trap"]
	ids += ["potion", "pickup_gold", "pickup_item", "spell_fire", "spell_ice", "bump", "fall"]
	for id: String in ids:
		Audio.sfx(id)
	assert_lte(Audio.active_sfx_voices(), Audio.SFX_VOICES)


func test_ui_sound_uses_ui_bus() -> void:
	var p := Audio.ui("ui_click")
	assert_not_null(p)
	if p:
		assert_eq(p.bus, &"UI")


func test_music_crossfade_switches_track() -> void:
	Audio.play_music("res://assets/music/cellar.ogg", 0.0)
	assert_eq(Audio.current_music(), "res://assets/music/cellar.ogg")
	assert_true(Audio.is_music_playing())
	Audio.play_music("res://assets/music/vault.ogg", 0.5)
	assert_eq(Audio.current_music(), "res://assets/music/vault.ogg")
	assert_true(Audio.is_music_playing())
	Audio.stop_music(0.0)
	assert_eq(Audio.current_music(), "")
	assert_false(Audio.is_music_playing())


func test_bus_volume_and_mute() -> void:
	Audio.set_bus_volume(&"Music", 0.25)
	assert_almost_eq(Audio.get_bus_volume(&"Music"), 0.25, 0.01)
	Audio.set_bus_volume(&"Music", 2.0)
	assert_almost_eq(Audio.get_bus_volume(&"Music"), 1.0, 0.01)
	Audio.set_bus_mute(&"SFX", true)
	assert_true(Audio.is_bus_muted(&"SFX"))


func test_settings_roundtrip() -> void:
	Audio.set_bus_volume(&"Ambient", 0.4)
	Audio.set_bus_mute(&"UI", true)
	assert_eq(Audio.save_settings(TMP_CFG), OK)
	Audio.set_bus_volume(&"Ambient", 1.0)
	Audio.set_bus_mute(&"UI", false)
	Audio.load_settings(TMP_CFG)
	assert_almost_eq(Audio.get_bus_volume(&"Ambient"), 0.4, 0.01)
	assert_true(Audio.is_bus_muted(&"UI"))


func test_apply_biome_starts_music_and_ambient() -> void:
	Audio.apply_biome(BiomeTheme.load_biome("forest"), 0.0)
	assert_eq(Audio.current_music(), "res://assets/music/forest.ogg")
	assert_eq(Audio.current_ambient(), "res://assets/sfx/ambient/forest.ogg")


func test_combat_music_and_return() -> void:
	Audio.play_music("res://assets/music/cellar.ogg", 0.0)
	Events.combat_started.emit({})
	assert_eq(Audio.current_music(), Audio.combat_music)
	Events.combat_ended.emit({"result": "victory"})
	assert_eq(Audio.current_music(), "res://assets/music/cellar.ogg")
