extends Node
## STUB – Autoload "Party". Bereich: Klassen & Party (#24–#31)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Hält die Party (4–6 Charaktere, Formation), Inventar-Anbindung.

const SAVE_KEY := "party"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
