class_name UiBookShelf
extends Control
## Feld unten rechts: Steinnische mit drei dicken Bänden (Forscherbuch, Karte, Zauberbuch),
## darunter Steinknöpfe mit Symbol (Rasten, Menü). Das Bild füllt das Feld; angeklickt
## werden die Bücher selbst. Aufrufe laufen über `action_requested` an GameLayout.

signal action_requested(method: String)

const ART := "res://assets/gfx/ui/book_niche.png"
const ART_SIZE := Vector2(112, 71)
const GAP := 4
## Aktion, Input-Action, Name, Umriss im Regalbild
const BOOKS := [
	[
		"open_journal",
		&"open_journal",
		"Forscherbuch",
		[3, 7, 10, 5, 28, 2, 41, 3, 41, 61, 22, 68, 4, 66]
	],
	[
		"toggle_automap",
		&"toggle_automap",
		"Karte",
		[42, 7, 44, 4, 53, 4, 54, 1, 66, 3, 66, 5, 73, 5, 75, 58, 62, 67, 42, 66]
	],
	["open_spellbook", &"open_spellbook", "Zauberbuch", [73, 13, 98, 6, 109, 57, 96, 66, 84, 67]],
]
## Aktion, Input-Action, Name, Symbol (assets/gfx/icons/ui)
const STONES := [
	["rest", &"rest", "Rasten", "camp"],
	["open_idle", &"", "Basis", "home"],
	["toggle_menu", &"pause", "Menü", "settings"],
]
const DIM := Color(0.5, 0.48, 0.54)

var disabled := false:
	set(value):
		disabled = value
		for b: Button in find_children("*", "Button", true, false):
			# Das Menü bleibt wie die Esc-Taste immer erreichbar
			b.disabled = value and b.name != &"ToggleMenu"
		queue_redraw()

var _art: Texture2D


func _ready() -> void:
	_art = load(ART)
	for spec: Array in BOOKS:
		var outline := PackedVector2Array()
		for i in range(0, spec[3].size(), 2):
			outline.append(Vector2(spec[3][i], spec[3][i + 1]))
		var b := UiBookButton.new()
		b.setup(_art, outline)
		_wire(b, spec)
		add_child(b)
	(get_node("OpenJournal") as Control).add_child(UiNewsMark.new())
	var row := HBoxContainer.new()
	row.name = "Stones"
	row.position = Vector2(2, ART_SIZE.y + GAP)
	row.size = Vector2(size.x - 4, size.y - row.position.y - 2)
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	for spec: Array in STONES:
		if spec[0] == "open_idle" and not Idle.enabled:
			continue
		var b := UiWidgets.button("")
		b.icon = UiIcons.asset_icon(spec[3])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.theme_type_variation = &"StoneButton"
		_wire(b, spec)
		row.add_child(b)


func _wire(b: Button, spec: Array) -> void:
	b.name = str(spec[0]).to_pascal_case()
	b.tooltip_text = UiInputHints.tip(spec[1], spec[2])
	if b is UiBookButton:
		b.pressed.connect(UiWidgets.sound.bind("ui_click"))
	b.pressed.connect(func() -> void: action_requested.emit(str(spec[0])))


func _draw() -> void:
	draw_texture(_art, Vector2.ZERO, DIM if disabled else Color.WHITE)
	UiGameFrame.draw_minor(self, Rect2i(0, int(ART_SIZE.y), int(size.x), GAP))
