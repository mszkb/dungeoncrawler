class_name UiItemSlot
extends Control
## Item-Feld (Inventar-Raster oder Ausrüstungsplatz) mit Drag & Drop,
## Klick-Auswahl, Doppelklick-Aktion und Item-Tooltip (#18).
## Die Logik delegiert das Feld an `handler` (Inventar-Fenster).

signal clicked(slot: UiItemSlot)
signal activated(slot: UiItemSlot)

## Feldgröße: 24-px-Icon plus Rand
const SIZE := 28

## "inventory" oder "equip"
var kind := "inventory"
## Inventar-Index bzw. Ausrüstungs-Slot-ID
var slot_id: Variant = 0
var item_id := ""
var count := 0
var placeholder := ""
var selected := false
## Objekt mit can_drop(slot, data) / handle_drop(slot, data) / tooltip_for(slot)
var handler: Object = null


func _init() -> void:
	add_to_group(&"ui_redraw")
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func set_item(p_item_id: String, p_count: int = 1) -> void:
	item_id = p_item_id
	count = p_count
	tooltip_text = handler.call("tooltip_for", self) if handler else item_id
	if tooltip_text.is_empty() and not placeholder.is_empty():
		tooltip_text = placeholder
	queue_redraw()


func _make_custom_tooltip(for_text: String) -> Object:
	return UiTooltip.build(for_text) if not for_text.is_empty() else null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				activated.emit(self)
			else:
				clicked.emit(self)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			activated.emit(self)
			accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		clicked.emit(self)
		accept_event()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_id.is_empty():
		return null
	var preview := UiItemSlot.new()
	preview.item_id = item_id
	preview.modulate.a = 0.8
	set_drag_preview(preview)
	return {"kind": kind, "slot_id": slot_id, "item_id": item_id}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and handler != null and handler.call("can_drop", self, data)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if handler:
		handler.call("handle_drop", self, data)


func _draw() -> void:
	var font := get_theme_default_font()
	var frame := UiPalette.border()
	if selected:
		frame = UiPalette.accent()
	elif has_focus():
		frame = UiPalette.TEXT
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.bg())
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame, false, 1.0)
	if item_id.is_empty():
		if not placeholder.is_empty():
			# Kleiner, bis der Name des Platzes ganz hineinpasst („Schmuck“)
			var fs := UiThemeBuilder.base_size()
			while fs > 6 and font.get_string_size(placeholder, 0, -1, fs).x > size.x - 3:
				fs -= 1
			draw_string(
				font,
				Vector2(1, size.y / 2 + 3),
				placeholder,
				HORIZONTAL_ALIGNMENT_CENTER,
				size.x - 2,
				fs,
				UiPalette.GREY
			)
		return
	var item := UiData.item_data(item_id)
	var icon := UiData.item_icon(item)
	if icon:
		# Eigene Größe des Icons (24 px), nie skalieren: sonst wird die Pixelgrafik unsauber
		draw_texture(icon, ((size - icon.get_size()) / 2).floor())
	else:
		var col := UiData.rarity_color(item)
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), _type_color(str(item.get("type", ""))))
		draw_string(
			font,
			Vector2(2, size.y / 2 + 3),
			str(item.get("name", item_id)).left(2),
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 4,
			UiThemeBuilder.base_size(),
			col
		)
	if count > 1:
		draw_string(
			font,
			Vector2(1, size.y - 1),
			str(count),
			HORIZONTAL_ALIGNMENT_RIGHT,
			size.x - 3,
			UiThemeBuilder.base_size(),
			UiPalette.WHITE
		)


static func _type_color(type: String) -> Color:
	match type:
		"weapon":
			return Color("45293f")
		"armor":
			return Color("323353")
		"consumable":
			return Color("374e4a")
		"key":
			return Color("4c3e24")
	return UiPalette.DARK
