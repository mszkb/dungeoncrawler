class_name IdleExplorer
extends RefCounted
## Pfadsuche für die Auto-Erkundung (#59) – reine Logik auf `DungeonMap`.
##
## Begehbar sind nur bereits BETRETENE Zellen (explored == 2) über Kanten, die
## die Bewegung nicht blockieren (offen / offene Tür). Geschlossene Türen,
## Gitter, Fels und blockierende Entities sind tabu.

const ENTERED := 2


## Anteil betretener begehbarer Zellen (0..1).
static func entered_ratio(map: DungeonMap) -> float:
	if map == null:
		return 0.0
	var walkable := 0
	var entered := 0
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if not map.is_walkable(p):
				continue
			walkable += 1
			if map.get_explored(p) >= ENTERED:
				entered += 1
	return float(entered) / float(walkable) if walkable > 0 else 0.0
