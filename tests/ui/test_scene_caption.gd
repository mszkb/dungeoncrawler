extends GutTest
## Beobachtung mittig in der Ansicht: hält nichts an, verschwindet von selbst.

var caption: UiSceneCaption


func before_each() -> void:
	caption = UiSceneCaption.new()
	caption.size = Vector2(400, 218)
	add_child_autofree(caption)


func after_each() -> void:
	Game.mode = Game.Mode.EXPLORE


func test_shown_centered_without_blocking() -> void:
	Game.mode = Game.Mode.EXPLORE
	Events.scene_text.emit("Ein Zaunpfahl mitten im Wald. Kein Zaun.")
	assert_true(caption.visible)
	assert_almost_eq(caption.label.get_rect().get_center().x, 200.0, 1.0)
	assert_eq(Game.mode, Game.Mode.EXPLORE)
	assert_eq(caption.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_long_text_stays_inside_the_view() -> void:
	caption.show_text("Ein Baum steht auf dem Weg, dahinter eine lange Spur. ".repeat(3))
	assert_gte(caption.label.position.x, 0.0)
	assert_lte(caption.label.get_rect().end.x, 400.0)
	assert_lte(caption.label.get_rect().end.y, 120.0)


func test_disappears_after_reading_time() -> void:
	caption.show_text("Kurz.")
	caption._process(4.0)
	assert_true(caption.visible)
	caption._process(2.0)
	assert_false(caption.visible)


func test_dialog_hides_combat_keeps() -> void:
	Game.mode = Game.Mode.EXPLORE
	caption.show_text("Text")
	Game.mode = Game.Mode.COMBAT
	assert_true(caption.visible)
	Game.mode = Game.Mode.EXPLORE
	assert_false(caption.visible)
