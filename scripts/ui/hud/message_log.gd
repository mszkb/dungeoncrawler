class_name UiMessageLog
extends RichTextLabel
## Nachrichten-Log (#17): Events.message_logged, farbig nach Kategorie, scrollbar
## (Mausrad), max. HISTORY Zeilen.

const HISTORY := 200
const COLORS := {
	"info": UiPalette.TEXT,
	"combat": UiPalette.RED,
	"loot": UiPalette.GOLD,
	"dialog": UiPalette.BLUE,
	"system": UiPalette.GREY,
	"warning": UiPalette.ORANGE,
}

var lines: Array[String] = []


func _init() -> void:
	bbcode_enabled = true
	scroll_active = true
	scroll_following = true
	selection_enabled = false
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	add_to_group(&"ui_text_size")
	Events.message_logged.connect(add_message)
	Events.player_bumped.connect(_on_bumped)
	apply_text_size()


func apply_text_size() -> void:
	var s := UiSettings.text_size()
	add_theme_font_size_override("normal_font_size", s)


func add_message(msg: String, category: String = "info") -> void:
	var col: Color = COLORS.get(category, UiPalette.TEXT)
	if UiPalette.high_contrast and category == "info":
		col = Color.WHITE
	lines.append("[color=#%s]%s[/color]" % [col.to_html(false), _escape(msg)])
	if lines.size() > HISTORY:
		lines = lines.slice(lines.size() - HISTORY)
	text = "\n".join(lines)


func clear_log() -> void:
	lines.clear()
	text = ""


func _on_bumped(_p: Vector2i, _d: int, reason: String) -> void:
	match reason:
		"door":
			add_message("Eine geschlossene Tür.", "info")
		"grate":
			add_message("Ein Gitter versperrt den Weg.", "info")


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
