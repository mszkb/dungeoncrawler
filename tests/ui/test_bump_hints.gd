extends GutTest
## Issue #71: Hinweise beim Anrempeln (Tür, verschlossene Tür, Truhe, NPC).

const MAP := {
	"id": "bump",
	"width": 3,
	"height": 2,
	"layout":
	[
		"+-+-+-+",
		"|.D. .|",
		"+ + + +",
		"|. . .|",
		"+-+-+-+",
	],
	"start": {"x": 0, "y": 0, "facing": "E"},
	"entities":
	[
		{"id": "c", "type": "chest", "x": 0, "y": 1, "props": {"blocks": true}},
		{"id": "n", "type": "npc", "x": 2, "y": 1, "props": {"blocks": true}},
	],
}


func before_each() -> void:
	Game.reset()
	Game.map = MapLoader.from_dict(MAP)


func after_each() -> void:
	Game.reset()


func test_closed_door_mentions_interact_key() -> void:
	var t := UiMessageLog.bump_text(Vector2i(0, 0), Dir.E, "door")
	assert_string_contains(t, "geschlossene Tür")
	assert_string_contains(t, "[")


func test_locked_door() -> void:
	Game.map.add_entity(
		{"id": "d", "type": "door", "x": 1, "y": 0, "facing": Dir.W, "props": {"locked": true}}
	)
	assert_string_contains(UiMessageLog.bump_text(Vector2i(0, 0), Dir.E, "door"), "verschlossen")


func test_blockers_named() -> void:
	assert_string_contains(UiMessageLog.bump_text(Vector2i(0, 0), Dir.S, "blocker"), "Truhe")
	assert_string_contains(UiMessageLog.bump_text(Vector2i(2, 0), Dir.S, "blocker"), "Ansprechen")


func test_locked_door_names_only_what_opens_it() -> void:
	var cases := {
		"(Dietrich)": {"locked": true},
		"(Schlüssel)": {"locked": true, "key": "cellar_key"},
		"": {"locked": true, "requires": {"seen": "town_carter:trolls"}},
		" ": {"locked": true, "key": ["seal_sun", "seal_moon"]},
	}
	for hint: String in cases:
		var door := {"id": "d", "type": "door", "x": 1, "y": 0, "facing": Dir.W}
		door["props"] = cases[hint]
		Game.map = MapLoader.from_dict(MAP)
		Game.map.add_entity(door)
		var t := UiMessageLog.bump_text(Vector2i(0, 0), Dir.E, "door")
		assert_string_contains(t, "verschlossen")
		if hint.strip_edges().is_empty():
			assert_false(t.contains("("), t)
		else:
			assert_string_contains(t, hint)


func test_town_gates_do_not_suggest_a_key() -> void:
	Game.map = MapLoader.load_map("town_1")
	var gates := 0
	for e in Game.map.get_entities_of_type("door"):
		if e.get("props", {}).get("locked", false):
			gates += 1
			var cell := Vector2i(int(e["x"]), int(e["y"]))
			var t := UiMessageLog.bump_text(cell, int(e["facing"]), "door")
			assert_string_contains(t, "verschlossen")
			assert_false(t.contains("Schlüssel") or t.contains("Dietrich"), t)
	assert_eq(gates, 4)
