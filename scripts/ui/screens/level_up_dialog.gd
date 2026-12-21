class_name UiLevelUpDialog
extends UiScreen
## Level-Up-Dialog (#19): freie Attribut- (und Skill-)Punkte verteilen.
## Übernahme über `character.apply_level_up({"attributes": {...}, "skills": {...}})`,
## falls Klassen & Party das anbietet; sonst direkt in attributes/skills.

signal applied(character: Object)

var member_index := 0
var character: Object = null
## Vorläufige Verteilung
var attr_alloc: Dictionary = {}
var skill_alloc: Dictionary = {}

var _title: Label
var _points: Label
var _attr_grid: GridContainer
var _skill_box: VBoxContainer
var _skill_grid: GridContainer
var _btn_ok: Button


func build() -> void:
	var root := make_window("Stufenaufstieg", Rect2(110, 30, 260, 210))
	_title = UiWidgets.label("")
	root.add_child(_title)
	_points = UiWidgets.label("", UiPalette.accent())
	root.add_child(_points)
	_attr_grid = GridContainer.new()
	_attr_grid.columns = 4
	root.add_child(_attr_grid)
	_skill_box = VBoxContainer.new()
	root.add_child(_skill_box)
	_skill_box.add_child(UiWidgets.label("Fertigkeiten", UiPalette.accent()))
	_skill_grid = GridContainer.new()
	_skill_grid.columns = 4
	_skill_box.add_child(_skill_grid)
	root.add_child(UiWidgets.spacer())
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(hb)
	hb.add_child(UiWidgets.button("Zurücksetzen", _reset))
	_btn_ok = UiWidgets.button("Übernehmen", apply)
	_btn_ok.name = "Apply"
	hb.add_child(_btn_ok)


func _init() -> void:
	super._init()
	open_sound = "level_up"


func setup(arg: Variant) -> void:
	member_index = int(arg)
	var members := UiData.members()
	character = members[member_index] if member_index < members.size() else null
	_reset()


func attr_points() -> int:
	return (
		int(character.get("attribute_points"))
		if character and "attribute_points" in character
		else 0
	)


func skill_points() -> int:
	return int(character.get("skill_points")) if character and "skill_points" in character else 0


func remaining_attr() -> int:
	return attr_points() - _sum(attr_alloc)


func remaining_skill() -> int:
	return skill_points() - _sum(skill_alloc)


static func _sum(d: Dictionary) -> int:
	var s := 0
	for k in d:
		s += int(d[k])
	return s


func add_attr(attr: String, delta: int) -> void:
	var cur := int(attr_alloc.get(attr, 0))
	if (delta > 0 and remaining_attr() <= 0) or cur + delta < 0:
		return
	attr_alloc[attr] = cur + delta
	refresh()


func add_skill(skill: String, delta: int) -> void:
	var cur := int(skill_alloc.get(skill, 0))
	if (delta > 0 and remaining_skill() <= 0) or cur + delta < 0:
		return
	skill_alloc[skill] = cur + delta
	refresh()


func _reset() -> void:
	attr_alloc.clear()
	skill_alloc.clear()
	if is_open:
		refresh()


func refresh() -> void:
	if character == null:
		return
	_title.text = "%s erreicht Stufe %d!" % [character.display_name, int(character.level)]
	_points.text = "Attributpunkte: %d" % remaining_attr()
	if skill_points() > 0:
		_points.text += "   Skillpunkte: %d" % remaining_skill()
	var attr_names := {}
	for a: String in UiData.ATTRIBUTES:
		attr_names[a] = UiData.attribute_name(a)
	_fill(_attr_grid, attr_names, character.attributes, attr_alloc, add_attr, remaining_attr())
	_skill_box.visible = skill_points() > 0
	if _skill_box.visible:
		var names := {}
		for s: String in character.skills:
			names[s] = UiData.skill_name(s)
		if character.has_method("learnable_skills"):
			for s: String in character.learnable_skills():
				names[s] = UiData.skill_name(s)
		_fill(_skill_grid, names, character.skills, skill_alloc, add_skill, remaining_skill())
	_btn_ok.disabled = _sum(attr_alloc) + _sum(skill_alloc) == 0


func _fill(
	g: GridContainer,
	names: Dictionary,
	base: Dictionary,
	alloc: Dictionary,
	fn: Callable,
	left: int
) -> void:
	for child in g.get_children():
		child.queue_free()
	for key: String in names:
		var plus := int(alloc.get(key, 0))
		var l := UiWidgets.label(names[key], UiPalette.MUTED)
		l.custom_minimum_size = Vector2(90, 0)
		g.add_child(l)
		var minus := UiWidgets.button("-", fn.bind(key, -1))
		minus.disabled = plus <= 0
		minus.custom_minimum_size = Vector2(12, 12)
		g.add_child(minus)
		var v := UiWidgets.label(
			"%d" % (int(base.get(key, 0)) + plus), UiPalette.GREEN if plus > 0 else UiPalette.text()
		)
		v.custom_minimum_size = Vector2(20, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(v)
		var p := UiWidgets.button("+", fn.bind(key, 1))
		p.name = "Plus_%s" % key
		p.disabled = left <= 0
		p.custom_minimum_size = Vector2(12, 12)
		g.add_child(p)


func apply() -> void:
	if character == null:
		return
	if character.has_method("apply_level_up"):
		character.call(
			"apply_level_up",
			{"attributes": attr_alloc.duplicate(), "skills": skill_alloc.duplicate()}
		)
	elif character.has_method("spend_attribute_point"):
		for attr: String in attr_alloc:
			for i in int(attr_alloc[attr]):
				character.spend_attribute_point(attr)
		for skill: String in skill_alloc:
			for i in int(skill_alloc[skill]):
				character.learn_skill(skill)
	else:
		for attr: String in attr_alloc:
			character.attributes[attr] = (
				int(character.attributes.get(attr, 0)) + int(attr_alloc[attr])
			)
		for skill: String in skill_alloc:
			character.skills[skill] = int(character.skills.get(skill, 0)) + int(skill_alloc[skill])
		if "attribute_points" in character:
			character.attribute_points = remaining_attr()
		if "skill_points" in character:
			character.skill_points = remaining_skill()
	Events.log_message("%s wird stärker." % character.display_name, "info")
	Events.character_changed.emit(character)
	applied.emit(character)
	attr_alloc.clear()
	skill_alloc.clear()
	close()
