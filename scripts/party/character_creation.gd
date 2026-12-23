extends Control
## Charakter-Generator (#31) – Szene `scenes/party/character_creation.tscn`.
##
## Der UI-Bereich ruft die Szene aus dem Hauptmenü auf und hört auf
## `party_created(members)` bzw. `cancelled`. Mit `commit_to_party = true`
## (Standard) wird die Party vor dem Signal per `Party.start_new_party()`
## übernommen (inkl. Start-Items und Startgold).
## Layout für 640×360, alles im Code aufgebaut; das Theme kommt vom UI-Bereich.

## Party fertig – Charaktere in Marschordnung.
signal party_created(members: Array[Character])
## Abbrechen gedrückt.
signal cancelled

const PORTRAITS_PER_CLASS := 4
const PAGE_TEXTURE := "res://assets/gfx/ui/book_page.png"
const INK := Color("2a1a12")
const CLASS_COLORS := {
	"warrior": Color("#a93b3b"),
	"mage": Color("#4d65b4"),
	"cleric": Color("#e6c45a"),
	"rogue": Color("#3e8948"),
}

## Ergebnis an den Party-Autoload übergeben, bevor `party_created` feuert.
@export var commit_to_party := true
## Preset, mit dem die Szene startet ("" = ein leerer Charakter).
@export var start_preset := "classic"

## Entwürfe: {name, race, class, portrait, row, bonus, spent: {attr: n}}
var drafts: Array[Dictionary] = []
var selected := 0
var rng := RandomNumberGenerator.new()

var _slot_box: VBoxContainer
var _preset_select: OptionButton
var _name_edit: LineEdit
var _race_select: OptionButton
var _class_select: OptionButton
var _row_button: Button
var _portrait_rect: ColorRect
var _portrait_tex: TextureRect
var _portrait_label: Label
var _attr_values: Dictionary = {}
var _points_label: Label
var _info_label: Label
var _stats_label: Label
var _message_label: Label
var _confirm_button: Button
var _add_button: Button
var _remove_button: Button
var _class_ids: Array = []
var _race_ids: Array = []
var _preset_ids: Array = []


func _ready() -> void:
	rng.randomize()
	_class_ids = ClassRegistry.class_ids()
	_race_ids = ClassRegistry.race_ids()
	_preset_ids = ClassRegistry.preset_ids()
	_preset_ids.sort()
	_build_ui()
	if start_preset != "" and ClassRegistry.get_preset(start_preset).size() > 0:
		load_preset(start_preset)
	else:
		add_draft()


# --- Entwürfe (Logik, auch für Tests) ----------------------------------------------------


func new_draft(
	char_name: String = "", class_id: String = "warrior", race_id := "human"
) -> Dictionary:
	var d := {
		"name": char_name,
		"race": race_id,
		"class": class_id,
		"portrait": 1,
		"row": int(ClassRegistry.get_class_data(class_id).get("preferred_row", 0)),
		"bonus": CharacterGenerator.point_buy_points(),
		"spent": {},
	}
	d["spent"] = CharacterGenerator.auto_distribute(race_id, class_id, d["bonus"])
	return d


func add_draft() -> bool:
	if drafts.size() >= int(ClassRegistry.progression().get("party", {}).get("max", 6)):
		return false
	var classes := ["warrior", "warrior", "cleric", "mage", "rogue", "mage"]
	var d := new_draft("", classes[drafts.size() % classes.size()])
	if _front_count() >= 3:
		d["row"] = 1
	drafts.append(d)
	select(drafts.size() - 1)
	return true


func remove_selected() -> void:
	if drafts.size() <= 1:
		return
	drafts.remove_at(selected)
	select(mini(selected, drafts.size() - 1))


func select(index: int) -> void:
	selected = clampi(index, 0, drafts.size() - 1)
	_refresh()


func load_preset(preset_id: String) -> void:
	drafts.clear()
	for m: Dictionary in ClassRegistry.get_preset(preset_id).get("members", []):
		var d := new_draft(str(m.get("name", "")), str(m["class"]), str(m.get("race", "human")))
		d["row"] = int(m.get("row", d["row"]))
		var portrait := str(m.get("portrait", ""))
		if portrait.contains("_"):
			d["portrait"] = int(portrait.get_slice("_", portrait.get_slice_count("_") - 1))
		drafts.append(d)
	select(0)


func free_points(d: Dictionary = current()) -> int:
	var used := 0
	for a: String in d["spent"]:
		used += int(d["spent"][a])
	return int(d["bonus"]) - used


func current() -> Dictionary:
	return drafts[selected] if selected < drafts.size() else {}


