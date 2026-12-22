class_name CombatAnim
extends RefCounted
## Gegner-Animation im Kampf im Stil von Wizardry 7 (#80): wenige harte Posen, keine
## Tweens. In Ruhe zuckt jeder Gegner etwa einmal pro Sekunde (zeitversetzt), beim
## Angriff springt er starr nach vorn, blitzt auf und steht wieder da.
## Nur das Sprite bewegt sich, Klickfläche und HP-Balken bleiben stehen.
##
## Optionale Zusatzbilder neben dem Sprite (gleiche Größe, Füße an derselben Stelle):
## `<id>_idle.png` (Zucken) und `<id>_attack.png` (Sprung). Ohne sie wird das Ruhebild
## versetzt und gestaucht. Abschaltbar über die Option `enemy_anim`.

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
		"idle": _frame(path, "idle", sprite.texture),
		"attack": _frame(path, "attack", sprite.texture),
		"index": _units.size(),
		"time": 0.0,
		"attack_time": -1.0,
	}
	_order.append(sprite.get_parent())


static func _frame(path: String, suffix: String, fallback: Texture2D) -> Texture2D:
	var p := "%s_%s.png" % [path.get_basename(), suffix]
	return load(p) as Texture2D if ResourceLoader.exists(p) else fallback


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
				_apply(u, attack_rect(u["size"], now), u["attack"], float(now[3]))
				continue
			u["attack_time"] = -1.0
			_restore_order()
		var pose := REST
		if on and not CombatStatus.is_helpless(u["unit"]):
			pose = idle_pose(float(u["time"]), int(u["index"]))
		_apply(u, pose_rect(u["size"], pose), u["rest"] if pose == REST else u["idle"], 1.0)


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
