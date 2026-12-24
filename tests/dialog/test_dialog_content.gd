extends GutTest
## Validiert alle ausgelieferten Dialoge, Shops und Quests (#45, #49).

## Dialog-IDs aus docs/story.md (NPC-Liste + Sonderdialoge) – müssen existieren.
const REQUIRED_DIALOGS := [
	"forest_signpost",
	"forest_hermit",
	"forest_prisoner",
	"cellar_innkeeper",
	"cellar_merchant",
	"cellar_ghost",
	"cellar_guard",
	"vault_chronicler",
	"vault_boss",
	"outro",
	"town_mayor",
	"town_guard",
	"town_warden",
	"town_carter",
	"town_peat",
	"demo",
	"forest_ferryman",
	"note_jorun",
	"note_hemmo",
	"note_oda",
	"note_line",
	"note_novices",
	"note_abbot",
]
const REQUIRED_QUESTS := [
	"main_names",
	"forest_herbs",
	"forest_prisoner",
	"cellar_ghost",
	"cellar_guard",
	"forest_ferryman",
	"hermit_name",
	"cellar_empty_bed",
]


func test_all_dialogs_valid() -> void:
	var quests := Array(DialogData.list_ids(DialogData.QUEST_DIR))
	var dialogs := Array(DialogData.list_ids(DialogData.DIALOG_DIR))
	assert_gt(dialogs.size(), 0)
	for id: String in dialogs:
		var data := DialogData.load_dialog(id)
		assert_false(data.is_empty(), "%s: JSON lesbar" % id)
		assert_eq(str(data.get("id", "")), id, "%s: id = Dateiname" % id)
		var errors := DialogData.validate_dialog(data, quests, dialogs)
		assert_eq(errors, [] as Array[String], "%s: %s" % [id, "; ".join(errors)])


func test_all_nodes_reachable() -> void:
	for id: String in DialogData.list_ids(DialogData.DIALOG_DIR):
		var data := DialogData.load_dialog(id)
		var nodes: Dictionary = data.get("nodes", {})
		var reached := {}
		var todo: Array = [str(data.get("start", ""))]
		for kw: String in data.get("keywords", {}):
			todo.append(str(data["keywords"][kw]))
		if data.has("keyword_unknown"):
			todo.append(str(data["keyword_unknown"]))
		while not todo.is_empty():
			var n: String = todo.pop_back()
			if reached.has(n) or not nodes.has(n):
				continue
			reached[n] = true
			var node: Dictionary = nodes[n]
			if node.has("next"):
				todo.append(str(node["next"]))
			for b: Dictionary in node.get("branch", []):
				todo.append(str(b["node"]))
			for c: Dictionary in node.get("choices", []):
				todo.append(str(c.get("next", "")))
			for kw: String in node.get("keywords", {}):
				todo.append(str(node["keywords"][kw]))
		for n: String in nodes:
			assert_true(reached.has(n), "%s: Knoten '%s' unerreichbar" % [id, n])


func test_required_dialogs_exist() -> void:
	for id: String in REQUIRED_DIALOGS:
		assert_true(FileAccess.file_exists(DialogData.dialog_path(id)), "Dialog %s fehlt" % id)


func test_all_quests_valid() -> void:
	var ids := DialogData.list_ids(DialogData.QUEST_DIR)
	for id: String in REQUIRED_QUESTS:
		assert_has(Array(ids), id, "Quest %s fehlt" % id)
	for id: String in ids:
		var data := DialogData.load_quest(id)
		assert_eq(str(data.get("id", "")), id, "%s: id = Dateiname" % id)
		var errors := DialogData.validate_quest(data)
		assert_eq(errors, [] as Array[String], "%s: %s" % [id, "; ".join(errors)])


func test_all_shops_valid() -> void:
	for id: String in DialogData.list_ids(DialogData.SHOP_DIR):
		var data := DialogData.load_shop(id)
		assert_eq(str(data.get("id", "")), id, "%s: id = Dateiname" % id)
		var errors := DialogData.validate_shop(data)
		assert_eq(errors, [] as Array[String], "%s: %s" % [id, "; ".join(errors)])


func test_validator_reports_errors() -> void:
	var bad := {
		"id": "bad",
		"start": "a",
		"nodes":
		{
			"a":
			{
				"text": "x",
				"choices":
				[
					{"text": "1", "next": "nope"},
					{"text": "2", "next": "end", "if": {"weird": 1}},
					{"text": "3", "next": "end", "effects": [{"quest_start": "unknown_q"}]},
				]
			},
			"b": {"branch": []},
		},
	}
	var errors := DialogData.validate_dialog(bad, ["some_quest"])
	assert_eq(errors.size(), 4, "; ".join(errors))
