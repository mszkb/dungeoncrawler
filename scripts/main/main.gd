extends Node
## Einstiegspunkt. M0: lädt direkt die Startkarte im Erkundungsmodus.
## Später (#21): Hauptmenü -> Party-Erstellung -> Spiel.

@export var start_map: String = "test_16"


func _ready() -> void:
	var map_id: String = ProjectSettings.get_setting("game/start_map", start_map)
	Game.mode = Game.Mode.EXPLORE
	Game.load_map(map_id)
