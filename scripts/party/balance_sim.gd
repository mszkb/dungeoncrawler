class_name BalanceSim
extends RefCounted
## Balancing-Simulation (#30): Werte pro Level je Klasse und eine grobe
## Schadensrechnung gegen einen Referenz-Gegner (`progression.json` →
## `simulation`). Dient zum Abgleich der Tabellen, nicht als Kampfformel –
## die echte Formel gehört dem Bereich Kampf.
##
## Bericht erzeugen:
##   godot --headless -s res://scripts/party/tools/balance_report.gd


## Simuliert einen Charakter von Level 1 bis max_level. Pro Level-Up wird ein
## Attributpunkt in die Primärattribute gesteckt und die erste lernbare
## Fähigkeit gesteigert. Ausrüstung = Startausrüstung.
static func class_table(class_id: String, race_id: String = "human") -> Array[Dictionary]:
	var spent := CharacterGenerator.auto_distribute(
		race_id, class_id, CharacterGenerator.point_buy_points()
	)
	var attrs := CharacterGenerator.final_attributes(race_id, class_id, spent)
	var c := CharacterGenerator.create("Sim", class_id, race_id, attrs)
	var prim: Array = c.class_data().get("primary_attributes", ["con"])
	var rows: Array[Dictionary] = []
	rows.append(_row(c))
	for lvl in range(2, ClassRegistry.max_level() + 1):
		c.add_xp(ClassRegistry.xp_for_level(lvl) - c.xp)
		var i := lvl
		while c.attribute_points > 0:
			if not c.spend_attribute_point(prim[i % prim.size()]):
				c.spend_attribute_point("con")
			i += 1
		while c.skill_points > 0 and not c.learnable_skills().is_empty():
			c.learn_skill(c.learnable_skills()[0])
		rows.append(_row(c))
	return rows


static func _sim() -> Dictionary:
	return ClassRegistry.progression().get("simulation", {})


static func monster_hp(level: int) -> int:
	var s := _sim()
	return int(float(s.get("monster_hp_base", 8)) + float(s.get("monster_hp_per_level", 7)) * level)


static func monster_attack(level: int) -> int:
	var s := _sim()
	return int(
		(
			float(s.get("monster_attack_base", 3))
			+ float(s.get("monster_attack_per_level", 1.2)) * level
		)
	)


static func monster_defense(level: int) -> int:
	var s := _sim()
	return int(
		(
			float(s.get("monster_defense_base", 0))
			+ float(s.get("monster_defense_per_level", 0.5)) * level
		)
	)


## Erwarteter Schaden pro Runde: (Waffe + Ausrüstungs-Annahme pro Level
## + Angriff/2 − Verteidigung/2) × Trefferchance × Krit-Faktor.
static func expected_damage(c: Character, enemy_level: int) -> float:
	var dr := c.get_damage_range()
	var gear := float(_sim().get("gear_damage_per_level", 0.0)) * (c.level - 1)
	var per_hit := (dr.x + dr.y) / 2.0 + gear + c.get_stat("attack") / 2.0
	per_hit = maxf(1.0, per_hit - monster_defense(enemy_level) / 2.0)
	var hit := clampf(c.get_stat("hit") / 100.0, 0.05, 0.95)
	var crit := clampf(c.get_stat("crit") / 100.0, 0.0, 0.75)
	return per_hit * hit * (1.0 + crit * (float(_sim().get("crit_mult", 2.0)) - 1.0))


static func _row(c: Character) -> Dictionary:
	var dmg := expected_damage(c, c.level)
	var taken := maxf(1.0, monster_attack(c.level) - c.get_stat("defense") / 2.0)
	return {
		"level": c.level,
		"xp": ClassRegistry.xp_for_level(c.level),
		"hp_max": c.hp_max,
		"mp_max": c.mp_max,
		"attack": c.get_stat("attack"),
		"defense": c.get_stat("defense"),
		"magic": c.get_stat("magic"),
		"hit": c.get_stat("hit"),
		"spell_level": c.max_spell_level(),
		"dmg_per_round": snappedf(dmg, 0.1),
		"monster_hp": monster_hp(c.level),
		"rounds_to_kill": snappedf(monster_hp(c.level) / dmg, 0.1),
		"hits_to_die": int(ceil(c.hp_max / taken)),
	}


## Markdown-Tabelle für eine Klasse.
static func markdown_table(class_id: String, levels: Array = [1, 2, 3, 5, 8, 10, 15, 20]) -> String:
	var lines: Array[String] = []
	lines.append(
		(
			"| Lvl | XP | HP | MP | Angr. | Vert. | Magie | Treffer % | Zauberstufe "
			+ "| Schaden/Rd | Gegner-HP | Runden bis Sieg | Treffer bis K.O. |"
		)
	)
	lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in class_table(class_id):
		if not int(r["level"]) in levels:
			continue
		(
			lines
			. append(
				(
					"| %d | %d | %d | %d | %d | %d | %d | %d | %d | %.1f | %d | %.1f | %d |"
					% [
						r["level"],
						r["xp"],
						r["hp_max"],
						r["mp_max"],
						r["attack"],
						r["defense"],
						r["magic"],
						r["hit"],
						r["spell_level"],
						r["dmg_per_round"],
						r["monster_hp"],
						r["rounds_to_kill"],
						r["hits_to_die"],
					]
				)
			)
		)
	return "\n".join(lines)


## Gesamtbericht für alle Klassen.
static func markdown_report() -> String:
	var out: Array[String] = []
	for class_id: String in ClassRegistry.class_ids():
		out.append("### %s (`%s`)\n" % [ClassRegistry.class_name_of(class_id), class_id])
		out.append(markdown_table(class_id))
		out.append("")
	return "\n".join(out)
