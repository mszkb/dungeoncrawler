class_name CombatStage
extends RefCounted
## Aufstellung der Gegner im Kampf (#80): eine geschlossene Gruppe mitten vor der Party.
## Gerechnet wird mit dem sichtbaren Körper (ohne leeren Bildrand). Die Körper überlappen
## leicht, jeder zweite steht einen halben Schritt zurück, der größte in der Mitte.
## Bildgröße = Körpergröße; Große wirken zusätzlich größer (`GIANTS`) und dürfen unten und
## seitlich aus dem Bild ragen, ihr Kopf bleibt sichtbar. Die hintere Reihe ist kleiner.
## Reicht die Breite nicht, rücken sie enger, erst danach schrumpft die ganze Gruppe.

## Ab dieser Bildhöhe größer gezeichnet: [Höhe, Faktor], größte zuerst.
const GIANTS := [[160.0, 1.5], [128.0, 1.25]]
## So nah kommt ein Kopf dem oberen Rand; was zu hoch ist, ragt unten hinaus.
const HEAD_ROOM := 14.0
## So weit dürfen Riesen seitlich aus dem Bild ragen.
const BLEED := 34.0
## Maßstab der hinteren Reihe (steht weiter weg).
const BACK_SCALE := 0.85
## So weit steht die hintere Reihe höher im Bild; die Füße bleiben klar auf dem Boden.
const BACK_RAISE := 34.0
## Halber Schritt zurück innerhalb einer Reihe.
const STEP_RAISE := 7.0
## Überlappung als Anteil der mittleren Körperbreite zweier Nachbarn.
const OVERLAP := 0.22
## Vor einer hinteren Reihe steht die vordere etwas lockerer, damit man durchsieht.
const OVERLAP_OPEN := 0.06
const MAX_OVERLAP := 0.4
const MARGIN := 4.0
## Helligkeit: vorn, einen halben Schritt zurück, hintere Reihe.
const SHADE_STEP := 0.82
const SHADE_BACK := 0.7
## Platz für die Lebensbalken unter den Füßen.
const BAR_GAP := 2.0
## Abdunkelung der Ansicht im Kampf, damit sich die düsteren Gegner abheben.
const BACKDROP := Color(0.02, 0.015, 0.03, 0.5)


## Platz eines Gegners in der Ansicht.
class Spot:
	extends RefCounted
	var rect: Rect2  ## ganzes Bild
	var body: Rect2  ## sichtbarer Körper
	var bar: Rect2  ## Lebensbalken
	var shade := 1.0
	var back := false
	var depth := 0  ## Zeichenfolge, kleiner = weiter hinten


## Dunkle Fläche zwischen Dungeon-Ansicht und Gegnern.
static func backdrop(rect: Rect2) -> ColorRect:
	var c := ColorRect.new()
	c.name = "Backdrop"
	c.color = BACKDROP
	c.position = rect.position
	c.size = rect.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func giant_zoom(height: float) -> float:
	for g: Array in GIANTS:
		if height >= g[0]:
			return g[1]
	return 1.0


## Plätze von links nach rechts als Indizes: der größte Körper in die Mitte, die übrigen
## abwechselnd daneben. Bei gleich großen Gegnern bleibt die Reihenfolge.
static func order(bodies: Array) -> Array[int]:
	var out: Array[int] = []
	for i in bodies.size():
		out.append(i)
	var same := bodies.all(func(b: Rect2) -> bool: return absf(b.size.y - bodies[0].size.y) < 12.0)
	if same:
		return out
	var by_size := out.duplicate()
	by_size.sort_custom(
		func(a: int, b: int) -> bool:
			var d: float = bodies[a].size.y - bodies[b].size.y
			return a < b if is_zero_approx(d) else d > 0.0
	)
	out.clear()
	for k in by_size.size():
		if k % 2 == 0:
			out.push_front(by_size[k])
		else:
			out.push_back(by_size[k])
	return out


