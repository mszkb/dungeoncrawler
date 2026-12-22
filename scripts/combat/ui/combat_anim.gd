class_name CombatAnim
extends RefCounted
## Gegner-Animation im Kampf im Stil von Wizardry 7 (#80): wenige harte Posen, keine
## Tweens. In Ruhe zuckt jeder Gegner etwa einmal pro Sekunde (zeitversetzt), beim
## Angriff springt er starr nach vorn, blitzt auf und steht wieder da.
## Nur das Sprite bewegt sich, Klickfläche und HP-Balken bleiben stehen.
##
## Optionale Zusatzbilder neben dem Sprite, gleicher Maßstab, Füße unten mittig:
## `<id>_idle.png` (wechselt mit dem Grundbild) und `<id>_attack.png` (darf größer sein).
## Ohne sie wird das Grundbild versetzt, gestaucht und beim Sprung vergrößert.
## Abschaltbar über die Option `enemy_anim`.

const OPTION := "enemy_anim"
const IDLE_PERIOD := 1.0
## Dauer einer Zuck-Pose; jedes Zucken besteht aus zwei Posen.
const IDLE_STEP := 0.1
## [Versatz x, Stauchung in der Höhe, Verbreiterung] in Schritten von `unit()`.
const REST := [0, 0, 0]
const IDLE_POSES := [
	[[1, 1, 0], [-1, 0, 0]],
	[[0, 2, 1], [0, 1, 0]],
	[[-1, 0, 0], [-1, 1, 1]],
]
## Angriff: [Endzeit, Vergrößerung, Versatz nach unten, Helligkeit].
const ATTACK_STEPS := [
	[0.07, 0.94, 0.0, 1.0],
	[0.14, 1.2, 5.0, 2.2],
	[0.28, 1.2, 5.0, 1.0],
	[0.35, 1.06, 2.0, 1.0],
]
## Mit eigenem Ruhebild: so lange steht jedes der beiden Bilder.
const FRAME_HOLD := 0.75
const NO_LUNGE := ["defend", "wait", "flee", "item"]

var _units: Dictionary = {}
var _order: Array[Node] = []


static func enabled() -> bool:
	return bool(UiSettings.get_value(OPTION))


## Schrittweite in Pixeln: große Gegner zucken weiter.
static func unit(height: float) -> int:
	return maxi(2, roundi(height / 40.0))


## Pose zur Zeit `t`; `index` versetzt die Gegner gegeneinander und wechselt das Zucken ab.
static func idle_pose(t: float, index: int) -> Array:
	var period := IDLE_PERIOD + 0.07 * (index % 4)
	var shifted := t + period * fposmod(0.37 * index, 1.0)
	var phase := fmod(shifted, period)
	var step := int(phase / IDLE_STEP)
	if step > 1:
		return REST
	var turn := int(shifted / period) + index
	return IDLE_POSES[turn % IDLE_POSES.size()][step]


static func pose_rect(size: Vector2, pose: Array) -> Rect2:
	var u := unit(size.y)
	var s := size + Vector2(pose[2] * u, -pose[1] * u)
	return Rect2(Vector2(pose[0] * u - floorf(pose[2] * u / 2.0), size.y - s.y), s)


## Aktueller Schritt des Angriffs oder leer, wenn er vorbei ist.
static func attack_step(t: float) -> Array:
	for s: Array in ATTACK_STEPS:
		if t < float(s[0]):
			return s
	return []


static func attack_rect(size: Vector2, step: Array) -> Rect2:
	var s := (size * float(step[1])).round()
	return Rect2(Vector2(floorf((size.x - s.x) / 2.0), size.y - s.y + float(step[2])), s)


## Steht zur Zeit `t` das zweite Ruhebild? Je Gegner versetzt.
static func idle_frame_on(t: float, index: int) -> bool:
	var hold := FRAME_HOLD + 0.05 * (index % 3)
	return int(t / hold + 0.37 * index) % 2 == 1


## Eigenes Bild im Maßstab des Grundbilds (`size` auf dem Schirm), unten mittig.
static func frame_rect(size: Vector2, rest: Texture2D, tex: Texture2D) -> Rect2:
	var s := (size * tex.get_size() / rest.get_size()).round()
	return Rect2(Vector2(floorf((size.x - s.x) / 2.0), size.y - s.y), s)


func clear() -> void:
	_units.clear()
	_order.clear()


func add(e: CombatUnit, sprite: TextureRect) -> void:
	sprite.stretch_mode = TextureRect.STRETCH_SCALE
	var path := sprite.texture.resource_path if sprite.texture else ""
	_units[e.id] = {
		"unit": e,
		"sprite": sprite,
		"size": sprite.size,
		"rest": sprite.texture,
		"idle": _frame(path, "idle"),
		"attack": _frame(path, "attack"),
		"index": _units.size(),
		"time": 0.0,
		"attack_time": -1.0,
	}
	_order.append(sprite.get_parent())


## Zusatzbild oder null, wenn es keines gibt.
static func _frame(path: String, suffix: String) -> Texture2D:
	var p := "%s_%s.png" % [path.get_basename(), suffix]
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Kampf-Ereignis: handelnder Gegner springt vor.
func on_event(ev: Dictionary) -> void:
	var id := str(ev.get("actor", ""))
	if not enabled() or not _units.has(id) or str(ev.get("type", "")) != "action":
		return
	if str(ev.get("action", "")) in NO_LUNGE:
		return
	_units[id]["attack_time"] = 0.0
	var root: Node = _units[id]["sprite"].get_parent()
	root.get_parent().move_child(root, -1)


func step(delta: float) -> void:
	var on := enabled()
	for u: Dictionary in _units.values():
		u["time"] += delta
		if float(u["attack_time"]) >= 0.0:
			var now := attack_step(float(u["attack_time"])) if on else []
			u["attack_time"] += delta
			if not now.is_empty():
				_apply_attack(u, now)
				continue
			u["attack_time"] = -1.0
			_restore_order()
		_apply_idle(u, on and not CombatStatus.is_helpless(u["unit"]))


func _apply_idle(u: Dictionary, moving: bool) -> void:
	var t := float(u["time"])
	var index := int(u["index"])
	if moving and u["idle"] != null:
		var tex: Texture2D = u["idle"] if idle_frame_on(t, index) else u["rest"]
		_apply(u, frame_rect(u["size"], u["rest"], tex), tex, 1.0)
		return
	_apply(u, pose_rect(u["size"], idle_pose(t, index) if moving else REST), u["rest"], 1.0)


func _apply_attack(u: Dictionary, now: Array) -> void:
	var light := float(now[3])
	if u["attack"] == null or float(now[1]) < 1.0:
		_apply(u, attack_rect(u["size"], now), u["rest"], light)
		return
	var rect := frame_rect(u["size"], u["rest"], u["attack"])
	rect.position.y += float(now[2])
	_apply(u, rect, u["attack"], light)


func _apply(u: Dictionary, rect: Rect2, tex: Texture2D, light: float) -> void:
	var spr: TextureRect = u["sprite"]
	spr.texture = tex
	spr.position = rect.position
	spr.size = rect.size
	spr.self_modulate = Color(light, light, light)


## Nach dem Sprung wieder die Staffelung hinten/vorn herstellen.
func _restore_order() -> void:
	for u: Dictionary in _units.values():
		if float(u["attack_time"]) >= 0.0:
			return
	for root in _order:
		root.get_parent().move_child(root, -1)
