extends GutTest
## Kein Text und kein Knopf ragt aus seinem Fenster: Alegreya ist breiter als die alte
## Pixelschrift, breitere Texte schoben Schließen-Knopf und Seitenwahl aus dem Bild.

const SCREENS := [
	"inventory",
	"character",
	"level_up",
	"automap",
	"idle",
	"pause",
	"options",
	"save_slots",
	"credits",
	"game_over",
	"rest",
	"spellbook",
]

var main: Node
var layout: GameLayout


func before_each() -> void:
	Game.reset()
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	layout = main.get_node("GameLayout")
	Dialog.end()  # Beobachtung am Startplatz schließen


func _in_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _problems(root: Control, area: Rect2, where: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for c: Control in root.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or not (c is Label or c is Button):
			continue
		var r := c.get_global_rect()
		var tall := not _in_scroll(c) and r.end.y > area.end.y + 0.5
		if r.end.x > area.end.x + 0.5 or r.position.x < area.position.x - 0.5 or tall:
			out.append("%s: „%s“ %s außerhalb %s" % [where, c.get("text"), r, area])
	return out


func test_screens_stay_inside_their_window() -> void:
	var problems: PackedStringArray = []
	for id: String in SCREENS:
		var s: UiScreen = layout.screens.open(
			id, null if id not in ["inventory", "level_up"] else 0
		)
		if s == null:
			continue
		await wait_process_frames(3)
		problems.append_array(_problems(s, s.get_global_rect(), id))
		layout.screens.close_all()
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_shop_inventory_and_title_fit() -> void:
	var inv: UiScreen = layout.screens.open("inventory", {"member": 0, "shop": true})
	await wait_process_frames(3)
	var problems := _problems(inv, inv.get_global_rect(), "Händler")
	layout.screens.close_all()
	var title: UiScreen = load("res://scenes/ui/title_menu.tscn").instantiate()
	add_child_autofree(title)
	title.open()
	await wait_process_frames(3)
	problems.append_array(_problems(title, Rect2(0, 0, 640, 360), "Titel"))
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_heading_and_body_font_have_german_glyphs() -> void:
	for f: Font in [UiThemeBuilder.font(), UiThemeBuilder.heading_font()]:
		for ch in "äöüÄÖÜß„“–…·×%":
			assert_true(f.has_char(ch.unicode_at(0)), ch)
	assert_eq(ceili(UiThemeBuilder.font().get_height(UiThemeBuilder.base_size())), 12)
