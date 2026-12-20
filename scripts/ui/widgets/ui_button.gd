class_name UiButton
extends Button
## Button mit BBCode-Tooltip (UiTooltip) statt reinem Text.


func _make_custom_tooltip(for_text: String) -> Object:
	return UiTooltip.build(for_text)
