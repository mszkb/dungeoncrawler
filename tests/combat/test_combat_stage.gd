extends GutTest
## Aufstellung im Kampf (#80): Körpergrößen bleiben erhalten, Füße auf einer Linie,
## alles bleibt in der Ansicht; Monstergröße in der Dungeon-Ansicht.

const VIEW := Vector2(400, 218)
const BOTTOM := 212.0


func _sizes(px: Array) -> Array:
	return px.map(func(v: int) -> Vector2: return Vector2(v, v))


func _bodies(px: Array) -> Array:
	return px.map(func(v: int) -> Rect2: return Rect2(0, 0, v, v))


func _layout(front: Array, back: Array) -> Array:
	var sizes := [_sizes(front), _sizes(back)]
	return CombatStage.layout(sizes, [_bodies(front), _bodies(back)], VIEW, BOTTOM)


func _repeat(px: int, n: int) -> Array:
	var out := []
	out.resize(n)
	out.fill(px)
	return out


## Alle Begegnungen mit der größten Anzahl: [Name, Plätze von hinten nach vorn].
func _all_groups() -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	for id: String in CombatData.group_ids():
		var monsters: Array = []
		for m: Dictionary in CombatData.group(id).get("monsters", []):
			var n: Variant = m.get("count", 1)
			monsters.append({"id": m["id"], "count": int(n[1]) if n is Array else int(n)})
		var units := CombatData.build_enemies({"group": id, "monsters": monsters}, rng)
		out.append([id, CombatEnemy.line_up(units, VIEW, BOTTOM)])
	return out


func test_group_stands_close_and_keeps_body_size() -> void:
	var row: Array = _layout([96, 96, 96], [])[0]
	for i in 3:
		assert_eq(row[i].rect.size, Vector2(96, 96), "Maßstab 1:1")
	assert_lt(row[1].body.position.x, row[0].body.end.x, "überlappt links")
	assert_gt(row[1].body.end.x, row[2].body.position.x, "überlappt rechts")
	assert_eq(row[1].body.end.y, BOTTOM, "Mitte steht vorn")
	assert_eq(row[0].body.end.y, BOTTOM - CombatStage.STEP_RAISE)
	assert_gt(row[1].depth, row[0].depth)
	assert_lt(row[0].shade, row[1].shade)
	assert_almost_eq((row[0].body.position.x + row[2].body.end.x) / 2.0, VIEW.x / 2.0, 1.0)


func test_biggest_stands_in_the_middle() -> void:
	assert_eq(CombatStage.order(_bodies([96, 96, 96])), [0, 1, 2] as Array[int])
	var row: Array = _layout([128, 64, 64, 48, 48], [])[0]
	var king: float = row[0].body.get_center().x
	assert_eq(row.filter(func(s: Object) -> bool: return s.body.get_center().x < king).size(), 2)


func test_back_row_looks_through_the_gaps() -> void:
	for n in range(1, 4):
		var rows := _layout(_repeat(96, n), _repeat(96, n))
		for b: CombatStage.Spot in rows[1]:
			assert_lt(b.body.position.y, rows[0][0].body.position.y + 8.0, "Kopf schaut darüber")
			for f: CombatStage.Spot in rows[0]:
				assert_gt(absf(b.body.get_center().x - f.body.get_center().x), 12.0, str(n))
	var alone := _layout([], [96, 96])
	assert_eq(alone[1][1].rect.size, Vector2(96, 96), "ohne vordere Reihe aufgerückt")
	assert_false(alone[1][0].back)


func test_every_count_stays_in_view_with_separate_bars() -> void:
	for f in range(0, 10):
		for b in range(0, CombatData.MAX_ENEMIES - f + 1):
			var rows := _layout(_repeat(96, f), _repeat(104, b))
			for row: Array in rows:
				var bars := row.map(func(s: Object) -> Rect2: return s.bar)
				for i in row.size():
					assert_true(Rect2(Vector2.ZERO, VIEW).encloses(row[i].body), "%d/%d" % [f, b])
					for k in i:
						assert_false(bars[i].intersects(bars[k]), "Balken %d/%d" % [f, b])


