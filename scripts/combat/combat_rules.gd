class_name CombatRules
extends RefCounted
## Formeln des Kampfsystems (#33, #34) – siehe docs/combat.md, Abschnitt Formeln.
## Reine statische Funktionen; jeder Zufall über den übergebenen RNG.

const BASE_HIT := 75
const HIT_PER_SPEED := 2
const CRIT_CHANCE := 0.05
const CRIT_HELPLESS_BONUS := 0.20
const CRIT_MULT := 1.5
const DEFEND_BLOCK_CHANCE := 0.20
const DEFEND_INITIATIVE := 100
const LEVEL_SCALE_STEP := 0.15
const DAMAGE_TYPES := ["physical", "fire", "ice", "lightning", "poison", "holy", "dark"]


static func initiative(unit: CombatUnit, rng: RandomNumberGenerator, defending: bool) -> int:
	var ini := unit.get_stat("speed") + rng.randi_range(1, 10) + CombatModifiers.initiative_add()
	if defending:
		ini += DEFEND_INITIATIVE
	return ini


## Trefferchance in %. Echte Charaktere: `hit` − Ausweichen des Ziels;
## sonst 75 + 2 × Tempo-Differenz + Status − Ausweichen des Ziels über 5.
static func hit_chance(attacker: CombatUnit, target: CombatUnit, hit_mod: int = 0) -> int:
	if CombatStatus.is_helpless(target):
		return 100
	var chance: int
	if attacker.is_real_character():
		chance = attacker.get_stat("hit") - target.evasion()
	else:
		chance = BASE_HIT + HIT_PER_SPEED * (attacker.get_stat("speed") - target.get_stat("speed"))
		chance += CombatStatus.hit_bonus(attacker)
		if target.is_real_character():
			chance -= maxi(0, target.evasion() - 5)
	# Wetter/Tageszeit (#78), für beide Seiten gleich
	chance += CombatModifiers.hit_add(attacker.reach())
	return clampi(chance + hit_mod, 5, 95)


static func crit_chance(attacker: CombatUnit, target: CombatUnit, bonus_pct: int = 0) -> float:
	var c := CRIT_CHANCE
	if attacker.is_real_character():
		c = attacker.get_stat("crit") / 100.0
	if CombatStatus.is_helpless(target):
		c += CRIT_HELPLESS_BONUS
	return clampf(c + bonus_pct / 100.0, 0.0, 0.95)


## Physischer Angriff: Treffer, Kritisch, Block, Schaden (inkl. Resistenz über take_damage).
## Ergebnis-Hit siehe make_hit(); wendet den Schaden direkt an.
## opts: damage_mult (float), damage_type (String, Standard: Waffe/Monster),
## hit_mod (int, %), crit_bonus (int, %).
static func physical_attack(
	attacker: CombatUnit, target: CombatUnit, rng: RandomNumberGenerator, opts: Dictionary = {}
) -> Dictionary:
	var damage_type := str(opts.get("damage_type", attacker.damage_type()))
	if rng.randi_range(1, 100) > hit_chance(attacker, target, int(opts.get("hit_mod", 0))):
		return make_hit(target, "miss", 0)
	if target.defending and rng.randf() < DEFEND_BLOCK_CHANCE:
		return make_hit(target, "block", 0)
	var base := attacker.roll_base_damage(rng)
	var crit := rng.randf() < crit_chance(attacker, target, int(opts.get("crit_bonus", 0)))
	var dmg: float
	if crit:
		dmg = base * CRIT_MULT
	else:
		dmg = maxf(1.0, base - target.get_stat("defense") / 2.0)
	if not attacker.is_real_character():
		dmg *= CombatStatus.damage_mult(attacker)
	dmg *= float(opts.get("damage_mult", 1.0))
	dmg *= CombatModifiers.damage_mult(damage_type, attacker.reach())
	var dealt := target.take_damage(maxi(1, roundi(dmg)), damage_type)
	var hit := make_hit(target, "damage", maxi(dealt, target.last_damage))
	hit["crit"] = crit
	if dealt == 0 and target.resist_mult(damage_type) == 0.0:
		hit["kind"] = "immune"
	return hit


