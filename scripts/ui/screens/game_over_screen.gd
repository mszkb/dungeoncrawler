class_name UiGameOverScreen
extends UiScreen
## Game-Over (Events.party_wiped): letzten Spielstand laden oder Hauptmenü.

signal main_menu_requested

var _load_btn: Button


func _init() -> void:
	super._init()
	dim_alpha = 0.8
	close_on_cancel = false


func build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(140, 80)
	panel.custom_minimum_size = Vector2(200, 0)
	panel.add_theme_stylebox_override(
		"panel", UiThemeBuilder.box(UiPalette.panel(), UiPalette.DARK_RED, 8)
	)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var title := UiWidgets.heading("Die Gruppe ist gefallen", UiPalette.RED, 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := UiWidgets.label("Alle Mitglieder der Gruppe sind gefallen.", UiPalette.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_load_btn = UiWidgets.button("Letzten Spielstand laden", load_latest)
	_load_btn.name = "LoadLatest"
	vb.add_child(_load_btn)
	var menu := UiWidgets.button("Hauptmenü", _to_menu)
	menu.name = "MainMenu"
	vb.add_child(menu)


func refresh() -> void:
	_load_btn.disabled = UiTitleMenu.latest_save_slot() < 0


func load_latest() -> void:
	var slot := UiTitleMenu.latest_save_slot()
	if slot < 0:
		return
	close()
	SaveSystem.load_game(slot)


func _to_menu() -> void:
	close()
	main_menu_requested.emit()
