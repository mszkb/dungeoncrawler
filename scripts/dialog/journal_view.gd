extends Control
## Forscherbuch (früher Journal, #47). Szene: scenes/dialog/journal.tscn (Overlay; im Spiel
## in der Mitte des Rahmens, 400×250, siehe docs/ui-layout.md).
## Links die Liste, rechts die aufgeschlagene Seite. Drei Register:
## - Aufgaben: was gerade offen ist, Erledigtes durchgestrichen (Quests.journal_entries)
## - Funde: Abbildung, Notiz, wörtlicher Text (Research.found_ids)
## - Fragen: 2–3 Funde auflegen, Deutung wählen (Research.question_ids)
## Unterstrichen sind Wörter, nach denen man Figuren fragen kann (DialogKeywords).
##
## Einbinden (Bereich UI): instanziieren; `open()`/`close()`/`toggle()` aufrufen oder
## `handle_toggle_input = true` lassen (Taste "open_journal" = J, Escape schließt).
## Solange offen, ist die Bewegung gesperrt (Game.push_input_block("journal")).

signal opened
signal closed

enum Tab { TASKS, FINDS, QUESTIONS }

const INPUT_BLOCK := "journal"
const PAGE_TEXTURE := "res://assets/gfx/ui/book_page.png"
## Breite der Register, auch mit rotem Punkt lesbar
const TAB_WIDTHS := [70, 52, 52]
const TAB_NAMES := ["Aufgaben", "Funde", "Fragen"]
const HINTS := [
	"Links/Rechts: Register",
	"Links/Rechts: Register",
	"Enter auflegen, 1–4",
]
const HINT_KEYWORDS := "Unterstrichen: fragen"
const INK := Color("2a1a12")
const INK_SOFT := Color("6b4a33")
const INK_RED := Color("8c2318")
## Satzspiegel der beiden Seiten
const LEFT := Rect2(13, 26, 177, 213)
const RIGHT := Rect2(211, 12, 177, 214)
const ROW := 14
const PREVIEW := 50

## Reagiert selbst auf die Taste "open_journal" / "ui_cancel".
@export var handle_toggle_input := true

var _tab := Tab.TASKS
var _question := ""
var _rows: Array[Dictionary] = []  # {"kind": "find"|"question"|"quest", "id"/"entry", "button"}
var _sel: Array[int] = [0, 0, 0]
var _tabs: Array[Button] = []
## Gerade aufgeschlagener neuer Eintrag: bleibt markiert, bis man weitergeht
var _just_read := ""
var _searching := false
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _preview: Label
var _page_scroll: ScrollContainer
var _page: VBoxContainer
var _hint: Label
var _close: Button

@onready var _panel: Panel = $Panel


func _ready() -> void:
	visible = false
	_build()
	Quests.journal_changed.connect(_refresh_if_open)
	Research.changed.connect(_refresh_if_open)
	if get_tree().current_scene == self:
		open()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	Game.push_input_block(INPUT_BLOCK)
	_just_read = ""
	_open_latest(Research.latest_news())
	Research.see_news()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	Game.pop_input_block(INPUT_BLOCK)
	Research.see_news()
	closed.emit()


## Schlägt den neuesten Eintrag auf. Was beim Suchen kurz gewählt ist, gilt nicht als gelesen.
func _open_latest(key: String) -> void:
	if key.is_empty():
		refresh()
		return
	if key.begins_with("question:"):
		_tab = Tab.QUESTIONS
		_question = key.trim_prefix("question:")
	else:
		_tab = Tab.TASKS if key.begins_with("quest:") else Tab.FINDS
	_searching = true
	refresh()
	_searching = false
	for i in _rows.size():
		if _key(_rows[i]) == key:
			select(i)
			return
	_update()


## Schlüssel einer Zeile für Research.is_unread().
func _key(row: Dictionary) -> String:
	match str(row.get("kind", "")):
		"find":
			return str(row["id"])
		"question":
			return "question:" + str(row["id"])
		"quest":
			return "quest:" + str(row["entry"].id)
	return ""


func _tab_has_new(tab: int) -> bool:
	match tab:
		Tab.FINDS:
			return Research.found_ids().any(Research.is_unread)
		Tab.QUESTIONS:
			return Research.question_ids().any(
				func(id: String) -> bool: return Research.is_unread("question:" + id)
			)
	return Quests.quest_ids().any(
		func(id: String) -> bool: return Research.is_unread("quest:" + id)
	)


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func current_tab() -> Tab:
	return _tab


