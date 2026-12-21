class_name UiBottomBar
extends Control
## Unterer Rand des Spielbildschirms (#72), 632×98, mit genau einem von zwei Modi:
## - CONTROLS: Mini-Map, Kurz-Log, Pfeilkreuz/Kampfleiste, Kompass, Aktionsleiste
##   (Kindknoten `Controls`).
## - TEXT: Dialoge, Schilder, Flavor-Text, Hinweise beim Benutzen (Kindknoten `TextHost`,
##   dort hängt die Dialog-Box).
## Der Text-Modus bleibt, solange mindestens ein Besitzer ihn hält
## (`push_text(owner)` / `pop_text(owner)`); Dialoge melden sich über
## Events.dialog_started/dialog_ended an und ab.

signal mode_changed(mode: int)

enum Mode { CONTROLS, TEXT }

const DIALOG_OWNER := &"dialog"

var mode: int = Mode.CONTROLS
var _owners: Array[StringName] = []

@onready var controls: Control = $Controls
@onready var text_host: Control = $TextHost


func _ready() -> void:
	Events.dialog_started.connect(func(_id: String) -> void: push_text(DIALOG_OWNER))
	Events.dialog_ended.connect(func(_id: String) -> void: pop_text(DIALOG_OWNER))
	Events.flavor_text.connect(show_flavor)
	_apply()


## Text-Modus anfordern (mehrfach pro Besitzer ist harmlos).
func push_text(owner: StringName) -> void:
	if not _owners.has(owner):
		_owners.append(owner)
	_apply()


## Text-Modus freigeben; sind alle Besitzer weg, kommen die Controls zurück.
func pop_text(owner: StringName) -> void:
	_owners.erase(owner)
	_apply()


## Alle Besitzer entfernen (z. B. Spielstand laden, Hauptmenü).
func reset_text() -> void:
	_owners.clear()
	_apply()


func is_text_mode() -> bool:
	return mode == Mode.TEXT


func text_owners() -> Array[StringName]:
	return _owners.duplicate()


## Zeigt einen Text im Text-Modus (über Dialog.show_text, damit Weiter/Schließen,
## Eingabesperre und Schreibmaschine einheitlich sind). Nur beim Erkunden; sonst
## bleibt er nur im Log. true = angezeigt.
func show_flavor(text: String, speaker: String = "") -> bool:
	if text.strip_edges().is_empty() or not is_visible_in_tree():
		return false
	if Game.mode != Game.Mode.EXPLORE or Dialog.is_active():
		return false
	return Dialog.show_text(text, speaker)


func _apply() -> void:
	var new_mode: int = Mode.TEXT if not _owners.is_empty() else Mode.CONTROLS
	if controls:
		controls.visible = new_mode == Mode.CONTROLS
		text_host.visible = new_mode == Mode.TEXT
	if new_mode != mode:
		mode = new_mode
		mode_changed.emit(mode)
