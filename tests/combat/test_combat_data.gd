extends GutTest
## Datenprüfung: Monster, Gruppen, Zufallstabellen, Presets (#36, #39).

const REQUIRED := [
	"id", "name", "sprite", "hp", "attack", "defense", "speed", "xp", "loot", "abilities", "biome"
]
const BIOMES := ["forest", "cellar", "vault"]
## Einzelne starke Wächter ohne Zufallskämpfe (docs/weltplan.md)
const GUARDED := ["pass", "moor"]


func before_all() -> void:
	CombatData.reload()


func test_monsters_follow_contract() -> void:
	assert_gt(CombatData.monster_ids().size(), 10)
	for mid in CombatData.monster_ids():
		var m := CombatData.monster(mid)
		for key in REQUIRED:
			assert_true(m.has(key), "%s: Feld %s fehlt" % [mid, key])
		assert_true(str(m["biome"]) in BIOMES + GUARDED, "%s: Biom" % mid)
		assert_true(str(m["sprite"]).begins_with("res://"), "%s: Sprite-Pfad" % mid)
		assert_true(ResourceLoader.exists(CombatData.sprite_path(str(m["sprite"]))))
		assert_gt(int(m["hp"]), 0)
		for t in m.get("resist", {}):
			assert_true(t in CombatRules.DAMAGE_TYPES, "%s: unbekannte Schadensart %s" % [mid, t])
		for ab in m["abilities"]:
			assert_true(ab.has("id") and ab.has("kind"), "%s: Fähigkeit unvollständig" % mid)
			if ab.has("status"):
				assert_false(CombatStatus.def(ab["status"]["id"]).is_empty())
			if ab.get("effect", {}).has("status"):
				assert_false(CombatStatus.def(ab["effect"]["status"]["id"]).is_empty())


func test_groups_reference_existing_monsters() -> void:
	for gid in CombatData.group_ids():
		var g := CombatData.group(gid)
		if gid != str(g["id"]):
			continue  # Alias (alias_of) → Zielgruppe wird selbst geprüft
		assert_true(
			gid.begins_with(str(g.get("biome", "?")) + "_"), "ID-Schema <biom>_<name>: " + gid
		)
		assert_false(g.get("monsters", []).is_empty(), gid)
		for entry in g["monsters"]:
			assert_false(
				CombatData.monster(str(entry["id"])).is_empty(), "%s → %s" % [gid, entry["id"]]
			)


func test_each_biome_has_several_groups_and_table() -> void:
	for biome in BIOMES:
		var n := 0
		for gid in CombatData.group_ids():
			if gid.begins_with(biome + "_"):
				n += 1
		assert_gte(n, 4, "Biom %s braucht mehrere Gruppen" % biome)
		var table := CombatData.table(biome + "_random")
		assert_false(table.is_empty(), "Zufallstabelle %s_random" % biome)
		for e in table["table"]:
			assert_false(CombatData.group(str(e["group"])).is_empty(), str(e["group"]))


func test_vault_boss_velmor_cannot_flee_and_weakens() -> void:
	var g := CombatData.group("vault_boss")
	assert_false(g.is_empty())
	assert_eq(CombatData.group("vault_lich"), g, "Alias")
	assert_true(CombatData.is_no_flee({"group": "vault_boss"}))
	var velmor := CombatData.monster("velmor")
	assert_true("boss" in velmor["tags"])
	assert_false(velmor.get("phases", []).is_empty())
	var rng := RandomNumberGenerator.new()
	var normal := CombatData.build_enemies({"group": "vault_boss"}, rng)
	var weak := CombatData.build_enemies({"group": "vault_boss", "weakened": true}, rng)
	assert_lt(weak[-1].hp_max, normal[-1].hp_max, "velmor_weakened → schwächer")


func test_forest_bandits_drop_cage_key() -> void:
	var found := false
	for entry in CombatData.group("forest_bandits")["monsters"]:
		for l in CombatData.monster(str(entry["id"])).get("loot", []):
			if l.get("item", "") == "cage_key" and float(l.get("chance", 0)) >= 1.0:
				found = true
	assert_true(found)