func attributes_of(d: Dictionary) -> Dictionary:
	return CharacterGenerator.final_attributes(d["race"], d["class"], d["spent"])


## Punkt auf Attribut legen (+1) bzw. zurücknehmen (-1).
func change_attribute(attr: String, delta: int) -> bool:
	var d := current()
	var spent := int(d["spent"].get(attr, 0))
	var value := int(attributes_of(d)[attr])
	if delta > 0 and (free_points(d) <= 0 or value >= CharacterGenerator.creation_max()):
		return false
	if delta < 0 and spent <= 0:
		return false
	d["spent"][attr] = spent + delta
	_refresh()
	return true


## Bonuspunkte neu würfeln (Verteilung wird zurückgesetzt).
func reroll() -> void:
	var d := current()
	d["bonus"] = CharacterGenerator.roll_bonus_points(rng)
	d["spent"] = {}
	_refresh()


func auto_assign() -> void:
	var d := current()
	d["spent"] = CharacterGenerator.auto_distribute(d["race"], d["class"], int(d["bonus"]))
	_refresh()


func set_draft_class(class_id: String) -> void:
	var d := current()
	d["class"] = class_id
	d["row"] = int(ClassRegistry.get_class_data(class_id).get("preferred_row", 0))
	if d["row"] == 0 and _front_count(selected) >= 3:
		d["row"] = 1
	_refresh()


func set_draft_race(race_id: String) -> void:
	current()["race"] = race_id
	_refresh()


func set_draft_name(n: String) -> void:
	current()["name"] = n
	_refresh_slots()
	_refresh_validation()


func toggle_row() -> void:
	var d := current()
	d["row"] = 1 - int(d["row"])
	_refresh()


func cycle_portrait(delta: int) -> void:
	var d := current()
	d["portrait"] = wrapi(int(d["portrait"]) + delta, 1, PORTRAITS_PER_CLASS + 1)
	_refresh()


func build_members() -> Array[Character]:
	var out: Array[Character] = []
	for d in drafts:
		out.append(
			CharacterGenerator.create(
				str(d["name"]).strip_edges(),
				d["class"],
				d["race"],
				attributes_of(d),
				int(d["row"]),
				"%s_%d" % [d["class"], int(d["portrait"])]
			)
		)
	return out


func validate() -> Dictionary:
	var v := CharacterGenerator.validate_party(build_members())
	for d in drafts:
		if free_points(d) > 0:
			v["warnings"].append("%s hat noch freie Punkte." % _draft_label(d))
			break
	return v


## Party übernehmen; false wenn die Validierung Fehler meldet.
func confirm() -> bool:
	var v := validate()
	if not v["ok"]:
		_refresh_validation()
		return false
	var members := build_members()
	if commit_to_party:
		Party.start_new_party(members)
	party_created.emit(members)
	return true


func cancel() -> void:
	cancelled.emit()


func _front_count(exclude := -1) -> int:
	var n := 0
	for i in drafts.size():
		if i != exclude and int(drafts[i]["row"]) == 0:
			n += 1
	return n


## Spalte ohne eigenen Rand (Steingrund läuft durch), Breite nach `ratio`.
func _framed(column: Control, ratio: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"FrameInset"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	panel.add_child(column)
	return panel


## Linke Buchseite: Papier wie im Forscherbuch, Schrift in Tinte.
func _page(column: Control, ratio: float) -> PanelContainer:
	var panel := _framed(column, ratio)
	if UiPalette.high_contrast or not ResourceLoader.exists(PAGE_TEXTURE):
		return panel
	var sb := StyleBoxTexture.new()
	sb.texture = load(PAGE_TEXTURE)
	sb.region_rect = Rect2(Vector2.ZERO, sb.texture.get_size() * Vector2(0.48, 1.0))
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _ink_label(text: String) -> Label:
	var l := _label(text)
	if not UiPalette.high_contrast:
		l.add_theme_color_override("font_color", INK)
	return l


## Namenszeile im Buch: Tinte auf Papier, darunter ein Strich; gewählt = unterlegt.
func _style_line(b: Button, marked: bool) -> void:
	if UiPalette.high_contrast:
		return
	var line := StyleBoxFlat.new()
	line.bg_color = Color(INK, 0.16 if marked else 0.0)
	line.border_color = Color(INK, 0.45)
	line.border_width_bottom = 1
	line.content_margin_left = 3
	line.content_margin_bottom = 1
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, line)
	for prop: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(prop, INK)


func _draft_label(d: Dictionary) -> String:
	var n := str(d["name"]).strip_edges()
	return n if n != "" else "(ohne Namen)"


