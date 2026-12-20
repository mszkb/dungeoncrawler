extends Node
## STUB – Autoload "Dialog". Bereich: Dialoge (#45–#46)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Lädt Dialogdateien, wertet Bedingungen aus, reagiert auf Events.dialog_requested.

const SAVE_KEY := "dialog"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
