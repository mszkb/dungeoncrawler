extends GutTest
## Paket D: Anzeigen im Balken über der Ansicht, Rast-Fenster, Dunkelheit im Renderer.

const LAYOUT := preload("res://scenes/ui/game_layout.tscn")

var layout: GameLayout


func before_each() -> void:
	Game.reset()
	Party.start_new_party(CharacterGenerator.build_preset("classic"))
	Game.mode = Game.Mode.EXPLORE
	Game.load_map("cellar_1", Vector2i(12, 3), Dir.E)
	layout = LAYOUT.instantiate()
	add_child_autofree(layout)
	await wait_process_frames(2)


func after_each() -> void:
	layout.screens.close_all()
	Party.reset()
	Game.reset()


func _status(node_name: String) -> UiSurvivalStatus:
	return layout.get_node("TopBar/" + node_name)


func test_status_sits_in_top_bar_beside_compass() -> void:
	var compass := layout.compass.get_global_rect()
	for n: String in ["Torch", "Food"]:
		var s := _status(n)
		assert_true(s.visible)
		assert_false(s.get_global_rect().intersects(compass), n)
		assert_true(
			(layout.get_node("TopBar") as Control).get_global_rect().encloses(s.get_global_rect())
		)


func test_click_toggles_torch() -> void:
	assert_true(Survival.torch_lit)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_status("Torch")._gui_input(click)
	assert_false(Survival.torch_lit)
	_status("Food")._gui_input(click)
	assert_true(layout.screens.is_open("rest"))


func test_darkness_shrinks_view() -> void:
	var view := layout.dungeon_view
	var mat: ShaderMaterial = view._materials.values()[0]
	assert_eq(float(mat.get_shader_parameter("light_radius")), 5.0)
	Survival.douse_torch()
	assert_almost_eq(
		float(mat.get_shader_parameter("light_radius")),
		float(Survival._cfg("dark").sight_tiles),
		0.01
	)
	assert_lt(float(mat.get_shader_parameter("light_full")), 1.0)


func test_rest_screen_shows_info_and_can_be_cancelled() -> void:
	var c := Party.members[0]
	c.hp = 1
	layout.rest()
	var s := layout.screens.get_screen("rest") as UiRestScreen
	assert_true(s.is_open)
	assert_string_contains(s._values["Überfall"].text, "Risiko")
	assert_string_contains(s._values["Proviant"].text, "4 von 4")
	s.close()
	assert_eq(c.hp, 1)
	assert_eq(Party.inventory.count("ration"), 8)


func test_campfire_opens_rest_window_with_reason() -> void:
	Game.load_map("cellar_1", Vector2i(14, 9), Dir.E)
	add_child_autofree(DungeonObjects.new())
	Events.interact_requested.emit(Vector2i(15, 9), Dir.E)
	var s := layout.screens.get_screen("rest") as UiRestScreen
	assert_true(s.is_open)
	assert_string_contains(s._why.text, "Sicherer Rastplatz")
	assert_string_contains(s._values["Überfall"].text, "sicher")
	assert_true(layout.dungeon_view.entity_nodes.has("campfire_corridor"))


func test_ambush_starts_real_combat() -> void:
	Survival.config["rest"]["biomes"]["cellar"]["chance"] = 1.0
	Survival.config["rest"]["chance_max"] = 1.0
	layout.rest()
	layout.rest()
	assert_true(Combat.in_combat())
	assert_false(layout.screens.any_open())
	Combat.reset()
	Survival.load_config()
