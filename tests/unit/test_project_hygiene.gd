extends GutTest
## Projektweite Prüfungen, die bei paralleler Entwicklung Konflikte früh zeigen.


func _collect_scripts(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect_scripts(dir.path_join(d), out)


func test_class_names_are_unique() -> void:
	var files: Array[String] = []
	for root in ["res://scripts", "res://tests", "res://tools"]:
		_collect_scripts(root, files)
	var seen := {}
	var dupes: PackedStringArray = []
	var re := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
	for path in files:
		var m := re.search(FileAccess.get_file_as_string(path))
		if m == null:
			continue
		var name := m.get_string(1)
		if seen.has(name):
			dupes.append("%s: %s und %s" % [name, seen[name], path])
		seen[name] = path
	assert_eq(dupes.size(), 0, "\n".join(dupes))
