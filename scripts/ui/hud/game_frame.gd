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
## Fugen der Hauptstege (Mitte 400×250, Spalten 112, unterer Rand 98)
const COL_L := 116
const COL_R := 520
const ROW := 254
const GAP := 4
## Teilung unten: Log | Bewegung/Kompass, darin Pfeile / Kompass
const PAD_X := 432
const PAD_ROW := 303
## Kampf: Befehle | Kampf-Log
const COMBAT_X := 340

## Höhe des Auslaufs am unteren Bildrand im Text-Modus
const FADE_H := 20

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
	var bottom_y := ROW + GAP
	var bottom_h := H - GAP - bottom_y
	if mode == UiBottomBar.Mode.CONTROLS:
		_minor(Rect2i(PAD_X, bottom_y, GAP, bottom_h), true)
		_minor(Rect2i(PAD_X + GAP, PAD_ROW, COL_R - PAD_X - GAP, GAP), false)
	elif mode == UiBottomBar.Mode.COMBAT:
		_minor(Rect2i(COMBAT_X, bottom_y, GAP, bottom_h), true)
	# Unten laufen die Hauptstege nur im Controls-Modus bis zum Rand durch
	var col_h := H if mode == UiBottomBar.Mode.CONTROLS else ROW + GAP
	for x: int in [COL_L, COL_R]:
		_major(Rect2i(x - OVERLAP, 0, GAP + 2 * OVERLAP, col_h), true)
	if mode == UiBottomBar.Mode.TEXT:
		_fade()
	else:
		_major(Rect2i(0, ROW - OVERLAP, W, GAP + 2 * OVERLAP), false)
	_outer()
	_knots()


## Text-Modus: keine Kante zwischen Ansicht und Text, die Ansicht läuft ins Dunkel aus.
func _fade() -> void:
	if UiPalette.high_contrast:
		return
	var x := COL_L + GAP + OVERLAP
	var w := COL_R - OVERLAP - x
	for i in FADE_H / 2:
		var a := pow(float(i + 1) / (FADE_H / 2.0), 1.5)
		draw_rect(Rect2i(x, ROW - FADE_H + 2 * i, w, 2), Color(OUTLINE, a))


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


## Nebensteg (4 oder 5 px), schmaler und ohne Bronze.
func _minor(r: Rect2i, vertical: bool) -> void:
	var cols: Array[Color] = [STONE_LIGHT, STONE, STONE_DARK, OUTLINE]
	if (r.size.x if vertical else r.size.y) == 5:
		cols.insert(1, STONE)
	_lines(r, vertical, cols)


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
	for x in xs:
		_knot(Vector2i(x, row), 7)
		_knot(Vector2i(x, 4), 5)
		if mode == UiBottomBar.Mode.CONTROLS:
			_knot(Vector2i(x, H - 4), 5)
	for x: int in [4, W - 4]:
		if mode != UiBottomBar.Mode.TEXT:
			_knot(Vector2i(x, row), 5)
		for y: int in [4, H - 4]:
			_knot(Vector2i(x, y), 5)
	if mode == UiBottomBar.Mode.CONTROLS:
		_knot(Vector2i(PAD_X + mid, row), 5)
		_knot(Vector2i(PAD_X + mid, PAD_ROW + mid), 3)
		_knot(Vector2i(COL_R + mid, PAD_ROW + mid), 4)
		_knot(Vector2i(PAD_X + mid, H - 4), 4)
	elif mode == UiBottomBar.Mode.COMBAT:
		_knot(Vector2i(COMBAT_X + mid, row), 5)
		_knot(Vector2i(COMBAT_X + mid, H - 4), 4)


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
func _tone(c: Color) -> Color:
	if not UiPalette.high_contrast:
		return c
	return Color.WHITE if c in [STONE_LIGHT, BRONZE_LIGHT, RIVET] else Color.BLACK
