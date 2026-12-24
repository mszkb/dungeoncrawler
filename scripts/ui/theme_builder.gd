class_name UiThemeBuilder
extends RefCounted
## Baut das Projekt-Theme (ui/theme.tres) aus UiPalette.
## Neu erzeugen: godot --headless -s res://scripts/ui/theme_builder_cli.gd
## Zur Laufzeit für die Kontrast-Option: UiThemeBuilder.apply(theme, high_contrast).

const THEME_PATH := "res://ui/theme.tres"
## Schrift (docs/style-guide.md „Schrift“): Alegreya, Fließtext / Überschriften.
## Glatte Schrift, wird in voller Fensterauflösung gezeichnet (stretch mode canvas_items).
const FONT_PATH := "res://assets/fonts/Alegreya-SemiBold.ttf"
const HEADING_FONT_PATH := "res://assets/fonts/Alegreya-ExtraBold.ttf"
## font_size 12 = Versalhöhe knapp 8 px, Zeilenhöhe 12 px
const FONT_SIZE := 12
## Godot-Standardfont, falls die Schriften fehlen
const FALLBACK_SIZE := 8
const HEADING_SIZE := 15

## Von der Zeilenhöhe der Schriftdatei abgezogen (oben, unten), damit 12 px bleiben.
const LINE_TRIM := Vector2i(4, 2)
## Gleich hohe und gleich breite Ziffern statt der Mediävalziffern von Alegreya
const DIGITS := {"lnum": 1, "tnum": 1}

static var _font: Font
static var _heading_font: Font


## Fließtext-Font (Zeilenhöhe 12 px) oder null (Standardfont).
static func font() -> Font:
	if _font == null:
		_font = _load_font(FONT_PATH)
	return _font


## Überschriften-Font (fetter Schnitt) oder Fließtext-Font.
static func heading_font() -> Font:
	if _heading_font == null:
		_heading_font = _load_font(HEADING_FONT_PATH)
	return _heading_font if _heading_font else font()


static func _load_font(path: String) -> Font:
	if not ResourceLoader.exists(path):
		return null
	var fv := FontVariation.new()
	fv.base_font = load(path) as Font
	fv.opentype_features = DIGITS
	fv.set_spacing(TextServer.SPACING_TOP, -LINE_TRIM.x)
	fv.set_spacing(TextServer.SPACING_BOTTOM, -LINE_TRIM.y)
	return fv


## Basisgröße des Fließtexts (12 mit Alegreya, 8 mit Standardfont).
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

	_apply_variations(t, high_contrast)
	_apply_stone_button(t)

	# Separatoren
	t.set_constant("separation", "VBoxContainer", 2)
	t.set_constant("separation", "HBoxContainer", 2)
	t.set_constant("h_separation", "GridContainer", 2)
	t.set_constant("v_separation", "GridContainer", 2)


## Flacher Button mit Symbol (Steinknöpfe unter dem Bücherregal): wie Button, schmaler Innenrand.
static func _apply_stone_button(t: Theme) -> void:
	t.set_type_variation("StoneButton", "Button")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBox = t.get_stylebox(state, "Button").duplicate()
		sb.set_content_margin_all(2)
		t.set_stylebox(state, "StoneButton", sb)