## Zauber-/Fähigkeitsschaden: randi(min..max) + magic/2, keine Verteidigung.
static func magic_amount(caster: CombatUnit, range_arr: Variant, rng: RandomNumberGenerator) -> int:
	var lo := 1
	var hi := 1
	if range_arr is Array and range_arr.size() >= 2:
		lo = int(range_arr[0])
		hi = int(range_arr[1])
	elif range_arr is float or range_arr is int:
		lo = int(range_arr)
		hi = lo
	var magic := caster.get_stat("magic") if caster != null else 0
	return rng.randi_range(lo, maxi(lo, hi)) + magic / 2


static func flee_chance(party: Array, enemies: Array, no_flee: bool) -> int:
	if no_flee:
		return 0
	var ps := _avg_speed(party)
	var es := _avg_speed(enemies)
	return clampi(roundi(50 + 3 * (ps - es)), 10, 90)


static func _avg_speed(units: Array) -> float:
	var total := 0.0
	var n := 0
	for u: CombatUnit in units:
		if u.is_alive():
			total += u.get_stat("speed")
			n += 1
	return total / maxf(1.0, n)


static func level_scale(encounter_level: int, monster_level: int) -> float:
	if encounter_level <= 0:
		return 1.0
	return maxf(0.5, 1.0 + LEVEL_SCALE_STEP * (encounter_level - monster_level))


## Wendet eine Wirkung (docs/combat.md, „Wirkungen“) auf Ziele an.
## Gibt ein Array von Hits zurück.
static func apply_effect(
	effect: Dictionary, user: CombatUnit, targets: Array, rng: RandomNumberGenerator
) -> Array:
	var hits: Array = []
	for t: CombatUnit in targets:
		if effect.has("revive"):
			var frac := float(effect.get("revive_fraction", float(effect["revive"]) * 0.25))
			if t.revive(maxi(1, roundi(t.hp_max * frac))):
				hits.append(make_hit(t, "revive", t.hp))
			continue
		if not t.is_alive():
			continue
		if effect.has("damage"):
			var element := str(effect.get("element", "physical"))
			var amount := magic_amount(user, effect["damage"], rng)
			amount = maxi(1, roundi(amount * CombatModifiers.damage_mult(element, "spell")))
			var dealt := t.take_damage(amount, element)
			var kind := "immune" if dealt == 0 and t.resist_mult(element) == 0.0 else "damage"
			hits.append(make_hit(t, kind, maxi(dealt, t.last_damage)))
			if effect.has("drain") and user != null and dealt > 0:
				var healed := user.heal(roundi(dealt * float(effect["drain"])))
				if healed > 0:
					hits.append(make_hit(user, "heal", healed))
		if effect.has("heal"):
			var amt := magic_amount(
				null if effect.get("flat", false) else user, effect["heal"], rng
			)
			hits.append(make_hit(t, "heal", t.heal(amt)))
		if effect.has("restore_mp") and t.mp_max > 0:
			var before := t.mp
			t.mp = mini(t.mp_max, t.mp + int(effect["restore_mp"]))
			var hm := make_hit(t, "mana", t.mp - before)
			hits.append(hm)
		if effect.has("cure"):
			for sid in effect["cure"]:
				if CombatStatus.remove(t, str(sid)):
					var h := make_hit(t, "cure", 0)
					h["status"] = str(sid)
					hits.append(h)
		if effect.has("status") and t.is_alive():
			var s: Dictionary = effect["status"]
			var sid := str(s.get("id", ""))
			var applied := false
			if rng.randf() < float(s.get("chance", 1.0)):
				var src := user.id if user != null else ""
				applied = CombatStatus.apply(
					t, sid, int(s.get("turns", -2)), int(s.get("power", -1)), src
				)
			var h2 := make_hit(t, "status" if applied else "resist", 0)
			h2["status"] = sid
			hits.append(h2)
	return hits


## Ergebnisstruktur pro Ziel (für Log/UI): Stand nach der Wirkung.
static func make_hit(target: CombatUnit, kind: String, amount: int) -> Dictionary:
	return {
		"target": target.id,
		"kind": kind,
		"amount": amount,
		"crit": false,
		"hp": target.hp,
		"hp_max": target.hp_max,
		"dead": target.status.has("dead"),
		"down": target.status.has("unconscious"),
	}
