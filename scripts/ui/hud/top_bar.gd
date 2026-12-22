class_name UiTopBar
extends Control
## Balken über der Ego-Ansicht (#84), 400×28 plus 4 px Steg: Kompass in der Mitte,
## links und rechts Platz für spätere Anzeigen (z. B. Stärkungen der Gruppe).
## Zeichnet den Steg zur Ansicht selbst statt im `UiGameFrame`, damit Fenster, die
## Balken und Ansicht gemeinsam überdecken, nicht durchschnitten werden.


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	UiGameFrame.draw_minor(self, Rect2i(0, int(size.y) - 4, int(size.x), 4))
