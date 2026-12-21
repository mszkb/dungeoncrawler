class_name CombatStage
extends RefCounted
## Aufstellung der Gegner im Kampf (#80): jedes Sprite in seiner eigenen Größe
## (Bildgröße = Körpergröße), Füße einer Reihe auf einer Linie. Reicht die Breite
## nicht, rücken die Gegner erst etwas zusammen, dann schrumpft die ganze Reihe
## gemeinsam – die Größenverhältnisse bleiben erhalten.

## Maßstab der hinteren Reihe (steht weiter weg).
const BACK_SCALE := 0.75
## So weit steht die hintere Reihe höher im Bild; die Füße bleiben klar auf dem Boden.
const BACK_RAISE := 34
const GAP := 4.0
## Vordere Reihe rückt auseinander, wenn jemand dahinter steht (Platz vorausgesetzt).
const GAP_OPEN := 44.0
## Erlaubte Überlappung als Anteil der mittleren Breite (Sprites haben leere Ränder).
const MAX_OVERLAP := 0.15
const MARGIN := 4.0
## Abdunkelung der Ansicht im Kampf, damit sich die düsteren Gegner abheben.
const BACKDROP := Color(0.02, 0.015, 0.03, 0.5)


## Dunkle Fläche zwischen Dungeon-Ansicht und Gegnern.
static func backdrop(rect: Rect2) -> ColorRect:
	var c := ColorRect.new()
	c.name = "Backdrop"
	c.color = BACKDROP
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Rechtecke einer Reihe, in der Reihenfolge von `sizes`; `bottom` = Fußlinie.
static func row(
	sizes: Array, view_w: float, bottom: int, factor := 1.0, max_gap := GAP
) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if sizes.is_empty():
		return out
	var avail := view_w - 2.0 * MARGIN
	var sum := 0.0
	for s: Vector2 in sizes:
		sum += s.x * factor
	var gaps := sizes.size() - 1
	var gap := max_gap
	if gaps > 0:
		gap = clampf((avail - sum) / gaps, -MAX_OVERLAP * sum / sizes.size(), max_gap)
	var total := sum + gap * gaps
	var shrink := minf(1.0, avail / total)
	var x := (view_w - total * shrink) / 2.0
	for s: Vector2 in sizes:
		var size := (s * factor * shrink).floor()
		out.append(Rect2(Vector2(floorf(x), bottom - size.y), size))
		x += (s.x * factor + gap) * shrink
	return out


## Beide Reihen: [vorn, hinten]. Stünde die hintere Reihe genau hinter der vorderen,
## wird sie um einen halben Platz versetzt.
static func layout(front: Array, back: Array, view_w: float, bottom: int) -> Array:
	var f := row(front, view_w, bottom, 1.0, GAP if back.is_empty() else GAP_OPEN)
	var b := row(back, view_w, bottom - BACK_RAISE, BACK_SCALE)
	if not f.is_empty() and not b.is_empty() and f.size() % 2 == b.size() % 2:
		var shift := (f[-1].end.x - f[0].position.x) / f.size() / 2.0
		shift = floorf(clampf(shift, 0.0, maxf(0.0, view_w - MARGIN - b[-1].end.x)))
		for i in b.size():
			b[i].position.x += shift
	return [f, b]
