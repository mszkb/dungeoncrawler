extends GutTest
## Aufstellung im Kampf (#80): Körpergrößen bleiben erhalten, Füße auf einer Linie,
## alles bleibt in der Ansicht; Monstergröße in der Dungeon-Ansicht.

const VIEW := Vector2(400, 250)
const BOTTOM := 244


func _sizes(px: Array) -> Array:
	return px.map(func(v: int) -> Vector2: return Vector2(v, v))


func test_front_row_unscaled_with_feet_on_line() -> void:
	var rects := CombatStage.row(_sizes([48, 160, 80]), VIEW.x, BOTTOM)
	assert_eq(rects[0].size, Vector2(48, 48))
	assert_eq(rects[1].size, Vector2(160, 160))
	for r in rects:
		assert_eq(r.end.y, float(BOTTOM))
	assert_gt(rects[1].position.x, rects[0].position.x)


func test_crowded_row_shrinks_together() -> void:
	var rects := CombatStage.row(_sizes([160, 160, 160, 80]), VIEW.x, BOTTOM)
	assert_lt(rects[0].size.x, 160.0)
	assert_almost_eq(rects[0].size.x / rects[3].size.x, 2.0, 0.05, "Verhältnis bleibt")
	assert_gte(rects[0].position.x, 0.0)
	assert_lte(rects[3].end.x, VIEW.x)


func test_rows_stay_in_view_and_back_row_is_offset() -> void:
	for f in range(0, 6):
		for b in range(0, 6):
			var front := _sizes(range(f).map(func(_i: int) -> int: return 96))
			var back := _sizes(range(b).map(func(_i: int) -> int: return 104))
			var rows := CombatStage.layout(front, back, VIEW.x, BOTTOM)
			for r: Rect2 in rows[0] + rows[1]:
				assert_true(Rect2(Vector2.ZERO, VIEW).encloses(r), "%d/%d: %s" % [f, b, r])
	var one := CombatStage.layout(_sizes([96]), _sizes([96]), VIEW.x, BOTTOM)
	assert_ne(one[0][0].get_center().x, one[1][0].get_center().x, "nicht verdeckt")


func test_all_monster_groups_fit() -> void:
	for file in DirAccess.get_files_at("res://data/monsters"):
		if file.get_extension() != "json":
			continue
		var data: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/monsters/" + file)
		)
		var tex := load(str(data["sprite"])) as Texture2D
		var rects := CombatStage.row([tex.get_size()], VIEW.x, BOTTOM)
		assert_eq(rects[0].size, tex.get_size(), file)
		assert_false(data.has("tint"), "%s hat ein eigenes Sprite" % file)


func test_dungeon_view_uses_body_size() -> void:
	var view := DungeonView.new()
	autofree(view)
	view.theme_res = load("res://data/biomes/forest.tres")
	var dir := DungeonView.MONSTER_DIR
	var rat := view.sprite_size_for(load(dir + "cellar/rat.png"), {})
	var ogre := view.sprite_size_for(load(dir + "forest/ogre.png"), {})
	assert_almost_eq(rat, 0.4, 0.01)
	assert_gt(ogre, 1.0)
	assert_eq(view.sprite_size_for(load(dir + "forest/ogre.png"), {"sprite_size": 0.5}), 0.5)
	view.theme_res = load("res://data/biomes/vault.tres")
	var golem := view.sprite_size_for(load(dir + "vault/rune_golem.png"), {})
	assert_lte(golem, 1.0, "nicht durch die Decke")
	var npc := view.sprite_size_for(load("res://assets/gfx/npc/merchant.png"), {})
	assert_eq(npc, DungeonView.SPRITE_SIZE)