## Alle Gruppen/Tabellen, die andere Bereiche referenzieren, existieren:
## Karten (monster_spawn.props.group, encounter_zone.props.table, props.encounter),
## Dialoge ("encounter") und Idle ("encounter_group").
func test_referenced_groups_and_tables_exist() -> void:
	var groups := [
		"vault_boss", "forest_bandits", "cellar_rats", "forest_wolves", "vault_guardians"
	]
	var tables := ["forest_paths", "cellar_halls", "cellar_sewers", "vault_crypt"]
	for path in _json_files("res://data/maps/"):
		var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		for e in (m as Dictionary).get("entities", []):
			var props: Dictionary = e.get("props", {})
			if e.get("type", "") == "monster_spawn" and props.has("group"):
				groups.append(str(props["group"]))
			if e.get("type", "") == "encounter_zone" and props.has("table"):
				tables.append(str(props["table"]))
			if props.has("encounter"):
				groups.append(str(props["encounter"]))
	for dir in ["res://data/dialogs/", "res://data/idle/"]:
		for path in _json_files(dir):
			_collect(JSON.parse_string(FileAccess.get_file_as_string(path)), groups)
	assert_gt(groups.size(), 10)
	for gid in groups:
		assert_false(CombatData.group(gid).is_empty(), "Gruppe fehlt: " + gid)
	for tid in tables:
		assert_false(
			CombatData.table(tid).is_empty() and CombatData.group(tid).is_empty(),
			"Tabelle fehlt: " + tid
		)


static func _collect(v: Variant, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			if k in ["encounter", "encounter_group"] and v[k] is String and v[k] != "":
				out.append(str(v[k]))
			else:
				_collect(v[k], out)
	elif v is Array:
		for x in v:
			_collect(x, out)


func _json_files(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".json"):
			out.append(dir_path + f)
	return out


func test_monster_sprites_exist() -> void:
	for mid in CombatData.monster_ids():
		var path := str(CombatData.monster(mid)["sprite"])
		assert_true(ResourceLoader.exists(path), "%s: Sprite fehlt (%s)" % [mid, path])


func test_loot_items_exist_in_item_db() -> void:
	for mid in CombatData.monster_ids():
		for l in CombatData.monster(mid).get("loot", []):
			if l.has("item"):
				assert_true(ItemDB.has_item(str(l["item"])), "%s: Item %s" % [mid, l["item"]])


func test_build_enemies_creates_groups_and_scales() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var units := CombatData.build_enemies(
		{"monsters": [{"id": "rat", "count": 3}, {"id": "bat", "count": 1}]}, rng
	)
	assert_eq(units.size(), 4)
	assert_eq(units[0].group, units[2].group)
	assert_ne(units[0].group, units[3].group)
	assert_eq(units[0].display_name, "Ratte A")
	var scaled := CombatData.build_enemies(
		{"monsters": [{"id": "rat", "count": 1}], "level": 5}, rng
	)
	assert_gt(scaled[0].hp_max, units[0].hp_max)


func test_pick_group_from_table() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 20:
		var gid := CombatData.pick_group("cellar_random", rng)
		assert_true(gid.begins_with("cellar_"))
	assert_eq(CombatData.pick_group("cellar_rats", rng), "cellar_rats")


func test_presets_valid() -> void:
	var presets := CombatData.presets()
	for pid in ["balanced", "warrior", "mage", "cleric", "rogue", "defensive"]:
		assert_true(presets.has(pid), "Preset fehlt: " + pid)
		for rule in presets[pid]["rules"]:
			assert_true(
				str(rule.get("do", "")) in ["attack", "defend", "spell", "item", "skill", "flee"]
			)


func test_fallback_spells_and_items() -> void:
	for sid in ["fire_bolt", "heal", "sleep", "bless", "cure", "revive", "frost_wave"]:
		assert_false(CombatData.fallback_spell(sid).is_empty(), sid)
	for iid in ["potion", "antidote"]:
		assert_false(CombatData.item(iid).get("use", {}).is_empty(), iid)
