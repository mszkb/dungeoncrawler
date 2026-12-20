extends SceneTree
## Erzeugt ui/theme.tres neu: godot --headless -s res://scripts/ui/theme_builder_cli.gd


func _init() -> void:
	var t := UiThemeBuilder.build(false)
	var err := ResourceSaver.save(t, UiThemeBuilder.THEME_PATH)
	print("theme -> ", UiThemeBuilder.THEME_PATH, " (", error_string(err), ")")
	quit()
