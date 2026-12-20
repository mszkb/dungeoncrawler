class_name UiThemeBuilder
extends RefCounted
## Baut das Projekt-Theme (ui/theme.tres) aus UiPalette.
## Neu erzeugen: godot --headless -s res://scripts/ui/theme_builder_cli.gd
## Zur Laufzeit für die Kontrast-Option: UiThemeBuilder.apply(theme, high_contrast).

const THEME_PATH := "res://ui/theme.tres"
## Pixel-Fonts (Grafik & Audio, CC0, docs/assets.md): Fließtext / Überschriften
const FONT_PATH := "res://assets/fonts/Pixelzone.ttf"
const HEADING_FONT_PATH := "res://assets/fonts/PublicPixel.ttf"
## Pixelzone: font_size 16 = Versalhöhe 8 px, Zeilenhöhe 12 px
const FONT_SIZE := 16
## Godot-Standardfont, falls die Pixel-Fonts fehlen
const FALLBACK_SIZE := 8
const HEADING_SIZE := 8

## Pixelzone hat bei 16 px eine Zeilenhöhe von 15 px; gewünscht sind 12 px (docs/assets.md).
const LINE_TRIM := 3

static var _font: Font
static var _heading_font: Font


## Fließtext-Font (Pixelzone, Zeilenhöhe 12 px) oder null (Standardfont).
static func font() -> Font:
	if _font == null and ResourceLoader.exists(FONT_PATH):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_PATH) as Font
		fv.set_spacing(TextServer.SPACING_TOP, -LINE_TRIM)
		_font = fv
	return _font


## Überschriften-Font (PublicPixel, 8×8-Raster) oder Fließtext-Font.
static func heading_font() -> Font:
	if _heading_font == null and ResourceLoader.exists(HEADING_FONT_PATH):
		_heading_font = load(HEADING_FONT_PATH) as Font
	return _heading_font if _heading_font else font()


## Basisgröße des Fließtexts (16 mit Pixelzone, 8 mit Standardfont).
static func base_size() -> int:
	return FONT_SIZE if font() != null else FALLBACK_SIZE


static func build(high_contrast := false) -> Theme:
	var t := Theme.new()
	apply(t, high_contrast)
	return t


