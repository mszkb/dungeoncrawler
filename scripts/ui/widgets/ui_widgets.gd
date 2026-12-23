class_name UiWidgets
extends RefCounted
## Kleine Fabrikfunktionen für einheitliche Controls (Theme: ui/theme.tres).


static func label(text: String, color := Color(0, 0, 0, 0), size := 0) -> Label:
	var l := Label.new()
	l.text = text
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l


## Überschrift im fetten Schnitt (UiThemeBuilder.heading_font)
static func heading(
	text: String, color := Color(0, 0, 0, 0), size := UiThemeBuilder.HEADING_SIZE
) -> Label:
	var l := label(text, color, size)
	var f := UiThemeBuilder.heading_font()
	if f:
		l.add_theme_font_override("font", f)
	return l


static func button(text: String, on_pressed: Callable = Callable(), tip := "") -> UiButton:
	var b := UiButton.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	if not tip.is_empty():
		b.tooltip_text = tip
	b.pressed.connect(func() -> void: sound("ui_click"))
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	return b


## UI-Sound über Audio.ui(id) (Bereich Grafik & Audio), still wenn nicht vorhanden.
static func sound(sfx_id: String) -> void:
	var audio := UiData.autoload("Audio")
	if audio and audio.has_method("ui"):
		audio.call("ui", sfx_id)


## Farbiger Balken (HP/MP/Fortschritt) ohne Text.
static func bar(fill: Color, height := 3) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, height)
	p.add_theme_stylebox_override("fill", UiThemeBuilder.box(fill, fill, 0, 0))
	p.add_theme_stylebox_override(
		"background", UiThemeBuilder.box(UiPalette.INK, UiPalette.INK, 0, 0)
	)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func separator() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 2)
	return s


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Platzhalter-Portrait: Farbe nach Klasse + Initiale.
static func class_color(class_id: String) -> Color:
	match class_id:
		"warrior":
			return UiPalette.DARK_RED
		"mage":
			return UiPalette.DARK_BLUE
		"cleric":
			return UiPalette.PAPER
		"rogue":
			return UiPalette.DARK_GREEN
	return UiPalette.MID


static func format_amount(v: float) -> String:
	if absf(v) >= 1000000.0:
		return "%.1fM" % (v / 1000000.0)
	if absf(v) >= 10000.0:
		return "%.1fk" % (v / 1000.0)
	if absf(v) >= 100.0 or absf(v - roundf(v)) < 0.005:
		return str(int(roundf(v)))
	if absf(v) < 1.0:
		return ("%.2f" % v).rstrip("0").replace(".", ",")
	return ("%.1f" % v).replace(".", ",")


static func format_duration(seconds: int) -> String:
	var h := seconds / 3600
	var m := (seconds % 3600) / 60
	if h > 0:
		return "%d Std. %d Min." % [h, m]
	if m > 0:
		return "%d Min." % m
	return "%d Sek." % seconds
