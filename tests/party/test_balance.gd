extends GutTest
## Balancing-Leitplanken (#30) – schlagen an, wenn Tabellen aus dem Ruder laufen.


func test_table_covers_all_levels() -> void:
	for class_id: String in ClassRegistry.class_ids():
		var t := BalanceSim.class_table(class_id)
		assert_eq(t.size(), ClassRegistry.max_level(), class_id)
		for i in range(1, t.size()):
			assert_true(t[i]["hp_max"] > t[i - 1]["hp_max"], "%s HP steigt" % class_id)


func test_fights_stay_reasonable() -> void:
	# Gleichstufiger Referenzgegner: Nahkämpfer brauchen 1–8 Runden.
	for class_id in ["warrior", "rogue"]:
		for r: Dictionary in BalanceSim.class_table(class_id):
			assert_between(r["rounds_to_kill"], 0.5, 8.0, "%s L%d" % [class_id, r["level"]])


func test_warrior_is_tankiest() -> void:
	var w: Dictionary = BalanceSim.class_table("warrior")[9]
	for class_id in ["mage", "cleric", "rogue"]:
		var o: Dictionary = BalanceSim.class_table(class_id)[9]
		assert_gt(w["hits_to_die"], o["hits_to_die"], class_id)


func test_report_renders() -> void:
	var md := BalanceSim.markdown_report()
	assert_string_contains(md, "Krieger")
	assert_string_contains(md, "| 20 |")