# --- UI-Aufbau -----------------------------------------------------------------------------


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2(640, 360)
	# Schrift/Styles kommen aus dem Projekt-Theme (ui/theme.tres, UiThemeBuilder):
	# Alegreya 12 px. Kein eigenes Theme setzen – es würde das Projekt-Theme verdecken.
	# Steingrund und Außenrahmen wie im Spiel, Spalten ohne eigene Kästen
	var bg := Panel.new()
	bg.theme_type_variation = &"FrameGround"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var frame := UiGameFrame.new()
	frame.outer_only = true
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(frame)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 8
	root.offset_top = 5
	root.offset_right = -10
	root.offset_bottom = -8
	root.add_theme_constant_override("separation", 2)
	add_child(root)

	var title := Label.new()
	title.text = "Gästebuch"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#f9c22b"))
	root.add_child(title)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)
	# Spalten in Rahmen wie im Spiel (#72: gleicher Stil wie der Spielrahmen)
	body.add_child(_page(_build_left(), 1.0))
	body.add_child(_framed(_build_editor(), 1.6))
	body.add_child(_framed(_build_attributes(), 1.2))

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 4)
	root.add_child(bottom)
	_message_label = Label.new()
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message_label.custom_minimum_size = Vector2(0, 20)
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_message_label)
	bottom.add_child(_button("Abbrechen", cancel))
	_confirm_button = _button("Eintragen", func() -> void: confirm())
	bottom.add_child(_confirm_button)


func _build_left() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(112, 0)
	box.add_theme_constant_override("separation", 2)
	box.add_child(_ink_label("Wer übernachtet?"))
	_slot_box = VBoxContainer.new()
	_slot_box.add_theme_constant_override("separation", 1)
	_slot_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_slot_box)
	var row := HBoxContainer.new()
	_add_button = _button("+ Neu", func() -> void: add_draft())
	_remove_button = _button("Entfernen", remove_selected)
	row.add_child(_add_button)
	row.add_child(_remove_button)
	box.add_child(row)
	box.add_child(_ink_label("Schnellstart"))
	_preset_select = OptionButton.new()
	for pid: String in _preset_ids:
		_preset_select.add_item(str(ClassRegistry.get_preset(pid).get("name", pid)))
	box.add_child(_preset_select)
	box.add_child(_button("Preset laden", _on_preset_pressed))
	return box


func _on_preset_pressed() -> void:
	if _preset_select.selected >= 0:
		load_preset(_preset_ids[_preset_select.selected])


func _build_editor() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(170, 0)
	box.add_theme_constant_override("separation", 2)

	var top := HBoxContainer.new()
	var portrait_box := VBoxContainer.new()
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(64, 64)
	_portrait_rect = ColorRect.new()
	_portrait_rect.size = Vector2(64, 64)
	frame.add_child(_portrait_rect)
	_portrait_tex = TextureRect.new()
	_portrait_tex.size = Vector2(64, 64)
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.add_child(_portrait_tex)
	_portrait_label = Label.new()
	_portrait_label.size = Vector2(64, 64)
	_portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(_portrait_label)
	portrait_box.add_child(frame)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 0)
	pr.add_child(_button("<", func() -> void: cycle_portrait(-1)))
	pr.add_child(_button(">", func() -> void: cycle_portrait(1)))
	portrait_box.add_child(pr)
	top.add_child(portrait_box)

	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("separation", 2)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name"
	_name_edit.max_length = 14
	_name_edit.text_changed.connect(set_draft_name)
	fields.add_child(_name_edit)
	_race_select = OptionButton.new()
	for rid: String in _race_ids:
		_race_select.add_item(str(ClassRegistry.get_race(rid).get("name", rid)))
	_race_select.item_selected.connect(func(i: int) -> void: set_draft_race(_race_ids[i]))
	fields.add_child(_race_select)
	_class_select = OptionButton.new()
	for cid: String in _class_ids:
		_class_select.add_item(ClassRegistry.class_name_of(cid))
	_class_select.item_selected.connect(func(i: int) -> void: set_draft_class(_class_ids[i]))
	fields.add_child(_class_select)
	top.add_child(fields)
	box.add_child(top)

	_row_button = _button("Reihe: vorne", toggle_row)
	box.add_child(_row_button)
	_info_label = Label.new()
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.custom_minimum_size = Vector2(170, 0)
	_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info_label.add_theme_color_override("font_color", Color("#c7dcd0"))
	box.add_child(_info_label)
	return box


