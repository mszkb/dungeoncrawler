class_name UiCreditsScreen
extends UiScreen
## Credits (#21): Asset-Lizenzen aus CREDITS.md (einfaches Markdown -> BBCode).

const CREDITS_PATH := "res://CREDITS.md"

var _text: RichTextLabel


func build() -> void:
	var root := make_window("Credits", Rect2(24, 12, 432, 246))
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.focus_mode = Control.FOCUS_ALL
	root.add_child(_text)


func refresh() -> void:
	_text.text = markdown_to_bbcode(load_credits())


static func load_credits() -> String:
	if FileAccess.file_exists(CREDITS_PATH):
		return FileAccess.get_file_as_string(CREDITS_PATH)
	return "# Credits\n\nSiehe CREDITS.md im Projektverzeichnis."


## Sehr kleiner Markdown-Konverter: Überschriften, Tabellen, Listen, **fett**, `code`.
static func markdown_to_bbcode(md: String) -> String:
	var out: PackedStringArray = []
	var gold := UiPalette.GOLD.to_html(false)
	var grey := UiPalette.MUTED.to_html(false)
	var bold := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	var code := RegEx.create_from_string("`([^`]+)`")
	var link := RegEx.create_from_string("\\[([^\\]]+)\\]\\(([^)]+)\\)")
	for raw in md.split("\n"):
		var line := link.sub(raw.strip_edges(), "$1", true).replace("[", "[lb]")
		if line.begins_with("|"):
			if line.replace("|", "").replace("-", "").replace(" ", "").is_empty():
				continue
			var cells := Array(line.trim_prefix("|").trim_suffix("|").split("|"))
			line = " · ".join(cells.map(func(c: String) -> String: return c.strip_edges()))
		elif line.begins_with("#"):
			line = "[color=#%s]%s[/color]" % [gold, line.lstrip("# ")]
		elif line.begins_with("- "):
			line = " • " + line.substr(2)
		line = bold.sub(line, "[b]$1[/b]", true)
		line = code.sub(line, "[color=#%s]$1[/color]" % grey, true)
		out.append(line)
	return "\n".join(out)
