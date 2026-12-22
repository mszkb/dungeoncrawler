extends SceneTree
## Baut data/saves/legacy_maps.json (alte Kartenfassungen für MapMigration) aus Dateien
## „<karte>@<version>.json“ eines Ordners. Nur einmal nötig: Stände ab v0.10.0 bringen
## ihre Fassung selbst mit.
##   godot --headless -s res://tools/maps/legacy_snapshots.gd -- <ordner>


func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var out := {}
	var files := Array(DirAccess.get_files_at(dir))
	files.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for f: String in files:
		var id := f.get_slice("@", 0)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f)))
		var snap := MapMigration.snapshot(MapLoader.from_dict(data))
		snap["version"] = f.get_slice("@", 1).trim_suffix(".json")
		if not out.has(id):
			out[id] = []
		out[id].append(snap)
		print("%s: %d Entities" % [f, snap["entities"].size()])
	var file := FileAccess.open(MapMigration.LEGACY_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "", true) + "\n")
	quit()
