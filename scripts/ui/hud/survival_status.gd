class_name UiSurvivalStatus
extends Control
## Vorrats-Anzeige im Balken über der Ansicht (Paket D): Symbol, Anzahl und darunter
## der Restbalken der Fackel bzw. der Hunger-Zustand. Klick auf die Fackel zündet an
## oder löscht, Klick auf den Proviant öffnet das Rast-Fenster.

enum Kind { TORCH, FOOD }

const WIDTH := 96
const ICON := 24
const PAD := 4
const TEXT_X := 32
const BAR := Rect2(TEXT_X, 19, 56, 4)

var kind: int = Kind.TORCH

var _icon: Texture2D


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_icon = ItemDB.get_icon(Survival.torch_item() if kind == Kind.TORCH else Survival.food_item())
	Survival.changed.connect(refresh)
	Events.party_changed.connect(refresh)
	Events.map_loaded.connect(func(_m: DungeonMap) -> void: refresh())
	Party.inventory.changed.connect(func(_id: String, _n: int) -> void: refresh())
	refresh()


func refresh() -> void:
	visible = Survival.enabled()
	tooltip_text = _tip()
	queue_redraw()


func _tip() -> String:
	if kind == Kind.FOOD:
		return UiInputHints.tip(
			&"rest",
			(
				"Proviant: %d, die Gruppe ist %s. Rasten"
				% [Survival.food_count(), Survival.HUNGER_NAMES[Survival.hunger_state()]]
			)
		)
	var text := "Fackeln: %d" % Survival.torch_count()
	if Survival.torch_left > 0:
		text += ", angebrannt: noch %d Schritte" % Survival.torch_left
	return UiInputHints.tip(
		&"toggle_torch", text + (". Löschen" if Survival.torch_lit else ". Anzünden")
	)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if kind == Kind.TORCH:
		Survival.toggle_torch()
	else:
		var layout := owner_layout()
		if layout:
			layout.rest()


func owner_layout() -> GameLayout:
	var n := get_parent()
	while n and not n is GameLayout:
		n = n.get_parent()
	return n as GameLayout


func _draw() -> void:
	var torch := kind == Kind.TORCH
	var count: int = Survival.torch_count() if torch else Survival.food_count()
	var active: bool = Survival.torch_lit if torch else count > 0
	if _icon:
		var tone := Color.WHITE if active else Color(0.45, 0.45, 0.5)
		draw_texture_rect(_icon, Rect2(PAD, 2, ICON, ICON), false, tone)
	var empty: bool = count <= 0 and not (torch and Survival.torch_left > 0)
	_text("x%d" % count, 12, UiPalette.RED if empty else UiPalette.text())
	if torch:
		draw_rect(BAR.grow(1), UiPalette.INK)
		var fill := BAR
		fill.size.x = ceilf(BAR.size.x * Survival.torch_fraction())
		var low: bool = Survival.torch_fraction() <= 0.1
		var col := UiPalette.RED if low else UiPalette.ORANGE
		draw_rect(fill, col if Survival.torch_lit else UiPalette.GREY)
		return
	var state: int = Survival.hunger_state()
	var colors: Array[Color] = [UiPalette.MUTED, UiPalette.ORANGE, UiPalette.RED]
	_text(Survival.HUNGER_NAMES[state], 24, colors[state])


func _text(text: String, y: float, col: Color) -> void:
	draw_string(
		get_theme_default_font(),
		Vector2(TEXT_X, y),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		size.x - TEXT_X,
		UiThemeBuilder.base_size(),
		col
	)
