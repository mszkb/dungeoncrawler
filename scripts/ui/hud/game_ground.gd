class_name UiGameGround
extends Control
## Hintergrund des Spielbildschirms (docs/ui-layout.md): gekachelter Stein über die ganze
## Fläche, dazu je eine Säule als Rückwand der Party-Spalten (rechts gespiegelt).
## Texturen: UiSkin.frame_ground / frame_pillar; ohne Textur und bei Hohem Kontrast
## bleibt der Grund einfarbig.

var left_rect := Rect2(4, 4, 112, 250)
var right_rect := Rect2(524, 4, 112, 250)


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_style_box(get_theme_stylebox("panel", &"FrameGround"), Rect2(Vector2.ZERO, size))
	var pillar := UiSkin.current().frame_pillar
	if pillar == null or UiPalette.high_contrast:
		return
	draw_texture_rect(pillar, left_rect, false)
	# negative Breite = gespiegelt
	draw_texture_rect(
		pillar, Rect2(right_rect.position, Vector2(-right_rect.size.x, right_rect.size.y)), false
	)
