extends Node
## STUB – Autoload "Quests". Bereich: Quests & Journal (#47)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Quest-Zustände, Journal. Welt-Flags liegen in Game.flags.

const SAVE_KEY := "quests"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
