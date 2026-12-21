class_name UiPartyBar
extends Control
## Party-Panels (#17, #72): zwei Spalten links und rechts der Ego-Ansicht.
## Links die Vorderreihe (row 0), rechts die Hinterreihe (row 1), je bis zu 3 Slots.
## Der Knoten selbst ist bildschirmfüllend und ignoriert die Maus; nur die Spalten
## (`left_rect`/`right_rect`) zeichnen. Aktualisiert sich über Events.party_changed /
## Events.character_changed. Klick auf einen Slot -> `member_selected(index)` mit dem
## Index in Party.members.

signal member_selected(index: int)

const MAX_SLOTS := 6
const PER_COLUMN := 3

## Spalten in Basis-Pixeln (siehe docs/ui-layout.md).
@export var left_rect := Rect2(4, 4, 112, 250)
@export var right_rect := Rect2(524, 4, 112, 250)

## Slots 0–2 links (vorne), 3–5 rechts (hinten).
var slots: Array[UiPartySlot] = []
var left_column: VBoxContainer
var right_column: VBoxContainer
var active_member: Object = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_column = _column("Front", left_rect)
	right_column = _column("Back", right_rect)
	for i in MAX_SLOTS:
		var s := UiPartySlot.new()
		s.name = "Slot%d" % i
		s.selected.connect(func(idx: int) -> void: member_selected.emit(idx))
		(left_column if i < PER_COLUMN else right_column).add_child(s)
		slots.append(s)
	Events.party_changed.connect(refresh)
	Events.character_changed.connect(func(_c: Object) -> void: refresh())
	Events.combat_ended.connect(func(_r: Dictionary) -> void: refresh())
	refresh()


func _column(column_name: String, rect: Rect2) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.name = column_name
	vb.position = rect.position
	vb.size = rect.size
	vb.add_theme_constant_override("separation", 5)
	add_child(vb)
	return vb


## Verteilt die Mitglieder: Vorderreihe links, Hinterreihe rechts (Überlauf in freie Slots).
static func split_members(members: Array) -> Array:
	var front: Array = []
	var back: Array = []
	for c: Object in members:
		if int(c.get("row") if c.get("row") != null else 0) == 0 and front.size() < PER_COLUMN:
			front.append(c)
		else:
			back.append(c)
	while back.size() > PER_COLUMN and front.size() < PER_COLUMN:
		front.append(back.pop_back())
	return [front, back]


func refresh() -> void:
	var members := UiData.members()
	var cols := split_members(members)
	for i in slots.size():
		var col: Array = cols[0] if i < PER_COLUMN else cols[1]
		var j := i % PER_COLUMN
		var c: Object = col[j] if j < col.size() else null
		slots[i].index = members.find(c) if c else -1
		slots[i].highlighted = c != null and c == active_member
		slots[i].set_character(c)


## Slot des Charakters (oder null).
func slot_for(c: Object) -> UiPartySlot:
	for s in slots:
		if s.character == c and c != null:
			return s
	return null


## Hebt den Charakter hervor, der gerade handelt (Kampf); null = keiner.
func set_active_member(c: Object) -> void:
	active_member = c
	for s in slots:
		var on := c != null and s.character == c
		if s.highlighted != on:
			s.highlighted = on
			s.queue_redraw()


## TP/MP im Slot zeigen (aus, solange die Kampf-UI sie darüber zeichnet).
func set_bars_visible(on: bool) -> void:
	for s in slots:
		s.bars_visible = on


func _process(_delta: float) -> void:
	# Blinkende Balken bei niedrigen TP
	for s in slots:
		if s.character and float(s.character.hp) / maxf(1.0, float(s.character.hp_max)) <= 0.25:
			s.queue_redraw()