func _build_attributes() -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	box.add_child(_label("Attribute"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 1)
	for attr: String in ClassRegistry.attribute_keys():
		var name_label := _label(ClassRegistry.attribute_name(attr))
		name_label.custom_minimum_size = Vector2(64, 0)
		grid.add_child(name_label)
		var value := _label("10")
		value.custom_minimum_size = Vector2(16, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(value)
		_attr_values[attr] = value
		grid.add_child(_button("-", func() -> void: change_attribute(attr, -1)))
		grid.add_child(_button("+", func() -> void: change_attribute(attr, 1)))
	box.add_child(grid)
	_points_label = _label("Freie Punkte: 0")
	box.add_child(_points_label)
	var row := HBoxContainer.new()
	row.add_child(_button("Würfeln", reroll))
	row.add_child(_button("Auto", auto_assign))
	box.add_child(row)
	_stats_label = Label.new()
	_stats_label.add_theme_color_override("font_color", Color("#c7dcd0"))
	box.add_child(_stats_label)
	return box


func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


# --- Anzeige aktualisieren -----------------------------------------------------------------


func _refresh() -> void:
	if _slot_box == null or drafts.is_empty():
		return
	var d := current()
	if _name_edit.text != d["name"]:
		_name_edit.text = d["name"]
	_race_select.select(_race_ids.find(d["race"]))
	_class_select.select(_class_ids.find(d["class"]))
	_row_button.text = "Reihe: vorne" if int(d["row"]) == 0 else "Reihe: hinten"
	var color: Color = CLASS_COLORS.get(d["class"], Color.GRAY)
	_portrait_rect.color = color.darkened(0.15 * (int(d["portrait"]) - 1))
	var pid := "%s_%d" % [d["class"], int(d["portrait"])]
	var tex_path := Character.PORTRAIT_DIR.path_join(pid + ".png")
	_portrait_tex.texture = load(tex_path) if ResourceLoader.exists(tex_path) else null
	_portrait_label.text = (
		str(d["name"]).substr(0, 1).to_upper() if _portrait_tex.texture == null else ""
	)
	var attrs := attributes_of(d)
	var missing := CharacterGenerator.missing_requirements(d["class"], attrs)
	for attr: String in _attr_values:
		var l: Label = _attr_values[attr]
		l.text = str(attrs[attr])
		var col := Color("#f9c22b") if missing.has(attr) else Color.WHITE
		l.add_theme_color_override("font_color", col)
	_points_label.text = "Freie Punkte: %d / %d" % [free_points(d), int(d["bonus"])]
	_refresh_info(d, attrs, missing)
	_refresh_slots()
	_refresh_validation()


func _refresh_info(d: Dictionary, attrs: Dictionary, missing: Dictionary) -> void:
	var cd := ClassRegistry.get_class_data(d["class"])
	var race := ClassRegistry.get_race(d["race"])
	var text := "%s\n%s" % [cd.get("description", ""), race.get("description", "")]
	if not missing.is_empty():
		var req: Array[String] = []
		for a: String in missing:
			req.append("%s %d" % [ClassRegistry.attribute_name(a), missing[a]])
		text += "\nBenötigt: " + ", ".join(req)
	_info_label.text = text
	var preview := CharacterGenerator.create("?", d["class"], d["race"], attrs)
	_stats_label.text = (
		"HP %d  MP %d\nAngriff %d  Vert. %d\nTreffer %d%%  Tempo %d"
		% [
			preview.hp_max,
			preview.mp_max,
			preview.get_stat("attack"),
			preview.get_stat("defense"),
			preview.get_stat("hit"),
			preview.get_stat("speed"),
		]
	)


func _refresh_slots() -> void:
	for child in _slot_box.get_children():
		_slot_box.remove_child(child)
		child.queue_free()
	for i in drafts.size():
		var d := drafts[i]
		var b := _button(
			(
				"%s %s · %s"
				% [
					"V" if int(d["row"]) == 0 else "H",
					_draft_label(d),
					ClassRegistry.class_name_of(d["class"]).get_slice("/", 0)
				]
			),
			select.bind(i)
		)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(112, 0)
		if i == selected:
			b.add_theme_color_override("font_color", Color("#f9c22b"))
		_style_line(b, i == selected)
		_slot_box.add_child(b)
	_add_button.disabled = drafts.size() >= 6
	_remove_button.disabled = drafts.size() <= 1


func _refresh_validation() -> void:
	var v := validate()
	var lines: Array = v["errors"] + v["warnings"]
	_message_label.text = " ".join(lines)
	var col := Color("#e83b3b") if not v["ok"] else Color("#f9c22b")
	_message_label.add_theme_color_override("font_color", col)
	_confirm_button.disabled = not v["ok"]
