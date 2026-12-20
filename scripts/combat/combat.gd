extends Node
## STUB – Autoload "Combat". Bereich: Kampfsystem (#32–#39)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Startet auf Events.encounter_triggered, steuert Runden, emittiert combat_started/ended.

const SAVE_KEY := "combat"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