## Theme-Typvarianten für Elemente mit eigenem Aussehen (#80). Ohne Skin-Textur sehen
## sie aus wie vorher (gleiche Farben wie die früheren eigenen StyleBoxen); mit Textur
## (data/ui/skin.tres) werden sie zu 9-Slice-StyleBoxTexture. Hoher Kontrast: nie Texturen.
static func _apply_variations(t: Theme, high_contrast: bool) -> void:
	var skin: UiSkin = null if high_contrast else UiSkin.current()
	var bg := UiPalette.panel()
	var border := UiPalette.border()
	var acc := UiPalette.accent()
	# [Variante, Basistyp, StyleBox-Name, Skin-Schlüssel, Rückfall]
	var dialog := box(Color(0.180392, 0.133333, 0.184314, 0.94), Color("977c5f"), 2, 2)
	var portrait := box(Color("3e3546"), Color("c7b08b"), 2, 1)
	var specs := [
		["WindowFrame", "PanelContainer", "panel", "window", box(bg, border, 3)],
		["TitleBar", "PanelContainer", "panel", "title_bar", StyleBoxEmpty.new()],
		["ViewFrame", "Panel", "panel", "view_frame", box(bg, border)],
		["BottomFrame", "Panel", "panel", "panel", box(bg, border)],
		["LogFrame", "Panel", "panel", "panel", box(bg, border)],
		["DialogBox", "Panel", "panel", "dialog_box", dialog],
		["PortraitFrame", "Panel", "panel", "portrait_frame", portrait],
		["SlotFrame", "Panel", "panel", "slot_frame", box(bg, border)],
		["CombatPanel", "Panel", "panel", "combat_panel", box(Color("2e222fdd"), Color("3e3546"))],
		[
			"CombatPanelSolid",
			"Panel",
			"panel",
			"combat_panel",
			box(Color("2e222f"), Color("3e3546"))
		],
		[
			"CombatPanelActive",
			"Panel",
			"panel",
			"combat_panel",
			box(Color("2e222f"), Color("f9c22b"))
		],
	]
	for spec: Array in specs:
		t.set_type_variation(spec[0], spec[1])
		# Innenabstand wie beim Rückfall, damit das Layout mit Skin gleich bleibt
		var fallback: StyleBox = spec[4]
		var cm := int(fallback.content_margin_left) if fallback.content_margin_left >= 0 else -1
		var tex_box: StyleBox = skin.style_for(spec[3], cm) if skin else null
		if skin and spec[0] == "CombatPanelActive":
			tex_box = _active_combat_box(skin, cm)
		t.set_stylebox(spec[2], spec[0], tex_box if tex_box else fallback)
	# Durchgehender Grund hinter dem Spielrahmen (UiGameFrame), ohne eigenen Rand
	t.set_type_variation("FrameGround", "Panel")
	t.set_stylebox("panel", "FrameGround", _ground_box(skin))
	# Felder im Spielrahmen ohne eigenen Rand; aktives Feld mit weichem Goldschimmer
	var inset := StyleBoxEmpty.new()
	inset.set_content_margin_all(5)
	inset.content_margin_top = 3
	inset.content_margin_bottom = 3
	t.set_type_variation("FrameInset", "PanelContainer")
	t.set_stylebox("panel", "FrameInset", inset)
	t.set_type_variation("FieldInset", "Panel")
	t.set_stylebox("panel", "FieldInset", inset)
	t.set_type_variation("FieldActive", "Panel")
	t.set_stylebox("panel", "FieldActive", _glow_box(acc, high_contrast))
	# Buttons und Grund-Panels mit Skin-Texturen (sonst bleiben die Flat-Boxen von oben)
	if skin:
		var map := {
			"normal": "button_normal",
			"hover": "button_hover",
			"pressed": "button_pressed",
			"hover_pressed": "button_pressed",
			"disabled": "button_disabled",
		}
		for state: String in map:
			var sb := skin.style_for(map[state], 2)
			if sb:
				# schmale Buttons: Text nicht am Rahmen
				sb.content_margin_left = 5
				sb.content_margin_right = 5
				t.set_stylebox(state, "Button", sb)
				t.set_stylebox(state, "OptionButton", sb)
		var panel_sb := skin.style_for("panel")
		if panel_sb:
			t.set_stylebox("panel", "Panel", panel_sb)
			t.set_stylebox("panel", "PanelContainer", panel_sb)
		var le := skin.style_for("line_edit", 2)
		if le:
			t.set_stylebox("normal", "LineEdit", le)
	# Kampf: aktive Einheit mit Akzentrahmen bleibt auch mit Skin erkennbar
	if t.get_stylebox("panel", "CombatPanelActive") is StyleBoxFlat:
		(t.get_stylebox("panel", "CombatPanelActive") as StyleBoxFlat).border_color = acc


## Steingrund: gekachelte Textur oder einfarbig.
static func _ground_box(skin: UiSkin) -> StyleBox:
	if skin == null or skin.frame_ground == null:
		return box(UiPalette.bg(), UiPalette.bg(), 0, 0)
	var s := StyleBoxTexture.new()
	s.texture = skin.frame_ground
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s


## Aktives Feld: Schimmer, der zu den Seiten ausläuft (Hoher Kontrast: klarer Rahmen).
static func _glow_box(col: Color, high_contrast: bool) -> StyleBox:
	if high_contrast:
		return box(UiPalette.bg(), col, 0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), Color(col, 0.28), Color(col, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 112
	tex.height = 1
	var s := StyleBoxTexture.new()
	s.texture = tex
	return s


## Aktive Kampf-Einheit: eigene Textur oder die normale, goldgetönt; null ohne Skin-Textur.
static func _active_combat_box(skin: UiSkin, content_margin: int) -> StyleBox:
	var sb := skin.style_for("combat_panel_active", content_margin)
	if sb:
		return sb
	sb = skin.style_for("combat_panel", content_margin)
	if sb:
		sb.modulate_color = skin.active_tint
	return sb


## 1-px-Rahmen-Stylebox. `margin` = Innenabstand des Inhalts.
static func box(fill: Color, border: Color, margin := 2, border_width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_content_margin_all(margin)
	s.anti_aliasing = false
	return s