func show_tab(tab: Tab) -> void:
	_tab = tab
	refresh()


func current_question() -> String:
	return _question


# --- Aufbau -----------------------------------------------------------------------


func _ink() -> Color:
	return UiPalette.WHITE if UiPalette.high_contrast else INK


func _soft() -> Color:
	return UiPalette.WHITE if UiPalette.high_contrast else INK_SOFT


func _red() -> Color:
	return UiPalette.GOLD if UiPalette.high_contrast else INK_RED


func _build() -> void:
	var x := LEFT.position.x
	for i in TAB_NAMES.size():
		var b := _flat_button(TAB_NAMES[i])
		b.pressed.connect(show_tab.bind(i))
		b.position = Vector2(x, 8)
		b.size = Vector2(TAB_WIDTHS[i], 16)
		x += TAB_WIDTHS[i] + 1
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_panel.add_child(b)
		_tabs.append(b)
	_list_scroll = _scroll(LEFT)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	_list_scroll.add_child(_list)
	_preview = Label.new()
	_preview.position = Vector2(LEFT.position.x, LEFT.end.y - PREVIEW + 2)
	_preview.size = Vector2(LEFT.size.x, PREVIEW - 2)
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.max_lines_visible = 4
	_preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_preview.clip_text = true
	_panel.add_child(_preview)
	_page_scroll = _scroll(RIGHT)
	_page = VBoxContainer.new()
	_page.name = "Page"
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 4)
	_page_scroll.add_child(_page)
	_hint = Label.new()
	_hint.position = Vector2(RIGHT.position.x, 228)
	_hint.size = Vector2(130, 12)
	_hint.clip_text = true
	_panel.add_child(_hint)
	_close = _flat_button("Zuklappen")
	_close.tooltip_text = "J / Esc"
	_close.pressed.connect(close)
	_close.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_close.position = Vector2(RIGHT.end.x - 58, 226)
	_close.size = Vector2(58, 16)
	_panel.add_child(_close)


func _scroll(area: Rect2) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.position = area.position
	s.size = area.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(s)
	return s


## Knopf ohne Kasten: Tinte auf Papier, Auswahl als dunkler Streifen.
func _flat_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(func() -> void: UiWidgets.sound("ui_click"))
	return b


func _style(b: Button, color: Color, marked: bool) -> void:
	var fill := Color(_ink(), 0.16)
	if UiPalette.high_contrast:
		fill = Color(0.3, 0.3, 0.3)
	var on := UiThemeBuilder.box(fill, fill, 2, 0)
	var off := StyleBoxEmpty.new()
	for side in 4:
		off.set_content_margin(side, on.get_content_margin(side))
	var hover := UiThemeBuilder.box(Color(fill, fill.a * 0.6), Color(fill, 0.0), 2, 0)
	b.add_theme_stylebox_override("normal", on if marked else off)
	b.add_theme_stylebox_override("hover", on if marked else hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("disabled", off)
	for prop: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(prop, color)
	b.add_theme_color_override("font_disabled_color", Color(color, 0.6))


func _apply_page_style() -> void:
	if UiPalette.high_contrast or not ResourceLoader.exists(PAGE_TEXTURE):
		var paper := Color.BLACK if UiPalette.high_contrast else Color("d4be96")
		_panel.add_theme_stylebox_override("panel", UiThemeBuilder.box(paper, _ink()))
		return
	var sb := StyleBoxTexture.new()
	sb.texture = load(PAGE_TEXTURE)
	_panel.add_theme_stylebox_override("panel", sb)


# --- Inhalt -----------------------------------------------------------------------


func _refresh_if_open() -> void:
	if visible:
		refresh()


func refresh() -> void:
	if not is_node_ready():
		return
	_apply_page_style()
	_style(_close, _soft(), false)
	_hint.add_theme_color_override("font_color", _soft())
	_preview.visible = _tab == Tab.QUESTIONS
	_preview.add_theme_color_override("font_color", _soft())
	_list_scroll.size.y = LEFT.size.y - (PREVIEW if _tab == Tab.QUESTIONS else 0)
	_clear(_list)
	_rows.clear()
	match _tab:
		Tab.FINDS:
			_list_finds()
		Tab.QUESTIONS:
			_list_questions()
		Tab.TASKS:
			_list_quests()
	_sel[_tab] = clampi(_sel[_tab], 0, maxi(0, _rows.size() - 1))
	_update()


static func _clear(box: Container) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _list_note(text: String) -> void:
	var l := UiWidgets.label(text, _soft())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)


