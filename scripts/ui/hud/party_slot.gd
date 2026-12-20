class_name UiPartySlot
extends Control
## Ein Charakter in der Party-Leiste: Portrait, Name, HP/MP-Balken, Statusicons.
## Klick wählt den Charakter (öffnet Charakterbogen), Tooltip zeigt Details.

signal selected(index: int)

const PORTRAIT := 22
const BAR_H := 3

var index := 0
var character: Object = null
var highlighted := false


func _init() -> void:
	add_to_group(&"ui_redraw")
	custom_minimum_size = Vector2(144, 24)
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
		if event.button_index == MOUSE_BUTTON_LEFT:
			selected.emit(index)
			accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		selected.emit(index)
		accept_event()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var fs := UiThemeBuilder.base_size()
	var frame := UiPalette.accent() if has_focus() or highlighted else UiPalette.border()
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.panel())
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame, false, 1.0)
	if character == null:
		draw_string(
			font, Vector2(4, 15), "– leer –", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.GREY
		)
		return
	var alive: bool = character.is_alive()
	# Portrait
	var pr := Rect2(1, 1, PORTRAIT, PORTRAIT)
	var tex: Texture2D = (
		character.get_portrait()
		if character.has_method("get_portrait")
		else character.get("portrait")
	)
	if tex:
		draw_texture_rect(tex, pr, false, Color.WHITE if alive else Color(0.4, 0.4, 0.4))
	else:
		var col := UiWidgets.class_color(str(character.class_id))
		draw_rect(pr, col if alive else UiPalette.DARK)
		var initial := str(character.display_name).left(1).to_upper()
		draw_string(
			UiThemeBuilder.heading_font(),
			Vector2(4, 19),
			initial,
			HORIZONTAL_ALIGNMENT_CENTER,
			16,
			16,
			UiPalette.TEXT
		)
	if not alive:
		draw_line(pr.position, pr.end, UiPalette.RED, 1.0)
		draw_line(Vector2(pr.end.x, pr.position.y), Vector2(pr.position.x, pr.end.y), UiPalette.RED)
	# Name + Reihe
	var x0 := PORTRAIT + 4.0
	var name_col := UiPalette.text() if alive else UiPalette.GREY
	draw_string(
		font,
		Vector2(x0, 8),
		str(character.display_name),
		HORIZONTAL_ALIGNMENT_LEFT,
		60,
		fs,
		name_col
	)
	# Statusicons rechts oben, davor "+" bei freien Punkten (Level-Up)
	var sx := size.x - 3.0
	if UiCharacterScreen.unspent_points(character) > 0:
		sx -= 6.0
		draw_string(font, Vector2(sx, 8), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.GOLD)
	var effects: Dictionary = character.get("status") if character.get("status") else {}
	for effect_id: String in effects:
		var info := UiPalette.status_info(effect_id)
		sx -= 6.0
		draw_rect(Rect2(sx, 2, 5, 5), info[0])
	if not alive:
		draw_string(
			font, Vector2(sx - 22, 8), "tot", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiPalette.RED
		)
	# Balken
	var bw := size.x - x0 - 3.0
	_bar(Vector2(x0, 11), bw, int(character.hp), int(character.hp_max), UiPalette.RED)
	if int(character.mp_max) > 0:
		_bar(Vector2(x0, 17), bw, int(character.mp), int(character.mp_max), UiPalette.BLUE)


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
