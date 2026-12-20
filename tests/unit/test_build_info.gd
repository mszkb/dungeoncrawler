extends GutTest
## Versionsnummer aus Git-Tag (docs/releases.md).


func after_each() -> void:
	BuildInfo.reload()


func test_parse_exact_tag() -> void:
	var p := BuildInfo.parse_describe("v0.2.0")
	assert_eq(p["base"], "0.2.0")
	assert_eq(p["commits"], 0)
	assert_true(p["tagged"])
	assert_false(p["dirty"])


func test_parse_commits_after_tag() -> void:
	var p := BuildInfo.parse_describe("v0.2.0-12-gabc1234")
	assert_eq(p["base"], "0.2.0")
	assert_eq(p["commits"], 12)
	assert_eq(p["hash"], "abc1234")


func test_parse_dirty_and_untagged() -> void:
	var p := BuildInfo.parse_describe("v1.10.3-3-g0fe9d1c2-dirty")
	assert_eq(p["base"], "1.10.3")
	assert_eq(p["commits"], 3)
	assert_true(p["dirty"])
	var u := BuildInfo.parse_describe("3fef718")
	assert_eq(u["base"], "")
	assert_false(u["tagged"])
	assert_eq(u["hash"], "3fef718")


func test_parse_prerelease_tag() -> void:
	var p := BuildInfo.parse_describe("v1.0.0-rc.1-2-gdeadbee")
	assert_eq(p["base"], "1.0.0-rc.1")
	assert_eq(p["commits"], 2)


func test_format() -> void:
	assert_eq(BuildInfo.format_describe("v0.2.0"), "v0.2.0")
	assert_eq(BuildInfo.format_describe("v0.2.0-12-gabc1234"), "v0.2.0+12 (abc1234)")
	assert_string_ends_with(BuildInfo.format_describe("v0.2.0-dirty"), "*")
	assert_string_contains(BuildInfo.format_describe("abc1234"), "(abc1234)")


func test_local_fallback_is_dev() -> void:
	# Ohne build_info.json (lokal/Tests): Basis aus project.godot + "dev"
	if FileAccess.file_exists(BuildInfo.PATH):
		pass_test("build_info.json vorhanden (CI-Build)")
		return
	assert_string_ends_with(BuildInfo.display_version(), "dev")
	assert_string_contains(
		BuildInfo.display_version(), str(ProjectSettings.get_setting("application/config/version"))
	)


func test_version_shown_in_bug_report_and_overlay_label() -> void:
	assert_string_contains(DebugTools.bug_report_text(), "Version: " + BuildInfo.display_version())
	assert_string_contains(DebugTools.build_label(), BuildInfo.display_version())
