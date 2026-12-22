class_name UiGameFrame
extends Control
## Zusammenhängender Rahmen des Spielbildschirms (docs/ui-layout.md): ein Gitter aus
## Stegen mit Knoten an den Kreuzungen statt einzelner Kästchen. Liegt über allen
## Bereichen und überdeckt deren Ränder um OVERLAP Pixel, dadurch wirken Ego-Ansicht,
## Party, Karte, Log und Kampf-/Textfelder wie in einen Rahmen eingelassen.
## Die Inhalts-Rechtecke bleiben unverändert; der Rahmen füllt nur die Fugen dazwischen.

const W := 640
const H := 360
const OVERLAP := 2
## Fugen der Hauptstege. Mitte 400×250: Balken 28 + Steg 4 + Ansicht 218;
## Spalten 112, unterer Rand 98.
const COL_L := 116
const COL_R := 520
const ROW := 254
const GAP := 4
## Steg zwischen Balken und Ansicht (zeichnet `UiTopBar`, hier nur die Knoten)
const TOP_ROW := 32
## Mitte unten: Log oben, darunter Bewegung/Aktionen bzw. Kampfbefehle (#84)
const LOG_ROW := 302
## Im Kampf ist das Log kürzer, dafür haben die Befehle drei Zeilen.
const COMBAT_ROW := 290
## Oberkante des Textfelds; es ragt in die Ansicht hinein.
const TEXT_ROW := 202

const OUTLINE := Color("2e222f")
const STONE_LIGHT := Color("7f708a")
const STONE := Color("625565")
const STONE_DARK := Color("3e3546")
const BRONZE_LIGHT := Color("ab947a")
const BRONZE := Color("966c6c")
const BRONZE_DARK := Color("4c3e24")
const RIVET := Color("c7dcd0")

## Modus des unteren Rands (UiBottomBar.Mode)
var mode: int = UiBottomBar.Mode.CONTROLS:
	set(value):
		mode = value
		queue_redraw()

## Nur Außenrahmen mit Eckbeschlägen (Vollbild-Ansichten außerhalb des Spiels).
var outer_only := false


func _ready() -> void:
	add_to_group(&"ui_redraw")
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if outer_only:
		_outer()
		for x: int in [4, W - 4]:
			for y: int in [4, H - 4]:
				_knot(Vector2i(x, y), 5)
		return
	# Nebenstege zuerst, die Hauptstege laufen darüber durch. Zwischen den Party-Slots
	# gibt es bewusst keine Stege.
	draw_minor(self, Rect2i(COL_L + GAP, _inner_row(), COL_R - COL_L - GAP, GAP))
	var hr := GAP + 2 * OVERLAP
	if mode == UiBottomBar.Mode.TEXT:
		_major(Rect2i(0, ROW - OVERLAP, COL_L + GAP, hr), false)
		_major(Rect2i(COL_R, ROW - OVERLAP, W - COL_R, hr), false)
	for x: int in [COL_L, COL_R]:
		_major(Rect2i(x - OVERLAP, 0, GAP + 2 * OVERLAP, H), true)
	if mode != UiBottomBar.Mode.TEXT:
		_major(Rect2i(0, ROW - OVERLAP, W, hr), false)
	_outer()
	_knots()


## Oberkante des waagrechten Stegs in der mittleren Spalte.
func _inner_row() -> int:
	match mode:
		UiBottomBar.Mode.TEXT:
			return TEXT_ROW
		UiBottomBar.Mode.COMBAT:
			return COMBAT_ROW
	return LOG_ROW


## Hauptsteg, 8 px: Bronzelippe, Stein mit Mittelrille, Bronzelippe.
func _major(r: Rect2i, vertical: bool) -> void:
	_lines(
		r,
		vertical,
		[
			BRONZE_DARK,
			STONE_LIGHT,
			STONE,
			STONE_DARK,
			OUTLINE,
			STONE,
			STONE_DARK,
			BRONZE_LIGHT,
		]
	)


