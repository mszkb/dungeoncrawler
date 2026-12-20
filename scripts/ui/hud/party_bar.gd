class_name UiPartyBar
extends VBoxContainer
## Party-Leiste (#17): bis zu 6 Slots, aktualisiert sich über Events.party_changed /
## Events.character_changed. Klick auf einen Slot -> `member_selected(index)`.

signal member_selected(index: int)

const MAX_SLOTS := 6

var slots: Array[UiPartySlot] = []


func _ready() -> void:
	add_theme_constant_override("separation", 1)
	for i in MAX_SLOTS:
		var s := UiPartySlot.new()
		s.index = i
		s.name = "Slot%d" % i
		s.selected.connect(func(idx: int) -> void: member_selected.emit(idx))
		add_child(s)
		slots.append(s)
	Events.party_changed.connect(refresh)
	Events.character_changed.connect(func(_c: Object) -> void: refresh())
	Events.combat_ended.connect(func(_r: Dictionary) -> void: refresh())
	refresh()


func refresh() -> void:
	var members := UiData.members()
	for i in slots.size():
		var c: Object = members[i] if i < members.size() else null
		slots[i].set_character(c)
		slots[i].visible = c != null or i < 4


func _process(_delta: float) -> void:
	# Blinkende Balken bei niedrigen TP
	for s in slots:
		if s.character and float(s.character.hp) / maxf(1.0, float(s.character.hp_max)) <= 0.25:
			s.queue_redraw()