## Riesen dürfen unten und seitlich hinausragen, Kopf und Lebensbalken bleiben im Bild.
func test_giants_are_bigger_and_keep_head_and_bar_visible() -> void:
	assert_eq(CombatStage.giant_zoom(104.0), 1.0)
	var king: CombatStage.Spot = _layout([128, 48], [])[0][0]
	assert_eq(king.rect.size, Vector2(160, 160))
	for g: Array in _all_groups():
		for p: Array in g[1]:
			var s: CombatStage.Spot = p[1]
			assert_gte(s.body.position.y, 2.0, "%s: Kopf im Bild" % g[0])
			var mid := s.body.get_center().x
			assert_between(mid, 60.0, VIEW.x - 60.0, "%s: Gesicht im Bild" % g[0])
			assert_true(Rect2(Vector2.ZERO, VIEW).encloses(s.bar), "%s: Balken" % g[0])
	var trolls: Array = _layout([184, 184], [])[0]
	assert_gt(trolls[0].body.end.y, VIEW.y, "ragt unten hinaus")
	assert_eq(trolls[0].rect.size, Vector2(276, 276))


## Jeder Gegner bleibt gut zu sehen, auch wenn sich alle drängen.
func test_nobody_is_hidden_in_any_group() -> void:
	for g: Array in _all_groups():
		var nodes: Array = []
		var layer := Control.new()
		add_child_autofree(layer)
		for p: Array in g[1]:
			var tex := CombatEnemy.texture_of(p[0])
			var n := CombatEnemy.new(tex, p[1], ColorRect.new(), ColorRect.new())
			layer.add_child(n)
			nodes.append(n)
		for i in nodes.size():
			var me: CombatEnemy = nodes[i]
			var own := 0
			var seen := 0
			for y in range(0, int(me.size.y), 3):
				for x in range(0, int(me.size.x), 3):
					if not me.hits_body(Vector2(x, y)):
						continue
					own += 1
					var at := Vector2(x, y) + me.position
					var above := nodes.slice(i + 1).any(
						func(o: CombatEnemy) -> bool: return o.hits_body(at - o.position)
					)
					seen += 0 if above else 1
			assert_gt(float(seen) / maxi(1, own), 0.45, "%s, Gegner %d" % [g[0], i])


## Klick auf einen sichtbaren Pixel trifft genau diesen Gegner.
func test_click_hits_the_visible_body() -> void:
	var units := CombatData.build_enemies(
		{"monsters": [{"id": "wolf", "count": 2}]}, RandomNumberGenerator.new()
	)
	var layer := Control.new()
	add_child_autofree(layer)
	var nodes: Array[CombatEnemy] = []
	for p: Array in CombatEnemy.line_up(units, VIEW, BOTTOM):
		var tex := CombatEnemy.texture_of(p[0])
		nodes.append(CombatEnemy.new(tex, p[1], ColorRect.new(), ColorRect.new()))
		layer.add_child(nodes[-1])
	var both := 0
	for y in range(0, int(VIEW.y), 2):
		for x in range(0, int(VIEW.x), 2):
			var at := Vector2(x, y)
			var hits := nodes.map(func(n: CombatEnemy) -> bool: return n.hits_body(at - n.position))
			if hits[0] and not hits[1]:
				assert_true(nodes[0]._has_point(at - nodes[0].position))
				if nodes[1]._has_point(at - nodes[1].position):
					both += 1
	assert_eq(both, 0, "der vordere stiehlt keinen Klick")


func test_dungeon_view_uses_body_size() -> void:
	var view := DungeonView.new()
	autofree(view)
	view.theme_res = load("res://data/biomes/forest.tres")
	var dir := DungeonView.MONSTER_DIR
	var rat := view.sprite_size_for(load(dir + "cellar/rat.png"), {})
	var ogre := view.sprite_size_for(load(dir + "forest/ogre.png"), {})
	assert_almost_eq(rat, 0.4, 0.01)
	assert_gt(ogre, 1.0)
	assert_eq(view.sprite_size_for(load(dir + "forest/ogre.png"), {"sprite_size": 0.5}), 0.5)
	view.theme_res = load("res://data/biomes/vault.tres")
	var golem := view.sprite_size_for(load(dir + "vault/rune_golem.png"), {})
	assert_lte(golem, 1.0, "nicht durch die Decke")
	var npc := view.sprite_size_for(load("res://assets/gfx/npc/merchant.png"), {})
	assert_eq(npc, DungeonView.SPRITE_SIZE)
