class_name SpellVfx
extends Control
## Kurzer Zauber-Effekt als 2D-Overlay über dem Dungeon-Viewport (Issue #44).
##
## Frame-Animation in festen Schritten (12 fps), keine Tweens. Zeichnet entweder
## einen Sprite-Streifen (64×64-Frames, docs/assets.md "Effekte (VFX)") oder –
## solange keine Assets da sind – prozedurale Pixelart im Stil `style`:
##   bolt, burst, beam, mist, flash, sparkle, shield, light
## Koordinaten = Basis-Pixel (Projekt 480×270), daher pixelgenau.

signal finished

const FPS := 12.0
const SPRITE_FPS := 10.0
const STYLES := ["bolt", "burst", "beam", "mist", "flash", "sparkle", "shield", "light"]
const FRAME_COUNT := {
	"bolt": 10, "burst": 8, "beam": 6, "mist": 9, "flash": 5, "sparkle": 10, "shield": 8, "light": 9
}
## Je Schule: hell, mittel, dunkel.
const PALETTES := {
	"fire": [Color("ffe080"), Color("ff8a30"), Color("c02810")],
	"ice": [Color("ffffff"), Color("9fe0ff"), Color("3a78d0")],
	"lightning": [Color("ffffff"), Color("fff27a"), Color("a080ff")],
	"arcane": [Color("ffd0ff"), Color("c060ff"), Color("6030b0")],
	"holy": [Color("ffffff"), Color("fff0a0"), Color("e0b040")],
	"nature": [Color("e0ffa0"), Color("70d050"), Color("2f7a30")],
}

var style := "burst"
var palette: Array = PALETTES["arcane"]
var frame := 0
var frame_count := 8
var sprite: Texture2D = null
## Zufallssaat – gleiche Saat ergibt identische Frames (Tests/Screenshots).
var seed_value := 1
## Automatisch weiterschalten (false: Frames per set_frame() setzen).
var autoplay := true

var _time := 0.0


## Erzeugt einen Effekt für einen Zauber im Rechteck `rect` unter `parent`.
static func spawn(parent: Node, spell: Dictionary, rect: Rect2) -> SpellVfx:
	var v := SpellVfx.new()
	v.configure(spell)
	v.position = rect.position
	v.size = rect.size
	parent.add_child(v)
	return v


