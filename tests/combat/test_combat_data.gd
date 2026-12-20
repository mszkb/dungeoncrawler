extends GutTest
## Datenprüfung: Monster, Gruppen, Zufallstabellen, Presets (#36, #39).

const REQUIRED := [
	"id", "name", "sprite", "hp", "attack", "defense", "speed", "xp", "loot", "abilities", "biome"
]
const BIOMES := ["forest", "cellar", "vault"]


func before_all() -> void:
	CombatData.reload()


func test_monsters_follow_contract() -> void:
	assert_gt(CombatData.monster_ids().size(), 10)
	for mid in CombatData.monster_ids():
		var m := CombatData.monster(mid)
		for key in REQUIRED:
			assert_true(m.has(key), "%s: Feld %s fehlt" % [mid, key])
		assert_true(str(m["biome"]) in BIOMES, "%s: Biom" % mid)
		assert_true(ResourceLoader.exists(str(m["sprite"])), "%s: Sprite fehlt" % mid)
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
		assert_eq(str(g["id"]), gid)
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


func test_vault_boss_exists_and_cannot_flee() -> void:
	var g := CombatData.group("vault_boss_lich")
	assert_false(g.is_empty())
	assert_true(CombatData.is_no_flee({"group": "vault_boss_lich"}))
	var lich := CombatData.monster("lich")
	assert_true("boss" in lich["tags"])
	assert_false(lich.get("phases", []).is_empty())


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
			assert_true(str(rule.get("do", "")) in ["attack", "defend", "spell", "item", "flee"])


func test_fallback_spells_and_items() -> void:
	for sid in ["fire_bolt", "heal", "sleep", "bless", "cure", "revive", "frost_wave"]:
		assert_false(CombatData.fallback_spell(sid).is_empty(), sid)
	for iid in ["potion", "antidote"]:
		assert_false(CombatData.item(iid).get("use", {}).is_empty(), iid)
