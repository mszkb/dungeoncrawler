class_name UiTopBar
extends Control
## Balken über der Ego-Ansicht (#84), 400×28 plus 4 px Steg: Kompass in der Mitte,
## links die Fackel, rechts der Proviant (`UiSurvivalStatus`, Paket D).
## Zeichnet den Steg zur Ansicht selbst statt im `UiGameFrame`, damit Fenster, die
## Balken und Ansicht gemeinsam überdecken, nicht durchschnitten werden.


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind: int in [UiSurvivalStatus.Kind.TORCH, UiSurvivalStatus.Kind.FOOD]:
		var s := UiSurvivalStatus.new()
		s.kind = kind
		s.name = "Torch" if kind == UiSurvivalStatus.Kind.TORCH else "Food"
		s.size = Vector2(UiSurvivalStatus.WIDTH, size.y - 4)
		s.position.x = 0.0 if kind == UiSurvivalStatus.Kind.TORCH else size.x - s.size.x
		add_child(s)


func _draw() -> void:
	UiGameFrame.draw_minor(self, Rect2i(0, int(size.y) - 4, int(size.x), 4))
