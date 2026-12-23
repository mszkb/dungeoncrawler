class_name CombatUiWidgets
extends RefCounted
## Bau-Hilfen der Kampf-UI (#38): Label, Panel, Balken – ohne Theme-Eingriff,
## Schrift kommt aus dem Projekt-Theme.

## Kantenlänge eines Effekt-Bilds (assets/gfx/vfx).
const VFX_SIZE := 64


static func label(parent: Node, pos: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.position = pos + inset_for(parent)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Versatz für Inhalte in Kampf-Panels mit Skin-Rahmen (#80): Texte/Balken nicht auf
## dem Ornament. Ohne Skin-Textur oder bei Hohem Kontrast kein Versatz.
static func inset_for(parent: Node) -> Vector2:
	if not parent is Panel:
		return Vector2.ZERO
	if str((parent as Panel).theme_type_variation).begins_with("Field"):
		return Vector2(3, 3)
	if not str((parent as Panel).theme_type_variation).begins_with("CombatPanel"):
		return Vector2.ZERO
	if UiPalette.high_contrast or UiSkin.current().combat_panel == null:
		return Vector2.ZERO
	return Vector2(2, 3)


## Panel mit Theme-Typvariante (#80: CombatPanel, CombatPanelSolid, CombatPanelActive);
## Aussehen kommt aus dem Projekt-Theme bzw. dem UI-Skin.
static func panel(parent: Node, rect: Rect2, variation: StringName) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.theme_type_variation = variation
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## Balken: [Hintergrund, Füllung]; die Füllung ist Kind des Hintergrunds.
static func bar(parent: Node, rect: Rect2, color: Color, dark: Color) -> Array[ColorRect]:
	var bg := ColorRect.new()
	bg.position = rect.position + inset_for(parent)
	bg.size = rect.size
	bg.color = dark
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.size = rect.size
	fg.color = color
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(fg)
	var out: Array[ColorRect] = [bg, fg]
	return out


## Zahl mittig im Balken, mit Kontur (wie UiPartySlot außerhalb des Kampfs).
static func bar_label(bg: ColorRect) -> Label:
	var l := label(bg, Vector2.ZERO, UiPalette.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_top = -2
	l.offset_bottom = 2
	l.add_theme_color_override("font_outline_color", UiPalette.INK)
	l.add_theme_constant_override("outline_size", 3)
	return l


## Dunkle Kontur, damit Texte über hellem Himmel lesbar bleiben.
static func outline(labels: Array[Label], color: Color) -> void:
	for l in labels:
		l.add_theme_color_override("font_outline_color", color)
		l.add_theme_constant_override("outline_size", 4)


## Kopfzeile eines Party-Felds im Spielrahmen: Der Name steht schon im Slot, die Zeile
## zeigt stattdessen Zug, Ziel oder den gewählten Befehl.
static func frameless_row(node: Dictionary, active: bool, targeted: bool) -> void:
	var row: Label = node["name"]
	var cmd: Label = node["cmd"]
	cmd.visible = false
	row.text = "Am Zug" if active else ("Ziel" if targeted else cmd.text)
	if not active and not targeted:
		row.add_theme_color_override("font_color", UiPalette.accent())


## Aufsteigende Schrift zu einem Treffer: [Text, Farbe], leer = nichts anzeigen.
static func hit_label(hit: Dictionary) -> Array:
	var amount := int(hit.get("amount", 0))
	var labels := {
		"damage": [str(amount), CombatUI.C_GOLD if hit.get("crit", false) else CombatUI.C_TEXT],
		"heal": ["+%d" % amount, CombatUI.C_GREEN],
		"mana": ["+%d MP" % amount, CombatUI.C_BLUE],
		"miss": ["Verfehlt", CombatUI.C_DIM],
		"block": ["Block", CombatUI.C_DIM],
		"immune": ["Immun", CombatUI.C_DIM],
		"resist": ["Widersteht", CombatUI.C_DIM],
		"status": [CombatStatus.display_name(str(hit.get("status", ""))), CombatUI.C_BLUE],
		"cure": ["Geheilt", CombatUI.C_GREEN],
		"revive": ["Lebt!", CombatUI.C_GREEN],
	}
	return labels.get(str(hit["kind"]), [])


## Wo der Zaubereffekt erscheint: ein Gegner groß, mehrere Gegner und Party-Felder klein.
static func vfx_rects(ev: Dictionary, enemies: Dictionary, party: Dictionary) -> Array[Rect2]:
	var nodes: Dictionary = {}
	for hit: Dictionary in ev.get("hits", []):
		var id := str(hit["target"])
		if enemies.has(id):
			nodes[id] = enemies[id]["sprite"]
		elif party.has(id):
			nodes[id] = party[id]["panel"]
	var big := nodes.size() == 1 and enemies.has(nodes.keys()[0])
	var side := VFX_SIZE * (2 if big else 1)
	var rects: Array[Rect2] = []
	for node: Control in nodes.values():
		var center := node.get_global_rect().get_center()
		rects.append(Rect2((center - Vector2(side, side) / 2.0).floor(), Vector2(side, side)))
	return rects
