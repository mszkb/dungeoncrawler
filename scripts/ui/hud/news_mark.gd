class_name UiNewsMark
extends Control
## Siegel am Buch-Knopf: Zahl der Einträge, die ins Forscherbuch kamen, seit es zuletzt
## offen war (Research.news_count). Ein neuer Eintrag lässt den Knopf kurz glimmen, sobald
## er zu sehen ist, dazu ein leiser Ton. Verschwindet beim Aufschlagen des Buchs.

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
	queue_redraw()


## Läuft nur, solange der Knopf zu sehen ist: Nach einem Gespräch glimmt er also noch.
func _process(delta: float) -> void:
	if _glow > 0.0 and is_visible_in_tree():
		_glow = maxf(0.0, _glow - delta)
		queue_redraw()


func label() -> String:
	return str(count) if count < 10 else "9+"


func _draw() -> void:
	if _glow > 0.0:
		var a := minf(1.0, _glow) * (0.55 + 0.45 * sin(_glow * 5.0))
		draw_rect(
			Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(UiPalette.accent(), a), false, 1.0
		)
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.accent(), a * 0.15))
	var c := Vector2(size.x - RADIUS - 3, size.y / 2.0)
	draw_circle(c, RADIUS, UiPalette.INK)
	draw_circle(c, RADIUS - 1, UiPalette.DARK_RED)
	var font := get_theme_font("font", "Label")
	var fs := 10
	var w := font.get_string_size(label(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	draw_string(font, Vector2(c.x - w / 2.0, y), label(), 0, -1, fs, UiPalette.WHITE)