func _add_row(row: Dictionary, text: String) -> void:
	var b := _flat_button(text)
	b.custom_minimum_size = Vector2(0, ROW)
	b.pressed.connect(_on_row_pressed.bind(_rows.size()))
	_list.add_child(b)
	row["button"] = b
	_rows.append(row)


func _list_finds() -> void:
	var map_id := ""
	for id in Research.found_ids():
		var f := Research.get_find(id)
		if f["map"] != map_id:
			map_id = f["map"]
			_list.add_child(UiWidgets.heading(_map_name(map_id), _soft(), 13))
		_add_row({"kind": "find", "id": id}, DialogData.localize(f["title"]))
	if _rows.is_empty():
		_list_note("Noch leer.")


func _list_questions() -> void:
	var ids := Research.question_ids()
	if ids.is_empty():
		_list_note("Noch keine Frage.")
		return
	if not _question in ids:
		_question = ids[0]
	for qid in ids:
		var title := DialogData.localize(Research.get_question(qid)["title"])
		_add_row({"kind": "question", "id": qid}, title)
	_list.add_child(UiWidgets.heading("Auflegen", _soft(), 13))
	for id in Research.found_ids():
		_add_row({"kind": "find", "id": id}, DialogData.localize(Research.get_find(id)["title"]))


func _list_quests() -> void:
	for e in Quests.journal_entries():
		_add_row({"kind": "quest", "entry": e}, "")
		var row := _rows[-1]
		row["rich"] = _rich_in(row["button"], LEFT.size.x - 8)
	if _rows.is_empty():
		_list_note("Noch keine Aufgabe. Umsehen und mit Leuten reden.")


static func _map_name(map_id: String) -> String:
	var data := DialogData.read_json("res://data/maps/%s.json" % map_id)
	return str(data.get("name", map_id))


func select(index: int) -> void:
	if index < 0 or index >= _rows.size():
		return
	_sel[_tab] = index
	_update()
	_scroll_to.call_deferred(index)


func _scroll_to(index: int) -> void:
	if index < _rows.size():  # die Liste kann inzwischen neu aufgebaut sein
		_list_scroll.ensure_control_visible(_rows[index]["button"])


## Aufgabe der gewählten Zeile (Register „Aufgaben“), sonst leer.
func selected_entry() -> Dictionary:
	return _selected_row().get("entry", {})


func _selected_row() -> Dictionary:
	return _rows[_sel[_tab]] if _sel[_tab] < _rows.size() else {}


func _on_row_pressed(index: int) -> void:
	select(index)
	_activate()


## Enter oder Klick: Frage aufschlagen bzw. Fund auflegen/wegnehmen.
func _activate() -> void:
	if _tab != Tab.QUESTIONS:
		return
	var row := _selected_row()
	if row.get("kind", "") == "question":
		_question = row["id"]
		_update()
	elif row.get("kind", "") == "find" and not Research.toggle_laid(_question, row["id"]):
		UiWidgets.sound("ui_error")


func choose(index: int) -> void:
	var readings: Array = Research.get_question(_question).get("readings", [])
	if _tab != Tab.QUESTIONS or index < 0 or index >= readings.size():
		return
	if Research.choose_reading(_question, str(readings[index]["id"])):
		UiWidgets.sound("ui_click")
	else:
		UiWidgets.sound("ui_error")


func _update() -> void:
	var laid: Array[String] = []
	if _tab == Tab.QUESTIONS:
		laid = Research.laid(_question)
	_read_selected()
	for i in _rows.size():
		var row := _rows[i]
		var b: Button = row["button"]
		var color := _ink()
		var text := b.text.trim_prefix("• ").trim_prefix("» ")
		match str(row["kind"]):
			"find":
				if row["id"] in laid:
					text = "» " + text
			"question":
				if row["id"] == _question:
					text = "» " + text
			"quest":
				_write_task(row)
		if row["kind"] == "quest":
			_style(b, color, i == _sel[_tab])
			continue
		if (_tab != Tab.QUESTIONS or row["kind"] == "question") and _is_new(_key(row)):
			text = "• " + text
			color = _red()
		b.text = text
		b.tooltip_text = text
		_style(b, color, i == _sel[_tab])
	_clear(_page)
	_hint.text = HINTS[_tab]
	_page_scroll.scroll_vertical = 0
	match _tab:
		Tab.FINDS:
			if not _rows.is_empty():
				_page_find(Research.get_find(_selected_row()["id"]))
		Tab.QUESTIONS:
			_preview.text = _preview_text()
			if not _question.is_empty() and not _rows.is_empty():
				_page_question()
		Tab.TASKS:
			_page_quest(selected_entry())