## Liest Stil, Palette und optionalen Sprite-Streifen aus den Zauberdaten.
func configure(spell: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var school := str(spell.get("school", "arcane"))
	palette = PALETTES.get(school, PALETTES["arcane"])
	style = str(spell.get("vfx", ""))
	if not style in STYLES:
		style = default_style(spell)
	frame_count = FRAME_COUNT[style]
	seed_value = hash(str(spell.get("id", "")))
	var path := sprite_path(spell)
	if not path.is_empty() and ResourceLoader.exists(path):
		sprite = load(path) as Texture2D
		if sprite != null:
			frame_count = maxi(1, sprite.get_width() / maxi(1, sprite.get_height()))


static func default_style(spell: Dictionary) -> String:
	match str(spell.get("category", "")):
		"healing", "support":
			return "sparkle"
		"protection":
			return "shield"
		"utility":
			return "flash"
	return "bolt"


## Sprite-Streifen: `vfx_sprite` oder Standard je Kategorie/Schule.
static func sprite_path(spell: Dictionary) -> String:
	var explicit := str(spell.get("vfx_sprite", ""))
	if not explicit.is_empty():
		return explicit
	var key := str(spell.get("school", "arcane"))
	match str(spell.get("category", "")):
		"healing":
			key = "heal"
		"support", "protection":
			key = "buff"
	return "res://assets/gfx/vfx/%s.png" % key


func _process(delta: float) -> void:
	if not autoplay:
		return
	_time += delta
	var f := int(floor(_time * (SPRITE_FPS if sprite else FPS)))
	if f >= frame_count:
		finished.emit()
		queue_free()
		return
	if f != frame:
		set_frame(f)


func set_frame(f: int) -> void:
	frame = clampi(f, 0, frame_count - 1)
	queue_redraw()


func _draw() -> void:
	if sprite != null:
		_draw_sprite()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + frame
	var t := float(frame) / maxf(1.0, frame_count - 1)
	match style:
		"bolt":
			_draw_bolt(rng, t)
		"burst":
			_draw_burst(rng, t)
		"beam":
			_draw_beam(rng)
		"mist":
			_draw_mist(rng, t)
		"flash":
			_draw_flash(rng, t)
		"sparkle":
			_draw_sparkle(rng, t)
		"shield":
			_draw_shield(t)
		"light":
			_draw_light(rng, t)


# --- Zeichenhelfer -------------------------------------------------------------------


func _center() -> Vector2i:
	return Vector2i(int(size.x / 2), int(size.y * 0.45))


func _px(p: Vector2i, c: Color, s := 1) -> void:
	draw_rect(Rect2(p.x - s / 2, p.y - s / 2, s, s), c)


func _col(i: int, alpha := 1.0) -> Color:
	var c: Color = palette[clampi(i, 0, palette.size() - 1)]
	c.a = alpha
	return c


func _draw_sprite() -> void:
	var h := sprite.get_height()
	var src := Rect2(frame * h, 0, h, h)
	var scale_i := maxi(1, int(minf(size.x, size.y) / h))
	var dst_size := Vector2(h, h) * scale_i
	draw_texture_rect_region(sprite, Rect2(((size - dst_size) / 2.0).floor(), dst_size), src)


## Geschoss fliegt von unten (Hände der Party) zur Bildmitte, dann Einschlag.
func _draw_bolt(rng: RandomNumberGenerator, _t: float) -> void:
	var start := Vector2(size.x / 2, size.y - 4)
	var end := Vector2(_center())
	var fly_frames := 5
	if frame < fly_frames:
		var k := float(frame + 1) / fly_frames
		var p := start.lerp(end, k)
		var sz := maxi(4, int(14 - 8 * k))
		for i in range(1, 7):  # Schweif
			var q := start.lerp(end, maxf(0.0, k - i * 0.05))
			var jitter := Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
			_px(Vector2i(q) + jitter, _col(mini(i / 2, 2), 1.0 - i * 0.13), maxi(2, sz - i))
		_px(Vector2i(p), _col(2), sz + 4)
		_px(Vector2i(p), _col(1), sz + 2)
		_px(Vector2i(p), _col(0), sz)
	else:
		var k2 := float(frame - fly_frames + 1) / (frame_count - fly_frames)
		if k2 < 0.3:
			_px(_center(), _col(0), 16)
		_ring(rng, _center(), int(6 + 30 * k2), 24, k2)
		_ring(rng, _center(), int(3 + 16 * k2), 12, minf(1.0, k2 + 0.2))


## Explosion: Ring aus Pixelpartikeln, der sich in Stufen ausdehnt.
func _draw_burst(rng: RandomNumberGenerator, t: float) -> void:
	var c := _center()
	var r := int(4 + t * minf(size.x, size.y) * 0.4)
	if frame <= 2:
		_px(c, _col(1), 30 - frame * 8)
		_px(c, _col(0), 20 - frame * 6)
	_ring(rng, c, r, 40, t)
	_ring(rng, c, int(r * 0.65), 24, minf(1.0, t + 0.2))
	_ring(rng, c, int(r * 0.3), 12, minf(1.0, t + 0.4))


func _ring(rng: RandomNumberGenerator, c: Vector2i, r: int, count: int, t: float) -> void:
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.15, 0.15)
		var rr := r + rng.randi_range(-3, 3)
		var p := c + Vector2i(roundi(cos(a) * rr), roundi(sin(a) * rr * 0.75))
		var shade := 0 if t < 0.34 else (1 if t < 0.67 else 2)
		_px(p, _col(shade, 1.0 - t * 0.4), 4 if t < 0.5 else 3)


## Blitz: Zickzack-Linie von oben zur Bildmitte, jedes Frame neu, Aufblitzen.
func _draw_beam(rng: RandomNumberGenerator) -> void:
	if frame % 3 == 0:
		draw_rect(Rect2(Vector2.ZERO, size), _col(0, 0.25))
	var c := _center()
	for bolt in 2:
		var p := Vector2i(c.x + rng.randi_range(-40, 40), 0)
		while p.y < c.y:
			var nxt := p + Vector2i(rng.randi_range(-6, 6), rng.randi_range(4, 9))
			_line_px(p, nxt, _col(1 + bolt), 2)
			_line_px(p, nxt, _col(0), 1)
			if rng.randf() < 0.15:  # Abzweigung
				_line_px(p, p + Vector2i(rng.randi_range(-12, 12), 8), _col(2), 1)
			p = nxt
	_px(c, _col(0), 6)


