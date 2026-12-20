extends Node
## STUB – Autoload "Idle". Bereich: Idle-System (#56–#59)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Ressourcen, Raten, Tick, Offline-Fortschritt (SaveSystem.seconds_since_save()).

const SAVE_KEY := "idle"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
