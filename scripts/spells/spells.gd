extends Node
## STUB – Autoload "Spells". Bereich: Zauber (#40–#44)
## Verantwortlich: Kind-Session/Branch für diesen Bereich. Schnittstelle frei
## erweiterbar; bitte docs/architecture.md (Abschnitt Autoloads) aktuell halten.
## Zauber-Datenbank, Mana-Regeln, Zauberwirkung (Kampf + Erkundung).

const SAVE_KEY := "spells"


func _ready() -> void:
	SaveSystem.register_provider(SAVE_KEY, self)


func save_data() -> Dictionary:
	return {}


func load_data(_data: Dictionary) -> void:
	pass
