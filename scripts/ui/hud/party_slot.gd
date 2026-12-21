class_name UiPartySlot
extends Control
## Ein Charakter in der Party-Leiste: Portrait, Name, HP/MP-Balken, Statusicons.
## Klick wählt den Charakter (öffnet Charakterbogen), Tooltip zeigt Details.

signal selected(index: int)

const PORTRAIT := 32
const BAR_H := 4
const PAD := 4.0
const SIZE := Vector2(112, 80)

## 64er-Porträts auf Slotgröße gemittelt (Nearest würde jedes zweite Pixel verwerfen).
static var _small: Dictionary = {}

var index := -1
var character: Object = null
var highlighted := false
## Im Kampf zeigt die Kampf-UI TP/MP über dem Slot; der Slot lässt sie dann weg.
var bars_visible := true:
	set(value):
		bars_visible = value
		queue_redraw()


func _init() -> void:
	add_to_group(&"ui_redraw")
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func set_character(c: Object) -> void:
	character = c
	tooltip_text = _tooltip()
	queue_redraw()


func _make_custom_tooltip(for_text: String) -> Object:
	return UiTooltip.build(for_text) if not for_text.is_empty() else null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and index >= 0:
			selected.emit(index)
			accept_event()
	elif event.is_action_pressed(&"ui_accept") and index >= 0:
		selected.emit(index)
		accept_event()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var fs := UiThemeBuilder.base_size()
	# Kein eigener Rahmen und Grund: die Säule dahinter (UiGameGround) läuft durch
	if has_focus() or highlighted:
		draw_style_box(get_theme_stylebox("panel", &"FieldActive"), Rect2(Vector2.ZERO, size))
	if character == null:
		return
	var alive: bool = character.is_alive()
	# Portrait
	var pr := Rect2(PAD, PAD, PORTRAIT, PORTRAIT)
	draw_rect(pr.grow(1), UiPalette.INK)
	var tex: Texture2D = (
		character.get_portrait()
		if character.has_method("get_portrait")
		else character.get("portrait")
	)
	if tex:
		draw_texture_rect(
			_slot_texture(tex), pr, false, Color.WHITE if alive else Color(0.4, 0.4, 0.4)
		)
	else:
		var col := UiWidgets.class_color(str(character.class_id))
		draw_rect(pr, col if alive else UiPalette.DARK)
		var initial := str(character.display_name).left(1).to_upper()
		draw_string(
			UiThemeBuilder.heading_font(),
			Vector2(pr.position.x, pr.position.y + 24),
			initial,
			HORIZONTAL_ALIGNMENT_CENTER,
			PORTRAIT,
			16,
			UiPalette.TEXT
		)
	if not alive:
		draw_line(pr.position, pr.end, UiPalette.RED, 1.0)
		draw_line(Vector2(pr.end.x, pr.position.y), Vector2(pr.position.x, pr.end.y), UiPalette.RED)
	# Name, Klasse/Stufe, Status rechts neben dem Portrait
	var x0 := PAD + PORTRAIT + 4.0
	var tw := size.x - x0 - PAD
	var name_col := UiPalette.text() if alive else UiPalette.GREY
	draw_string(
		font,
		Vector2(x0, 12),
		str(character.display_name),
		HORIZONTAL_ALIGNMENT_LEFT,
		tw,
		fs,
		name_col
	)
	var info := "%s %d" % [UiData.class_name_of(character), int(character.level)]
	draw_string(font, Vector2(x0, 24), info, HORIZONTAL_ALIGNMENT_LEFT, tw, fs, UiPalette.MUTED)
	var sx := x0
	var effects: Dictionary = character.get("status") if character.get("status") else {}
	for effect_id: String in effects:
		var st := UiPalette.status_info(effect_id)
		draw_rect(Rect2(sx, 29, 6, 6), st[0])
		sx += 8.0
	if not alive:
		draw_string(font, Vector2(sx, 36), "tot", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.RED)
	if UiCharacterScreen.unspent_points(character) > 0:
		draw_string(
			font,
			Vector2(size.x - PAD - 8, 36),
			"+",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fs,
			UiPalette.GOLD
		)
	if not bars_visible:
		return
	# TP/MP: Zahl über dem Balken
	var bw := size.x - 2.0 * PAD
	_value_line(48, "TP", int(character.hp), int(character.hp_max))
	_bar(Vector2(PAD, 51), bw, int(character.hp), int(character.hp_max), UiPalette.RED)
	if int(character.mp_max) > 0:
		_value_line(66, "MP", int(character.mp), int(character.mp_max))
		_bar(Vector2(PAD, 69), bw, int(character.mp), int(character.mp_max), UiPalette.BLUE)


static func _slot_texture(tex: Texture2D) -> Texture2D:
	if tex.get_width() != PORTRAIT * 2 or tex.get_height() != PORTRAIT * 2:
		return tex
	if not _small.has(tex):
		var img := tex.get_image()
		if img == null or img.is_compressed():
			return tex
		img.shrink_x2()
		_small[tex] = ImageTexture.create_from_image(img)
	return _small[tex]


func _value_line(y: float, label: String, v: int, vmax: int) -> void:
	var font := get_theme_default_font()
	var fs := UiThemeBuilder.base_size()
	draw_string(font, Vector2(PAD, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.MUTED)
	draw_string(
		font,
		Vector2(PAD, y),
		"%d/%d" % [v, vmax],
		HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - 2.0 * PAD,
		fs,
		UiPalette.text()
	)


func _bar(pos: Vector2, w: float, v: int, vmax: int, col: Color) -> void:
	draw_rect(Rect2(pos, Vector2(w, BAR_H)), UiPalette.INK)
	if vmax > 0 and v > 0:
		var fw := maxf(1.0, floorf(w * clampf(float(v) / vmax, 0.0, 1.0)))
		var c := col
		if float(v) / vmax <= 0.25:
			c = c.lightened(0.25) if Time.get_ticks_msec() % 1000 < 500 else c
		draw_rect(Rect2(pos, Vector2(fw, BAR_H)), c)


func _tooltip() -> String:
	if character == null:
		return ""
	var c := character
	var lines: PackedStringArray = [
		"[color=#%s]%s[/color]" % [UiPalette.GOLD.to_html(false), c.display_name],
		(
			"%s, Stufe %d (%s)"
			% [UiData.class_name_of(c), int(c.level), "vorne" if int(c.row) == 0 else "hinten"]
		),
		"TP %d/%d" % [int(c.hp), int(c.hp_max)],
	]
	if int(c.mp_max) > 0:
		lines.append("MP %d/%d" % [int(c.mp), int(c.mp_max)])
	var effects: Dictionary = c.get("status") if c.get("status") else {}
	for effect_id: String in effects:
		var info := UiPalette.status_info(effect_id)
		var turns := (
			int(effects[effect_id].get("turns", 0)) if effects[effect_id] is Dictionary else 0
		)
		lines.append("[color=#%s]%s[/color] (%d Runden)" % [info[0].to_html(false), info[2], turns])
	return "\n".join(lines)