## Zeile im Register „Aufgaben“: Titel, darunter was offen ist; Erledigtes durchgestrichen.
func _write_task(row: Dictionary) -> void:
	var e: Dictionary = row["entry"]
	var rich: RichTextLabel = row["rich"]
	var title := DialogKeywords.escape(str(e.title))
	if str(e.state) != Quests.ACTIVE:
		title = "[color=#%s][s]%s[/s][/color]" % [_soft().to_html(false), title]
	if _is_new(_key(row)):
		title = "[color=#%s]• %s[/color]" % [_red().to_html(false), title]
	rich.text = title
	if not str(e.todo).is_empty():
		var todo := DialogKeywords.escape(str(e.todo))
		rich.text += "\n[color=#%s]%s[/color]" % [_soft().to_html(false), todo]
	rich.add_theme_color_override("default_color", _ink())
	(row["button"] as Button).custom_minimum_size.y = rich.get_content_height() + 4


func _is_new(key: String) -> bool:
	return Research.is_unread(key) or key == _just_read


## Was rechts aufgeschlagen ist, gilt als gelesen.
func _read_selected() -> void:
	var key := _key(_selected_row())
	if _tab == Tab.QUESTIONS:
		key = "" if _question.is_empty() else "question:" + _question
	if not _searching:
		if key != _just_read:
			_just_read = key if Research.is_unread(key) else ""
		Research.mark_read(key)
	for i in _tabs.size():
		var fresh := _tab_has_new(i)
		_tabs[i].text = ("• " if fresh else "") + str(TAB_NAMES[i])
		_style(_tabs[i], _red() if fresh else _ink(), i == _tab)


func _preview_text() -> String:
	var row := _selected_row()
	if row.get("kind", "") != "find":
		return "Zwei oder drei Funde auflegen, die etwas gemeinsam haben."
	return DialogData.localize(Research.get_find(row["id"])["text"])


func _text(text: String, color: Color, node_name := "") -> Label:
	var l := UiWidgets.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = RIGHT.size.x - 10
	if not node_name.is_empty():
		l.name = node_name
	_page.add_child(l)
	return l


## Absatz mit fertigem BBCode.
func _rich(bbcode: String, color: Color, node_name := "") -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size.x = RIGHT.size.x - 10
	l.add_theme_color_override("default_color", color)
	l.text = bbcode
	if not node_name.is_empty():
		l.name = node_name
	if "[u]" in bbcode:
		_hint.text = HINT_KEYWORDS
	_page.add_child(l)
	return l


## Mehrzeiliger Text in einem Knopf.
static func _rich_in(b: Button, width: float) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.fit_content = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.position = Vector2(2, 1)
	rich.size = Vector2(width, 12)
	b.add_child(rich)
	return rich


func _title(text: String, width := RIGHT.size.x - 10) -> Label:
	var l := UiWidgets.heading(text, _ink(), 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


func _page_find(f: Dictionary) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var plate := FindPlate.new()
	plate.custom_minimum_size = Vector2(68, 60)
	plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	plate.find = f
	top.add_child(plate)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 2)
	side.add_child(_title(DialogData.localize(f["title"]), RIGHT.size.x - 84))
	var place := UiWidgets.label(DialogData.localize(f["place"]), _soft())
	place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(place)
	top.add_child(side)
	_page.add_child(top)
	var id := str(f["id"])
	var used := {}
	var quote := Party.fill_names(DialogData.localize(f["text"]))
	_rich(DialogKeywords.mark(quote, id, used), _ink(), "Quote")
	_rich(DialogKeywords.mark(DialogData.localize(f["note"]), id, used), _soft(), "Note")


