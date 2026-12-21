class_name UiTitleMenu
extends UiScreen
## Titelbildschirm (#21): Fortsetzen / Neues Spiel / Laden / Basis / Optionen /
## Credits / Beenden. Die Aktionen meldet er per Signal an den Spielablauf (Main).

signal continue_requested
signal new_game_requested
signal load_requested
signal idle_requested
signal options_requested
signal credits_requested
signal quit_requested

## Titelbild (#80, 640×360); fehlt es, zeichnet das Menü die alten Kerkerbögen.
const BACKGROUND := "res://assets/gfx/ui/title_bg.png"
## Spalte für Titel und Buttons (links, das Tor im Bild steht rechts)
const COLUMN_X := 16.0
const COLUMN_W := 368.0

var _continue: Button
var _version: Label


func _init() -> void:
	super._init()
	dim_alpha = 1.0
	close_on_cancel = false


func build() -> void:
	var bg := ColorRect.new()
	bg.color = UiPalette.INK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var has_bg := ResourceLoader.exists(BACKGROUND)
	if has_bg:
		_add_background()
	# Deko: Kerkerbögen aus Rechtecken (nur ohne Titelbild)
	var deco := Control.new()
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.draw.connect(_draw_deco.bind(deco, has_bg))
	add_child(deco)
	var col_x := COLUMN_X if has_bg else 0.0
	var col_w := COLUMN_W if has_bg else 640.0
	var title := UiWidgets.heading("DUNGEON CRAWLER", UiPalette.GOLD, 24)
	title.position = Vector2(col_x, 50)
	title.size = Vector2(col_w, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", UiPalette.DARK_RED)
	title.add_theme_constant_override("outline_size", 2)
	add_child(title)
	var sub := UiWidgets.label("Wald · Keller · Gewölbe", UiPalette.PAPER)
	sub.position = Vector2(col_x, 84)
	sub.size = Vector2(col_w, 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	var vb := VBoxContainer.new()
	vb.name = "Buttons"
	vb.position = Vector2(col_x + (col_w - 140.0) / 2.0, 120)
	vb.custom_minimum_size = Vector2(140, 0)
	vb.add_theme_constant_override("separation", 3)
	add_child(vb)
	_continue = _add(vb, "Fortsetzen", continue_requested)
	_add(vb, "Neues Spiel", new_game_requested)
	_add(vb, "Laden", load_requested)
	_add(vb, "Basis", idle_requested)
	_add(vb, "Optionen", options_requested)
	_add(vb, "Credits", credits_requested)
	_add(vb, "Beenden", quit_requested)
	var hint := UiWidgets.label("Pfeiltasten + Enter oder Maus", UiPalette.MID)
	hint.position = Vector2(6, 342)
	add_child(hint)
	# Hinweiszeile fürs Spiel (Tasten aus der InputMap, damit sie bei Umbelegung stimmen)
	var tip := UiWidgets.label(tip_text(), UiPalette.MID)
	tip.name = "Tip"
	tip.position = Vector2(0, 322)
	tip.size = Vector2(640, 16)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tip)
	# Version unten rechts (Quelle: Git-Tag via build_info.json, siehe docs/releases.md)
	_version = UiWidgets.label("", UiPalette.MID)
	_version.name = "Version"
	_version.position = Vector2(434, 342)
	_version.size = Vector2(200, 10)
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_version)


func _add(vb: VBoxContainer, text: String, sig: Signal) -> Button:
	var b := UiWidgets.button(text, func() -> void: sig.emit())
	b.name = text.replace(" ", "")
	b.custom_minimum_size = Vector2(140, 18)
	vb.add_child(b)
	return b


func refresh() -> void:
	_continue.visible = latest_save_slot() >= 0
	_version.text = BuildInfo.display_version()


## „Im Spiel: Leertaste/F = Benutzen · F1 = Hilfe“ mit den aktuell belegten Tasten.
static func tip_text() -> String:
	var use := _all_keys(&"interact")
	var help := _all_keys(&"show_controls")
	var parts := PackedStringArray()
	if not use.is_empty():
		parts.append("%s = Benutzen" % use)
	if not help.is_empty():
		parts.append("%s = Hilfe" % help)
	return "Im Spiel: " + " · ".join(parts) if not parts.is_empty() else ""


## Alle Tastatur-Tasten einer Action, z. B. "Leertaste/F".
static func _all_keys(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	var names := PackedStringArray()
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			names.append(UiInputHints.event_name(ev))
	return "/".join(names)


## Neuester belegter Speicherplatz (-1 wenn keiner).
static func latest_save_slot() -> int:
	var best := -1
	var best_ts := 0
	for slot in range(0, UiSaveSlots.SLOT_COUNT):
		var ts := SaveSystem.get_save_timestamp(slot)
		if ts > best_ts:
			best_ts = ts
			best = slot
	return best


## Titelbild plus Abdunklung links (Lesbarkeit von Titel und Buttons).
func _add_background() -> void:
	var img := TextureRect.new()
	img.name = "Background"
	img.texture = load(BACKGROUND)
	img.set_anchors_preset(Control.PRESET_FULL_RECT)
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(img)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.62))
	g.set_color(1, Color(0, 0, 0, 0.0))
	g.add_point(0.55, Color(0, 0, 0, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 1
	var shade := TextureRect.new()
	shade.texture = gt
	shade.position = Vector2.ZERO
	shade.size = Vector2(420, 360)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _draw_deco(c: Control, has_bg := false) -> void:
	if has_bg:
		# nur die Fußleiste für Hinweis/Version
		c.draw_rect(Rect2(0, 318, 640, 42), Color(0, 0, 0, 0.55))
		return
	var col := UiPalette.DARK
	for i in 5:
		var w := 480.0 - i * 80.0
		var h := 310.0 - i * 54.0
		var r := Rect2((640.0 - w) / 2.0, 360.0 - h, w, h)
		c.draw_rect(r, col.darkened(i * 0.12), false, 1.0)
	c.draw_rect(Rect2(0, 336, 640, 24), UiPalette.DARK.darkened(0.3))