## Beide Reihen: [vorn, hinten], je eine Liste von `Spot` in der Reihenfolge der Eingabe.
## `sizes` = Bildgrößen, `bodies` = sichtbarer Bereich im Bild. Ohne vordere Reihe rückt
## die hintere auf.
static func layout(sizes: Array, bodies: Array, view: Vector2, bottom: float) -> Array:
	if bodies[0].is_empty() and not bodies[1].is_empty():
		return [[], layout([sizes[1], []], [bodies[1], []], view, bottom)[0]]
	var tight := OVERLAP if bodies[1].is_empty() else OVERLAP_OPEN
	var tight_back := OVERLAP
	var zoom := 1.0
	var rows: Array = []
	for _try in 40:
		rows = [
			_row(sizes[0], bodies[0], zoom, tight, bottom, false),
			_row(sizes[1], bodies[1], zoom * BACK_SCALE, tight_back, bottom - BACK_RAISE, true),
		]
		_offset_back(rows[0], rows[1])
		var span := _span(rows[0] + rows[1])
		var avail := view.x - 2.0 * MARGIN
		if sizes[0].any(func(v: Vector2) -> bool: return giant_zoom(v.y) >= GIANTS[0][1]):
			avail = view.x + 2.0 * BLEED
		if span.y - span.x <= avail:
			break
		if tight < MAX_OVERLAP:
			tight += 0.04
			tight_back = maxf(tight_back, tight)
		else:
			zoom *= minf(0.98, avail / (span.y - span.x))
	_center(rows[0] + rows[1], view.x)
	_place_bars(rows[0], view.x, bottom)
	_place_bars(rows[1], view.x, bottom)
	return rows


static func _row(
	sizes: Array, bodies: Array, zoom: float, overlap: float, feet: float, back: bool
) -> Array:
	var spots: Array = []
	spots.resize(bodies.size())
	var x := 0.0
	var last := 0.0
	var line := order(bodies)
	@warning_ignore("integer_division")
	var middle := bodies.size() / 2
	for k in line.size():
		var i := line[k]
		var body: Rect2 = bodies[i]
		var scale := zoom * giant_zoom(sizes[i].y)
		var w := body.size.x * scale
		if k > 0:
			x += (last + w) / 2.0 * (1.0 - overlap)
		last = w
		var s := Spot.new()
		var behind := absi(k - middle) % 2 == 1
		var foot := feet - (STEP_RAISE if behind else 0.0)
		foot = maxf(foot, HEAD_ROOM - (STEP_RAISE if behind else 0.0) + body.size.y * scale)
		s.rect.size = (sizes[i] * scale).floor()
		s.body.size = (body.size * scale).floor()
		s.rect.position = Vector2(
			floorf(x - w / 2.0 - body.position.x * scale), floorf(foot - body.end.y * scale)
		)
		s.body.position = s.rect.position + (body.position * scale).floor()
		s.shade = (SHADE_BACK if back else 1.0) * (SHADE_STEP if behind else 1.0)
		s.back = back
		s.depth = (0 if back else 100) + (0 if behind else 50) + k
		spots[i] = s
	return spots


## Hintere Reihe in die Lücken der vorderen: bei gleicher Parität um einen halben Platz.
static func _offset_back(front: Array, back: Array) -> void:
	if front.is_empty() or back.is_empty():
		return
	var f := _span(front)
	var b := _span(back)
	var shift := (f.x + f.y - b.x - b.y) / 2.0
	if front.size() % 2 == back.size() % 2:
		shift += (f.y - f.x) / front.size() / 2.0
	for s: Spot in back:
		_move(s, floorf(shift))


static func _center(spots: Array, view_w: float) -> void:
	if spots.is_empty():
		return
	var span := _span(spots)
	var shift := floorf((view_w - span.x - span.y) / 2.0)
	for s: Spot in spots:
		_move(s, shift)


static func _move(s: Spot, dx: float) -> void:
	s.rect.position.x += dx
	s.body.position.x += dx


## Linker und rechter Rand der Körper.
static func _span(spots: Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for s: Spot in spots:
		out = Vector2(minf(out.x, s.body.position.x), maxf(out.y, s.body.end.x))
	return out


## Balken vorn auf einer Linie unter den Füßen, hinten über dem Kopf. Nachbarn teilen sich
## den Platz, die Balken berühren sich nie.
static func _place_bars(spots: Array, view_w: float, bottom: float) -> void:
	for s: Spot in spots:
		var mid := s.body.get_center().x
		var half := s.body.size.x / 2.0
		for o: Spot in spots:
			if o != s:
				var other := absf(o.body.get_center().x - mid)
				half = minf(half, other * s.body.size.x / (s.body.size.x + o.body.size.x))
		half = floorf(maxf(6.0, half - 2.0))
		var y := bottom + BAR_GAP
		if s.back:
			y = maxf(2.0, s.body.position.y - 5.0)
		var left := maxf(MARGIN, floorf(mid) - half)
		s.bar = Rect2(left, y, minf(view_w - MARGIN, floorf(mid) + half) - left, 2.0)