## Nebensteg (4 px), schmaler und ohne Bronze; auch für andere HUD-Teile.
static func draw_minor(canvas: CanvasItem, r: Rect2i) -> void:
	var cols: Array[Color] = [STONE_LIGHT, STONE, STONE_DARK, OUTLINE]
	for i in cols.size():
		canvas.draw_rect(Rect2i(r.position.x, r.position.y + i, r.size.x, 1), _tone(cols[i]))


func _lines(r: Rect2i, vertical: bool, cols: Array) -> void:
	for i in cols.size():
		var line := Rect2i(r.position.x, r.position.y + i, r.size.x, 1)
		if vertical:
			line = Rect2i(r.position.x + i, r.position.y, 1, r.size.y)
		draw_rect(line, _tone(cols[i]))


## Außenrahmen: 4 px Fuge + Überdeckung.
func _outer() -> void:
	var cols: Array[Color] = [OUTLINE, STONE_LIGHT, STONE, STONE_DARK, STONE_DARK, BRONZE_DARK]
	for i in cols.size():
		var c := _tone(cols[i])
		draw_rect(Rect2i(i, i, W - 2 * i, 1), c)
		draw_rect(Rect2i(i, H - 1 - i, W - 2 * i, 1), c)
		draw_rect(Rect2i(i, i, 1, H - 2 * i), c)
		draw_rect(Rect2i(W - 1 - i, i, 1, H - 2 * i), c)


func _knots() -> void:
	var mid := GAP / 2
	var xs: Array[int] = [COL_L + mid, COL_R + mid]
	var row := ROW + mid
	var inner := _inner_row()
	for x in xs:
		_knot(Vector2i(x, row), 7)
		_knot(Vector2i(x, 4), 5)
		_knot(Vector2i(x, H - 4), 5)
		_knot(Vector2i(x, inner + mid), 4)
		_knot(Vector2i(x, TOP_ROW + mid), 4)
	for x: int in [4, W - 4]:
		_knot(Vector2i(x, row), 5)
		for y: int in [4, H - 4]:
			_knot(Vector2i(x, y), 5)


## Bronzebeschlag mit Niete, `s` = halbe Kantenlänge; Ecken abgeschrägt.
func _knot(c: Vector2i, s: int) -> void:
	var r := Rect2i(c - Vector2i(s, s), Vector2i(2 * s, 2 * s))
	_plate(r, _tone(OUTLINE))
	_plate(r.grow(-1), _tone(BRONZE_DARK))
	var inner := r.grow(-2)
	if inner.size.x > 0:
		draw_rect(inner, _tone(BRONZE))
		draw_rect(Rect2i(inner.position, Vector2i(inner.size.x, 1)), _tone(BRONZE_LIGHT))
		draw_rect(Rect2i(inner.position, Vector2i(1, inner.size.y)), _tone(BRONZE_LIGHT))
	if s >= 7:
		draw_rect(inner.grow(-1), _tone(BRONZE_DARK))
		draw_rect(inner.grow(-2), _tone(BRONZE))
	if s >= 5:
		draw_rect(Rect2i(c - Vector2i(2, 2), Vector2i(4, 4)), _tone(BRONZE_DARK))
		draw_rect(Rect2i(c - Vector2i(1, 1), Vector2i(2, 2)), _tone(BRONZE_LIGHT))
		draw_rect(Rect2i(c - Vector2i(1, 1), Vector2i.ONE), _tone(RIVET))


func _plate(r: Rect2i, col: Color) -> void:
	draw_rect(Rect2i(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), col)
	draw_rect(Rect2i(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), col)


## Hoher Kontrast: schwarze Stege mit weißen Kanten.
static func _tone(c: Color) -> Color:
	if not UiPalette.high_contrast:
		return c
	return Color.WHITE if c in [STONE_LIGHT, BRONZE_LIGHT, RIVET] else Color.BLACK
