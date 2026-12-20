extends Control
## Hauptlayout im Spiel (Bereich UI, #17). M0-Platzhalter:
## Dungeon-Viewport links oben, rechts Party-Leiste, unten Nachrichten-Log.

var _lines: PackedStringArray = []

@onready var log_label: RichTextLabel = %Log


func _ready() -> void:
	Events.message_logged.connect(_on_message)
	Events.player_bumped.connect(
		func(_p: Vector2i, _d: int, r: String) -> void:
			if r == "door":
				_on_message("Eine geschlossene Tür.", "info")
	)


func _on_message(text: String, _category: String) -> void:
	_lines.append(text)
	if _lines.size() > 4:
		_lines = _lines.slice(_lines.size() - 4)
	log_label.text = "\n".join(_lines)