func _page_question() -> void:
	var q := Research.get_question(_question)
	_page.add_child(_title(DialogData.localize(q["title"])))
	var laid := Research.laid(_question)
	var slots := FindSlots.new()
	slots.ink = _ink()
	slots.contrast = UiPalette.high_contrast
	slots.show_finds(laid)
	slots.slot_pressed.connect(func(i: int) -> void: Research.toggle_laid(_question, laid[i]))
	_page.add_child(slots)
	var struck := Research.struck(_question)
	var ready := Research.can_interpret(_question)
	var n := 0
	if q.get("open", false):
		_text("Noch keine Deutung.", _soft())
	for r: Dictionary in q["readings"]:
		n += 1
		var id := str(r["id"])
		_reading_row(n, r, struck.get(id, ""), Research.reading(_question) == id, ready)


func _reading_row(n: int, r: Dictionary, against: String, chosen: bool, ready: bool) -> void:
	var text := "%d  %s" % [n, DialogData.localize(r["text"])]
	var b := _flat_button("")
	b.name = "Reading%d" % n
	b.disabled = not against.is_empty() or not ready
	b.pressed.connect(choose.bind(n - 1))
	_style(b, _ink(), chosen)
	var rich := _rich_in(b, RIGHT.size.x - 14)
	var color := _ink() if chosen or (ready and against.is_empty()) else _soft()
	rich.add_theme_color_override("default_color", color)
	if against.is_empty():
		rich.text = text
	else:
		var title := DialogData.localize(Research.get_find(against)["title"])
		rich.text = "[s]%s[/s]\n[color=#%s]→ %s[/color]" % [text, _red().to_html(false), title]
	_page.add_child(b)
	b.custom_minimum_size = Vector2(RIGHT.size.x - 10, rich.get_content_height() + 2)


func _page_quest(e: Dictionary) -> void:
	if e.is_empty():
		return
	var state := ""
	match str(e.state):
		Quests.DONE:
			state = " (erledigt)"
		Quests.FAILED:
			state = " (gescheitert)"
	_page.add_child(_title(str(e.title) + state))
	var key := "quest:" + str(e.id)
	var used := {}
	if not str(e.todo).is_empty():
		var todo := DialogKeywords.mark(str(e.todo), key, used)
		_rich("[color=#%s]Offen:[/color] %s" % [_red().to_html(false), todo], _ink(), "Todo")
	if not str(e.description).is_empty():
		_rich(DialogKeywords.mark(str(e.description), key, used), _soft())
	var lines := PackedStringArray()
	var history: Array = e.history
	for k in range(history.size() - 1, -1, -1):  # neueste zuerst, Überholtes durchgestrichen
		if k == history.size() - 1:
			lines.append("– " + DialogKeywords.mark(str(history[k]), key, used))
		else:
			lines.append("– [s]%s[/s]" % DialogKeywords.escape(str(history[k])))
	_rich("\n".join(lines), _ink(), "Detail")


# --- Eingabe ----------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if not handle_toggle_input or not event.is_pressed():
		return
	if event.is_action_pressed(&"open_journal") and not event.is_echo():
		if visible or (Game.mode != Game.Mode.DIALOG and Game.mode != Game.Mode.COMBAT):
			toggle()
			get_viewport().set_input_as_handled()
		return
	if visible and _handle_key(event):
		get_viewport().set_input_as_handled()


func _handle_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if event.is_action_pressed(&"ui_cancel"):
		close()
	elif _is(event, &"ui_up", &"move_forward"):
		select(maxi(0, _sel[_tab] - 1))
	elif _is(event, &"ui_down", &"move_back"):
		select(mini(_rows.size() - 1, _sel[_tab] + 1))
	elif _is(event, &"ui_left", &"turn_left"):
		show_tab(posmod(_tab - 1, TAB_NAMES.size()) as Tab)
	elif _is(event, &"ui_right", &"turn_right"):
		show_tab(posmod(_tab + 1, TAB_NAMES.size()) as Tab)
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		_activate()
	elif event.is_action_pressed(&"ui_page_down", true):
		_page_scroll.scroll_vertical += 60
	elif event.is_action_pressed(&"ui_page_up", true):
		_page_scroll.scroll_vertical -= 60
	elif key and key.keycode >= KEY_1 and key.keycode <= KEY_9:
		choose(key.keycode - KEY_1)
	else:
		return false
	return true


func _is(event: InputEvent, a: StringName, b: StringName) -> bool:
	return event.is_action_pressed(a, true) or event.is_action_pressed(b, true)
