class_name UiBottomBar
extends Control
## Unterer Rand des Spielbildschirms (#72), 632×98, mit genau einem von drei Modi:
## - CONTROLS: Kurz-Log, Aktionen, Pfeilkreuz/Kampfleiste; die Karte steht immer
##   (Kindknoten `Controls`).
## - TEXT: Dialoge, Schilder, Flavor-Text, Hinweise beim Benutzen (Kindknoten `TextHost`,
##   dort hängt die Dialog-Box).
## - COMBAT: beide ausgeblendet; die Kampf-UI legt Befehlsmenü und Kampf-Log darüber
##   (`set_combat(true)`).
## Der Text-Modus bleibt, solange mindestens ein Besitzer ihn hält
## (`push_text(owner)` / `pop_text(owner)`); Dialoge melden sich über
## Events.dialog_started/dialog_ended an und ab.

signal mode_changed(mode: int)

enum Mode { CONTROLS, TEXT, COMBAT }

const DIALOG_OWNER := &"dialog"

var mode: int = Mode.CONTROLS
var _owners: Array[StringName] = []
var _combat := false
var _covered := false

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


## Kampf-Modus: Controls und Text weg, die Kampf-UI zeichnet hier Menü und Log.
func set_combat(on: bool) -> void:
	_combat = on
	_apply()


## Ein Fenster liegt über der Mitte: Der Text macht so lange Platz (er ist höher als der
## untere Rand und würde das Fenster anschneiden) und kommt danach zurück.
func set_covered(on: bool) -> void:
	_covered = on
	_apply()


func is_text_mode() -> bool:
	return mode == Mode.TEXT


func text_owners() -> Array[StringName]:
	return _owners.duplicate()


## Zeigt einen Text im Text-Modus (über Dialog.show_text, damit Weiter/Schließen,
## Eingabesperre und Schreibmaschine einheitlich sind). Nur beim Erkunden; sonst
## bleibt er nur im Log. Leerzeilen trennen Seiten, die man weiterklickt. true = angezeigt.
func show_flavor(text: String, speaker: String = "") -> bool:
	if text.strip_edges().is_empty() or not is_visible_in_tree():
		return false
	if Game.mode != Game.Mode.EXPLORE or Dialog.is_active():
		return false
	return Dialog.show_text(Array(text.split("\n\n", false)), speaker)


func _apply() -> void:
	var new_mode: int = Mode.CONTROLS if _owners.is_empty() or _covered else Mode.TEXT
	if _combat:
		new_mode = Mode.COMBAT
	if controls:
		controls.visible = new_mode == Mode.CONTROLS
		text_host.visible = new_mode == Mode.TEXT
	if new_mode != mode:
		mode = new_mode
		mode_changed.emit(mode)
