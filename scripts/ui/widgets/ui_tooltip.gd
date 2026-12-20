class_name UiTooltip
extends RefCounted
## Wiederverwendbare Tooltip-Komponente (#23).
## Controls überschreiben `_make_custom_tooltip(for_text)` und geben
## `UiTooltip.build(for_text)` zurück; `tooltip_text` darf BBCode enthalten.

const MAX_WIDTH := 150


static func build(bbcode: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel", UiThemeBuilder.box(UiPalette.bg(), UiPalette.accent(), 2)
	)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.text = bbcode
	var plain := rt.get_parsed_text()
	var longest := 0
	for line in plain.split("\n"):
		longest = maxi(longest, line.length())
	rt.custom_minimum_size = Vector2(mini(MAX_WIDTH, longest * 5 + 6), 0)
	panel.add_child(rt)
	return panel


## Item-Tooltip mit Werten, Anforderungen und Vergleich zur aktuellen Ausrüstung.
static func item_text(item: Dictionary, compare_with: Dictionary = {}) -> String:
	var col := UiData.rarity_color(item).to_html(false)
	var lines: PackedStringArray = ["[color=#%s]%s[/color]" % [col, item.get("name", "?")]]
	var meta: PackedStringArray = []
	var type := str(item.get("type", ""))
	var types := {
		"weapon": "Waffe",
		"armor": "Rüstung",
		"consumable": "Verbrauchbar",
		"key": "Schlüssel",
		"misc": "Sonstiges"
	}
	meta.append(types.get(type, type))
	var slot := str(item.get("slot", ""))
	if not slot.is_empty():
		meta.append(UiData.slot_name(slot))
	if item.get("two_handed", false):
		meta.append("zweihändig")
	lines.append("[color=#%s]%s[/color]" % [UiPalette.GREY.to_html(false), ", ".join(meta)])
	var dmg: Dictionary = item.get("damage", {}) if item.get("damage") is Dictionary else {}
	if not dmg.is_empty():
		lines.append(
			(
				"Schaden %d–%d %s"
				% [int(dmg.get("min", 0)), int(dmg.get("max", 0)), dmg.get("type", "")]
			)
		)
	lines.append_array(stat_lines(item.get("stats", {}), compare_with.get("stats", {})))
	var req: Dictionary = item.get("requires", {})
	for attr in req:
		lines.append("Benötigt %s %s" % [UiData.attribute_name(attr), req[attr]])
	if item.has("description"):
		lines.append(str(item.description))
	var extra: PackedStringArray = []
	if float(item.get("weight", 0.0)) > 0.0:
		extra.append("Gewicht %s" % UiWidgets.format_amount(float(item.weight)))
	if int(item.get("value", 0)) > 0:
		extra.append("Wert %d Gold" % int(item.value))
	if item.get("quest", false):
		extra.append("Questgegenstand")
	if not extra.is_empty():
		lines.append(", ".join(extra))
	return "\n".join(lines)


## Werte-Zeilen; mit `compare` zusätzlich +/- gegenüber dem ausgerüsteten Item.
static func stat_lines(stats: Dictionary, compare: Dictionary = {}) -> PackedStringArray:
	var out: PackedStringArray = []
	var keys := stats.keys()
	for k in compare:
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		var v := int(stats.get(k, 0))
		var label: String = UiData.DERIVED.get(k, UiData.attribute_name(str(k)))
		var line := "%s %+d" % [label, v]
		if not compare.is_empty():
			var diff := v - int(compare.get(k, 0))
			if diff != 0:
				var c := UiPalette.GREEN if diff > 0 else UiPalette.RED
				line += " [color=#%s](%+d)[/color]" % [c.to_html(false), diff]
		out.append(line)
	return out
