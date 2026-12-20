class_name Dir
extends RefCounted
## Himmelsrichtungen auf dem Grid. Koordinaten: x nach Osten, y nach Süden
## (wie Zeilen in einer Textdatei). Blickrichtung ist immer ein int 0..3.

const N := 0
const E := 1
const S := 2
const W := 3

const NAMES: Array[String] = ["N", "E", "S", "W"]
const VECTORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func vec(dir: int) -> Vector2i:
	return VECTORS[wrapi(dir, 0, 4)]


static func turn_left(dir: int) -> int:
	return wrapi(dir - 1, 0, 4)


static func turn_right(dir: int) -> int:
	return wrapi(dir + 1, 0, 4)


static func opposite(dir: int) -> int:
	return wrapi(dir + 2, 0, 4)


static func name_of(dir: int) -> String:
	return NAMES[wrapi(dir, 0, 4)]


## Akzeptiert "N"/"E"/"S"/"W", deutsche Varianten ("O" = Ost) oder Zahlen.
static func parse(value: Variant, fallback: int = N) -> int:
	if value is int or value is float:
		return wrapi(int(value), 0, 4)
	if value is String:
		match (value as String).strip_edges().to_upper():
			"N", "NORTH", "NORD":
				return N
			"E", "O", "EAST", "OST":
				return E
			"S", "SOUTH", "SÜD", "SUED":
				return S
			"W", "WEST":
				return W
	return fallback


## Rotiert einen relativen Offset (x = rechts, y = vorne) in Weltkoordinaten.
static func relative_to_world(facing: int, right: int, forward: int) -> Vector2i:
	var f := vec(facing)
	var r := vec(turn_right(facing))
	return r * right + f * forward