func _line_px(a: Vector2i, b: Vector2i, c: Color, w: int) -> void:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in steps + 1:
		var k := float(i) / maxf(1.0, steps)
		_px(Vector2i(Vector2(a).lerp(Vector2(b), k).round()), c, w)


## Nebel/Frost: waagrechte Pixelbänder, die in Schritten seitlich wandern.
func _draw_mist(rng: RandomNumberGenerator, t: float) -> void:
	var alpha := clampf(1.0 - absf(t - 0.4) * 1.1, 0.3, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), _col(1, 0.12 * alpha))
	for band in 9:
		var y := int(size.y * (0.15 + band * 0.085))
		var offset := (frame * (3 + band)) % 24
		for x in range(-24 + offset, int(size.x), 5):
			if rng.randf() < 0.7:
				_px(Vector2i(x, y + rng.randi_range(-3, 3)), _col(band % 3, alpha), 3)


## Aufblitzen: Vollflächiger Blitz, dann verstreute Funken.
func _draw_flash(rng: RandomNumberGenerator, t: float) -> void:
	if frame < 3:
		draw_rect(Rect2(Vector2.ZERO, size), _col(frame / 2, 0.6 - frame * 0.2))
	for i in 40:
		var p := Vector2i(rng.randi_range(0, int(size.x)), rng.randi_range(0, int(size.y)))
		_px(p, _col(rng.randi_range(0, 2), 1.0 - t * 0.7), 3)


## Funkeln (Heilung/Segen): Pixel steigen von unten auf.
func _draw_sparkle(_rng: RandomNumberGenerator, _t: float) -> void:
	var col_rng := RandomNumberGenerator.new()
	col_rng.seed = seed_value
	for i in 44:
		var x := col_rng.randi_range(8, int(size.x) - 8)
		var speed := col_rng.randi_range(8, 18)
		var phase := col_rng.randi_range(0, 4)
		var y := int(size.y) - (frame + phase) * speed
		if y < 0 or y > size.y:
			continue
		var shade := (i + frame) % 3
		_px(Vector2i(x, y), _col(shade), 3)
		_px(Vector2i(x, y + 4), _col(2, 0.6), 2)
		if (frame + i) % 3 == 0:  # Kreuz-Glitzer
			for d in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
				_px(Vector2i(x, y) + d, _col(0), 2)


## Schild: pulsierender Rahmen aus Pixelrauten.
func _draw_shield(t: float) -> void:
	var inset := int(4 + (frame % 4) * 3)
	var alpha := 1.0 - t * 0.6
	var r := Rect2i(inset, inset, int(size.x) - inset * 2, int(size.y) - inset * 2)
	for x in range(r.position.x, r.end.x, 4):
		_px(Vector2i(x, r.position.y), _col(frame % 3, alpha), 3)
		_px(Vector2i(x, r.end.y), _col(frame % 3, alpha), 3)
	for y in range(r.position.y, r.end.y, 4):
		_px(Vector2i(r.position.x, y), _col(frame % 3, alpha), 3)
		_px(Vector2i(r.end.x, y), _col(frame % 3, alpha), 3)
	var c := _center()
	for i in 6:
		var a := TAU * i / 6.0
		var p := c + Vector2i(roundi(cos(a) * 26), roundi(sin(a) * 20))
		_px(p, _col(0, alpha), 5)
		_px(p, _col(1, alpha), 3)


## Licht: wachsender Lichtkern mit Strahlen.
func _draw_light(rng: RandomNumberGenerator, t: float) -> void:
	var c := _center()
	var r := int(5 + t * 18)
	for ring in range(r, 0, -2):
		var shade := 0 if ring < r / 2 else 1
		draw_circle(Vector2(c), ring, _col(shade, 0.35 + 0.1 * (r - ring) / maxf(1.0, r)))
	for i in 8:
		var a := TAU * i / 8.0 + frame * 0.2
		var len_i := r + 6 + rng.randi_range(0, 6)
		var tip := c + Vector2i(roundi(cos(a) * len_i), roundi(sin(a) * len_i))
		_line_px(c, tip, _col(1, 1.0 - t * 0.5), 1)
