class_name UiSpellbookScreen
extends UiScreen
## Rahmen für das Zauberbuch des Bereichs Zauber (scenes/spells/spell_menu.tscn,
## `SpellMenu.open()/close()`, Signal `closed`): zentriert, sperrt Bewegung.

const SPELL_MENU := "res://scenes/spells/spell_menu.tscn"

var menu: Control = null


func build() -> void:
	menu = UiData.instantiate_if_exists(SPELL_MENU) as Control
	if menu == null:
		var l := UiWidgets.label("Das Zauberbuch ist noch nicht verfügbar.")
		l.set_anchors_preset(Control.PRESET_CENTER)
		add_child(l)
		return
	menu.name = "SpellMenu"
	add_child(menu)
	menu.position = ((size - menu.custom_minimum_size) / 2.0).floor()
	if menu.has_signal("closed"):
		menu.connect("closed", close)


func open() -> void:
	super.open()
	if menu:
		menu.position = ((size - menu.custom_minimum_size) / 2.0).floor().max(Vector2.ZERO)
	if menu and menu.has_method("open"):
		menu.call("open")


func close() -> void:
	if not is_open:
		return
	super.close()
	if menu and menu.visible and menu.has_method("close"):
		menu.call("close")
