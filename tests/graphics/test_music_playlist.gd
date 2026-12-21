extends GutTest
## Eigene Musik der Spieler (#73): Formate, Reihenfolge, Vorrang vor der Spielmusik,
## Speichern der Pfade (Desktop).

const SAMPLE := "res://assets/sfx/ui_click.ogg"
const CFG := "user://test_playlist.cfg"

var pl: MusicPlaylist


func before_each() -> void:
	pl = MusicPlaylist.new()
	pl.config_path = CFG
	add_child_autofree(pl)


func after_each() -> void:
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(CFG)
	Audio.playlist.enabled = false
	Audio.playlist.clear()


func _ogg() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(SAMPLE)


func _wav() -> PackedByteArray:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)  # 0,5 s Stille
	w.data = data
	var path := "user://test_playlist.wav"
	w.save_to_wav(path)
	var bytes := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	return bytes


func test_sniff_format() -> void:
	assert_eq(MusicPlaylist.sniff_format(_ogg()), "ogg")
	assert_eq(MusicPlaylist.sniff_format(_wav()), "wav")
	assert_eq(MusicPlaylist.sniff_format("ID3x".to_ascii_buffer()), "mp3")
	assert_eq(MusicPlaylist.sniff_format("nope".to_ascii_buffer()), "")


func test_stream_from_bytes_ogg_and_wav_no_loop() -> void:
	var o := MusicPlaylist.stream_from_bytes("a.ogg", _ogg())
	assert_true(o is AudioStreamOggVorbis)
	assert_false((o as AudioStreamOggVorbis).loop, "Stücke laufen nacheinander")
	var w := MusicPlaylist.stream_from_bytes("b", _wav())
	assert_true(w is AudioStreamWAV, "Format über Signatur ohne Endung")


func test_rejects_garbage() -> void:
	assert_false(pl.add_bytes("kaputt.ogg", "das ist kein audio".to_utf8_buffer()))
	assert_true(pl.tracks.is_empty())
	assert_false(pl.is_active())


func test_add_and_play_in_order() -> void:
	assert_true(pl.add_bytes("Erstes.ogg", _ogg()))
	assert_true(pl.add_bytes("Zweites.wav", _wav()))
	assert_eq(pl.tracks.size(), 2)
	assert_false(pl.is_playing(), "aus, solange nicht eingeschaltet")
	pl.enabled = true
	assert_true(pl.is_active())
	assert_true(pl.is_playing())
	assert_eq(pl.current_title(), "Erstes")
	pl.next()
	assert_eq(pl.current_title(), "Zweites")
	pl.next()
	assert_eq(pl.current_title(), "Erstes", "springt an den Anfang")
	pl.enabled = false
	assert_false(pl.is_playing())


func test_clear_stops() -> void:
	pl.add_bytes("a.ogg", _ogg())
	pl.enabled = true
	pl.clear()
	assert_false(pl.is_active())
	assert_false(pl.is_playing())


func test_save_and_load_paths() -> void:
	var path := ProjectSettings.globalize_path("user://test_track.ogg")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(_ogg())
	f.close()
	assert_true(pl.add_file(path))
	assert_false(pl.add_file(path), "kein Duplikat")
	pl.shuffle = true
	pl.enabled = true
	assert_eq(pl.save_config(), OK)
	var other := MusicPlaylist.new()
	other.config_path = CFG
	add_child_autofree(other)
	other.load_config()
	assert_eq(other.tracks.size(), 1)
	assert_true(other.shuffle)
	assert_true(other.enabled)
	DirAccess.remove_absolute(path)


func test_playlist_has_priority_over_game_music() -> void:
	Audio.play_music(null, 0.0)
	Audio.play_music("res://assets/music/cellar.ogg", 0.0)
	assert_true(Audio.is_music_playing())
	Audio.playlist.add_bytes("Eigenes.ogg", _ogg())
	Audio.playlist.enabled = true
	assert_true(Audio.playlist.is_playing())
	await wait_seconds(Audio.DEFAULT_FADE + 0.3)
	assert_false(Audio.is_music_playing(), "Spielmusik schweigt")
	# Biom-/Kampfwechsel während der Playlist startet keine Spielmusik
	Audio.play_music("res://assets/music/combat.ogg", 0.0)
	assert_false(Audio.is_music_playing())
	assert_eq(Audio.current_music(), "res://assets/music/combat.ogg", "Wunsch gemerkt")
	Audio.playlist.enabled = false
	assert_true(Audio.is_music_playing(), "Spielmusik kommt zurück")
	Audio.play_music(null, 0.0)


func test_playlist_uses_music_bus() -> void:
	assert_eq(Audio.playlist.get_node("PlaylistPlayer").bus, &"Music")
