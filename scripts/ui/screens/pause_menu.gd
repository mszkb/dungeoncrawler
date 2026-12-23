class_name UiPauseMenu
extends UiScreen
## Pausemenü (#21, Esc): Weiter, Speichern, Laden, Optionen, Hauptmenü, Beenden.
## Pausiert den SceneTree (Idle-Tick, Kampf ...) und meldet Events.game_paused.

signal main_menu_requested
signal quit_requested
signal journal_requested


func build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(170, 50)
	panel.custom_minimum_size = Vector2(140, 0)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)
	var title := UiWidgets.heading("Pause", UiPalette.accent())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	for spec: Array in [
		["Weiter", close],
		["Speichern", func() -> void: _open_sub("save_slots", "save")],
		["Laden", func() -> void: _open_sub("save_slots", "load")],
		["Forscherbuch", _journal],
		["Optionen", func() -> void: _open_sub("options", null)],
		["Steuerung", func() -> void: _debug_popup("show_controls")],
		["Bug melden", func() -> void: _debug_popup("show_bug_report")],
		["Hauptmenü", _ask_main_menu],
		["Beenden", _ask_quit],
	]:
		var b := UiWidgets.button(spec[0], spec[1])
		b.name = str(spec[0]).replace("ü", "ue")
		b.custom_minimum_size = Vector2(120, 16)
		vb.add_child(b)
	var version := UiWidgets.label(BuildInfo.display_version(), UiPalette.MID)
	version.name = "Version"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(version)


func open() -> void:
	super.open()
	get_tree().paused = true
	Events.game_paused.emit(true)


func close() -> void:
	if not is_open:
		return
	super.close()
	get_tree().paused = false
	Events.game_paused.emit(false)


## Debug-Werkzeuge (Bereich Engine, #71): Overlay in Gruppe "debug_overlay" zeigt
## Steuerungsübersicht bzw. Bug-Bericht (setzt selbst eine Input-Sperre).
func _debug_popup(method: String) -> void:
	var overlay := get_tree().get_first_node_in_group(&"debug_overlay")
	if overlay == null or not overlay.has_method(method):
		Events.log_message("Nicht verfügbar.", "system")
		return
	close()  # Pause schließen, damit das Popup sichtbar und bedienbar ist
	overlay.call(method)


func _journal() -> void:
	close()
	journal_requested.emit()


func _open_sub(screen_name: String, arg: Variant) -> void:
	var host := get_parent() as UiScreenHost
	if host:
		host.open(screen_name, arg)


func _ask_main_menu() -> void:
	var dlg := UiConfirm.ask(self, "Zum Hauptmenü? Nicht gespeicherter Fortschritt geht verloren.")
	if await dlg.answered:
		close()
		main_menu_requested.emit()


func _ask_quit() -> void:
	var dlg := UiConfirm.ask(self, "Spiel beenden?")
	if await dlg.answered:
		close()
		quit_requested.emit()
