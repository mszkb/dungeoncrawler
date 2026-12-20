class_name UiOfflineReport
extends UiScreen
## „Willkommen zurück“-Dialog (#22) für Events.idle_report_ready(report).
## Erwartetes Format (tolerant): {"seconds": int, "gains": {res: Menge},
## "events": [String]} – alternativ "resources"/"lines"/"messages".

var report: Dictionary = {}

var _text: UiTypewriter


func build() -> void:
	var root := make_window("Willkommen zurück!", Rect2(110, 40, 260, 180))
	_text = UiTypewriter.new()
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_text)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(hb)
	var ok := UiWidgets.button("Weiter", close)
	ok.name = "Ok"
	hb.add_child(ok)


func show_report(p_report: Dictionary) -> void:
	report = p_report
	_text.show_text(report_text(report))


static func report_text(r: Dictionary) -> String:
	var lines: PackedStringArray = []
	# Idle liefert fertige deutsche Zeilen ("lines") inkl. Gewinnen -> direkt anzeigen
	if r.get("lines") is Array and not (r.lines as Array).is_empty():
		for l: Variant in r.lines:
			lines.append(str(l).replace("[", "[lb]"))
		if str(r.get("clock_warning", "")) != "":
			lines.append(
				(
					"[color=#%s]Die Systemuhr wirkt verstellt.[/color]"
					% UiPalette.ORANGE.to_html(false)
				)
			)
		return "\n".join(lines)
	var secs := int(r.get("seconds", r.get("offline_seconds", 0)))
	if secs > 0:
		lines.append("Ihr wart %s fort." % UiWidgets.format_duration(secs))
	var gains: Dictionary = r.get("gains", r.get("resources", {}))
	if not gains.is_empty():
		lines.append(
			"[color=#%s]Eure Basis hat erwirtschaftet:[/color]" % UiPalette.GOLD.to_html(false)
		)
		for res: String in gains:
			var v := float(gains[res])
			if v != 0.0:
				lines.append("  +%s %s" % [UiWidgets.format_amount(v), UiData.resource_name(res)])
	for key in ["events", "messages"]:
		for e: Variant in r.get(key, []):
			lines.append("• " + str(e))
	if lines.is_empty():
		lines.append("In eurer Abwesenheit ist nichts geschehen.")
	return "\n".join(lines)
