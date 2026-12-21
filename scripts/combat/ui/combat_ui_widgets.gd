class_name CombatUiWidgets
extends RefCounted
## Bau-Hilfen der Kampf-UI (#38): Label, Panel, Balken – ohne Theme-Eingriff,
## Schrift kommt aus dem Projekt-Theme.


static func label(parent: Node, pos: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Panel mit eigener StyleBox (Rahmenfarbe lässt sich später pro Panel ändern).
static func panel(parent: Node, rect: Rect2, bg: Color, border: Color) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## Balken: [Hintergrund, Füllung]; die Füllung ist Kind des Hintergrunds.
static func bar(parent: Node, rect: Rect2, color: Color, dark: Color) -> Array[ColorRect]:
	var bg := ColorRect.new()
	bg.position = rect.position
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
