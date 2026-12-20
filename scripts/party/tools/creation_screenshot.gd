extends SceneTree
## Screenshot des Charakter-Generators (480×270) nach docs/images/ (#31).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
##       -s res://scripts/party/tools/creation_screenshot.gd


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene: Control = load("res://scenes/party/character_creation.tscn").instantiate()
	if not scene.has_method("confirm"):
		push_error("Szene/Skript nicht geladen")
		quit(1)
		return
	scene.commit_to_party = false
	root.add_child(scene)
	for i in 5:
		await process_frame
	var img := root.get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://docs/images/character_creation.png")
	img.save_png(out)
	scene.select(3)
	scene.set_draft_name("")
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(out.replace(".png", "_invalid.png"))
	print("Screenshot: ", out)
	quit()
