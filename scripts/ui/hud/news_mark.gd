class_name UiNewsMark
extends Control
## Siegel am Buch (UiShortcutButton): Zahl der Einträge, die ins Forscherbuch kamen, seit
## es zuletzt offen war (Research.news_count). Ein neuer Eintrag lässt das Buch kurz glimmen, sobald
## es zu sehen ist, dazu ein leiser Ton. Verschwindet beim Aufschlagen des Buchs.

const SOUND := "quest_update"
const GLOW_SECONDS := 4.0
const RADIUS := 7.0

var count := 0
var _glow := 0.0


func _init() -> void:
	name = "NewsMark"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	Research.news_changed.connect(_on_news_changed)
	count = Research.news_count()
	visible = count > 0


func _on_news_changed(added: bool) -> void:
	count = Research.news_count()
	visible = count > 0
	if added:
		_glow = GLOW_SECONDS
		Audio.ui(SOUND, -8.0)
	elif count == 0:
		_glow = 0.0
		_set_book_glow(0.0)
	queue_redraw()


## Läuft nur, solange das Buch zu sehen ist.
func _process(delta: float) -> void:
	if _glow > 0.0 and is_visible_in_tree():
		_glow = maxf(0.0, _glow - delta)
		_set_book_glow(minf(1.0, _glow) * (0.55 + 0.45 * cos((GLOW_SECONDS - _glow) * 5.0)))


func _set_book_glow(strength: float) -> void:
	var book := get_parent() as UiShortcutButton
	if book:
		book.glow = strength


func label() -> String:
	return str(count) if count < 10 else "9+"


func _draw() -> void:
	var c := Vector2(size.x - RADIUS - 2, RADIUS + 2)
	draw_circle(c, RADIUS, UiPalette.INK)
	draw_circle(c, RADIUS - 1, UiPalette.DARK_RED)
	var font := get_theme_font("font", "Label")
	var fs := 10
	var w := font.get_string_size(label(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	draw_string(font, Vector2(c.x - w / 2.0, y), label(), 0, -1, fs, UiPalette.WHITE)