## Schreibt alle Styles in ein bestehendes Theme (so bleiben Referenzen gültig).
static func apply(t: Theme, high_contrast := false) -> void:
	UiPalette.high_contrast = high_contrast
	var txt := UiPalette.text()
	var acc := UiPalette.accent()
	var bg := UiPalette.panel()
	var border := UiPalette.border()
	var fs := base_size()
	t.default_font = font()
	t.default_font_size = fs

	# Panels: dunkler Grund, 1 px Rahmen (Pixel-Look, keine Rundungen)
	t.set_stylebox("panel", "Panel", box(bg, border))
	t.set_stylebox("panel", "PanelContainer", box(bg, border, 3))
	t.set_stylebox("panel", "PopupPanel", box(bg, acc, 3))
	t.set_stylebox("panel", "TooltipPanel", box(UiPalette.bg(), acc, 2))
	t.set_color("font_color", "TooltipLabel", txt)
	t.set_font_size("font_size", "TooltipLabel", fs)

	# Buttons
	var normal := box(UiPalette.INK if not high_contrast else Color.BLACK, border, 2)
	var hover := box(UiPalette.MID if not high_contrast else Color(0.2, 0.2, 0.2), acc, 2)
	var pressed := box(UiPalette.LIGHT if not high_contrast else Color(0.35, 0.35, 0.35), acc, 2)
	var disabled := box(UiPalette.INK, UiPalette.DARK, 2)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = acc
	focus.set_border_width_all(1)
	for type in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("hover_pressed", type, pressed)
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, txt)
		t.set_color("font_hover_color", type, acc)
		t.set_color("font_pressed_color", type, UiPalette.WHITE)
		t.set_color("font_hover_pressed_color", type, UiPalette.WHITE)
		t.set_color("font_focus_color", type, acc)
		t.set_color("font_disabled_color", type, UiPalette.GREY)
		t.set_font_size("font_size", type, fs)
	for type in ["CheckBox", "CheckButton"]:
		var flat := StyleBoxEmpty.new()
		t.set_stylebox("normal", type, flat)
		t.set_stylebox("pressed", type, flat)
		t.set_stylebox("hover", type, flat)
		t.set_stylebox("hover_pressed", type, flat)
	t.set_constant("h_separation", "Button", 2)

	# Text
	for type in ["Label", "RichTextLabel", "LineEdit", "ItemList", "PopupMenu"]:
		t.set_color("font_color", type, txt)
		t.set_font_size("font_size", type, fs)
	t.set_color("default_color", "RichTextLabel", txt)
	for prop in ["normal_font_size", "bold_font_size", "italics_font_size", "mono_font_size"]:
		t.set_font_size(prop, "RichTextLabel", fs)
	t.set_constant("line_spacing", "Label", 0)
	t.set_constant("line_separation", "RichTextLabel", 0)
	t.set_stylebox("normal", "LineEdit", box(UiPalette.bg(), border, 2))
	t.set_stylebox("focus", "LineEdit", box(UiPalette.bg(), acc, 2))
	t.set_stylebox("panel", "ItemList", box(UiPalette.bg(), border, 2))
	t.set_stylebox("panel", "PopupMenu", box(bg, acc, 2))
	t.set_color("font_hover_color", "PopupMenu", acc)

	# Balken (HP/MP/Fortschritt)
	t.set_stylebox("background", "ProgressBar", box(UiPalette.INK, UiPalette.INK, 0))
	t.set_stylebox("fill", "ProgressBar", box(UiPalette.GREEN, UiPalette.GREEN, 0))
	t.set_font_size("font_size", "ProgressBar", fs)
	t.set_color("font_color", "ProgressBar", txt)

	# Slider (Lautstärke): 4 px Spur, Pixel-Griff
	var track := box(UiPalette.INK, border, 0, 1)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", track)
	var filled := box(UiPalette.DARK_RED if not high_contrast else acc, border, 0, 1)
	filled.content_margin_top = 2
	filled.content_margin_bottom = 2
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", UiIcons.get_icon("grabber", acc))
	t.set_icon("grabber_highlight", "HSlider", UiIcons.get_icon("grabber", UiPalette.WHITE))
	t.set_icon("grabber_disabled", "HSlider", UiIcons.get_icon("grabber", UiPalette.GREY))
	# Checkboxen
	for type in ["CheckBox", "CheckButton"]:
		t.set_icon("checked", type, UiIcons.get_icon("check_on", acc))
		t.set_icon("unchecked", type, UiIcons.get_icon("check_off", txt))
		t.set_icon("checked_disabled", type, UiIcons.get_icon("check_on", UiPalette.GREY))
		t.set_icon("unchecked_disabled", type, UiIcons.get_icon("check_off", UiPalette.GREY))

	# Scrollbars schmal
	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, box(UiPalette.INK, UiPalette.INK, 0, 0))
		t.set_stylebox("grabber", type, box(border, border, 0, 0))
		t.set_stylebox("grabber_highlight", type, box(acc, acc, 0, 0))
		t.set_stylebox("grabber_pressed", type, box(acc, acc, 0, 0))

	# Tabs
	t.set_stylebox("tab_selected", "TabBar", box(UiPalette.MID, acc, 2))
	t.set_stylebox("tab_unselected", "TabBar", box(UiPalette.INK, border, 2))
	t.set_stylebox("tab_hovered", "TabBar", box(UiPalette.DARK, acc, 2))
	t.set_color("font_selected_color", "TabBar", acc)
	t.set_color("font_unselected_color", "TabBar", txt)
	t.set_font_size("font_size", "TabBar", fs)
	for prop in ["tab_selected", "tab_unselected", "tab_hovered"]:
		t.set_stylebox(prop, "TabContainer", t.get_stylebox(prop, "TabBar"))
	t.set_stylebox("panel", "TabContainer", box(bg, border, 4))
	t.set_color("font_selected_color", "TabContainer", acc)
	t.set_color("font_unselected_color", "TabContainer", txt)
	t.set_color("font_hovered_color", "TabContainer", acc)
	t.set_font_size("font_size", "TabContainer", fs)

	# Separatoren
	t.set_constant("separation", "VBoxContainer", 2)
	t.set_constant("separation", "HBoxContainer", 2)
	t.set_constant("h_separation", "GridContainer", 2)
	t.set_constant("v_separation", "GridContainer", 2)


## 1-px-Rahmen-Stylebox. `margin` = Innenabstand des Inhalts.
static func box(fill: Color, border: Color, margin := 2, border_width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_content_margin_all(margin)
	s.anti_aliasing = false
	return s
