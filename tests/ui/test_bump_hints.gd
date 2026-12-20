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
