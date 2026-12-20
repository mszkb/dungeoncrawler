class_name CharacterGenerator
extends RefCounted
## Logik des Charakter-Generators (#31): Basiswerte, Bonuspunkte würfeln,
## Anforderungen, Startausrüstung, Presets, Party-Validierung.
## Die UI (`scenes/party/character_creation.tscn`) nutzt nur diese Funktionen.

static var _id_counter := 0


static func _creation() -> Dictionary:
	return ClassRegistry.progression().get("creation", {})


## Basis-Attribute vor Verteilung: Grundwert + Volk + Klasse.
static func base_attributes(race_id: String, class_id: String) -> Dictionary:
	var base := int(_creation().get("base_attribute", 8))
	var race_mods: Dictionary = ClassRegistry.get_race(race_id).get("attributes", {})
	var class_mods: Dictionary = ClassRegistry.get_class_data(class_id).get("attribute_bonus", {})
	var out := {}
	for a: String in ClassRegistry.attribute_keys():
		out[a] = base + int(race_mods.get(a, 0)) + int(class_mods.get(a, 0))
	return out


## Bonuspunkte würfeln (Wizardry-Stil), z. B. 4W4+2.
static func roll_bonus_points(rng: RandomNumberGenerator = null) -> int:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var r: Dictionary = _creation().get("bonus_roll", {"dice": 4, "sides": 4, "plus": 2})
	var total := int(r.get("plus", 0))
	for i in int(r.get("dice", 4)):
		total += rng.randi_range(1, int(r.get("sides", 4)))
	return total


## Feste Punktzahl für Punkteverteilung ohne Würfeln.
static func point_buy_points() -> int:
	return int(_creation().get("point_buy", 12))


static func creation_max() -> int:
	return int(_creation().get("creation_max", 18))


## Basis + verteilte Punkte (spent: Attribut → Punkte).
static func final_attributes(race_id: String, class_id: String, spent: Dictionary) -> Dictionary:
	var out := base_attributes(race_id, class_id)
	for a: String in spent:
		out[a] = int(out.get(a, 0)) + int(spent[a])
	return out


## Fehlende Mindestwerte der Klasse (Attribut → benötigter Wert); leer = erfüllt.
static func missing_requirements(class_id: String, attrs: Dictionary) -> Dictionary:
	var out := {}
	var mins: Dictionary = ClassRegistry.get_class_data(class_id).get("attribute_min", {})
	for a: String in mins:
		if int(attrs.get(a, 0)) < int(mins[a]):
			out[a] = int(mins[a])
	return out


static func meets_requirements(class_id: String, attrs: Dictionary) -> bool:
	return missing_requirements(class_id, attrs).is_empty()


## Verteilt `points` automatisch: erst Klassen-Mindestwerte, dann Primärattribute.
static func auto_distribute(race_id: String, class_id: String, points: int) -> Dictionary:
	var spent := {}
	var attrs := base_attributes(race_id, class_id)
	var cap := creation_max()
	var mins: Dictionary = ClassRegistry.get_class_data(class_id).get("attribute_min", {})
	for a: String in mins:
		while points > 0 and int(attrs[a]) < int(mins[a]) and int(attrs[a]) < cap:
			attrs[a] += 1
			spent[a] = int(spent.get(a, 0)) + 1
			points -= 1
	var prim: Array = ClassRegistry.get_class_data(class_id).get("primary_attributes", [])
	var order: Array = prim + ["con"]
	order.append_array(ClassRegistry.attribute_keys())
	var i := 0
	var guard := 0
	while points > 0 and guard < 500:
		guard += 1
		var a: String = order[i % order.size()]
		i += 1
		if int(attrs[a]) >= cap:
			continue
		# Primärattribute doppelt so oft bedienen wie den Rest.
		if not a in prim and i % 3 != 0:
			continue
		attrs[a] += 1
		spent[a] = int(spent.get(a, 0)) + 1
		points -= 1
	return spent


## Erzeugt einen spielbereiten Charakter (Level 1, volle HP/MP, Startausrüstung
## und -fähigkeiten). `attrs` = finale Attribute (sonst Basiswerte).
static func create(
	char_name: String,
	class_id: String,
	race_id: String = "human",
	attrs: Dictionary = {},
	row: int = -1,
	portrait_id: String = ""
) -> Character:
	var cd := ClassRegistry.get_class_data(class_id)
	var c := Character.new()
	c.display_name = char_name
	c.id = make_id(char_name)
	c.class_id = class_id
	c.race_id = race_id
	c.attributes = base_attributes(race_id, class_id) if attrs.is_empty() else attrs.duplicate()
	c.row = row if row >= 0 else int(cd.get("preferred_row", 0))
	c.portrait_id = portrait_id if portrait_id != "" else class_id + "_1"
	var start_skills: Dictionary = cd.get("start_skills", {})
	for s: String in start_skills:
		c.skills[s] = int(start_skills[s])
	var start_eq: Dictionary = cd.get("start_equipment", {})
	for slot: String in start_eq:
		if ItemDB.has_item(start_eq[slot]):
			c.equipment[slot] = start_eq[slot]
	c.recalculate()
	c.hp = c.hp_max
	c.mp = c.mp_max
	return c


## Start-Inventar der Klasse (Item → Anzahl).
static func start_items(class_id: String) -> Dictionary:
	return ClassRegistry.get_class_data(class_id).get("start_items", {})


static func make_id(char_name: String) -> String:
	_id_counter += 1
	var slug := char_name.to_lower().strip_edges().replace(" ", "_")
	slug = slug.validate_filename()
	if slug == "":
		slug = "char"
	return "%s_%d_%d" % [slug, Time.get_ticks_usec() % 100000, _id_counter]


## Baut die Mitglieder eines Presets aus `presets.json` (Bonuspunkte automatisch).
static func build_preset(preset_id: String) -> Array[Character]:
	var out: Array[Character] = []
	for m: Dictionary in ClassRegistry.get_preset(preset_id).get("members", []):
		var class_id := str(m.get("class", "warrior"))
		var race_id := str(m.get("race", "human"))
		var attrs: Dictionary = m.get("attributes", {})
		if attrs.is_empty():
			var spent := auto_distribute(race_id, class_id, point_buy_points())
			attrs = final_attributes(race_id, class_id, spent)
		out.append(
			create(
				str(m.get("name", "Held")),
				class_id,
				race_id,
				attrs,
				int(m.get("row", -1)),
				str(m.get("portrait", ""))
			)
		)
	return out


## Prüft eine Party. {"ok": bool, "errors": [String], "warnings": [String]}.
## Fehler blockieren den Start, Warnungen sind Hinweise (z. B. kein Frontkämpfer).
static func validate_party(members: Array) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var pcfg: Dictionary = ClassRegistry.progression().get("party", {})
	var max_size := int(pcfg.get("max", 6))
	if members.is_empty():
		errors.append("Die Party braucht mindestens einen Charakter.")
	if members.size() > max_size:
		errors.append("Höchstens %d Charaktere." % max_size)
	var names := {}
	var front := 0
	var front_fighter := false
	for c: Character in members:
		var n := c.display_name.strip_edges()
		if n == "":
			errors.append("Jeder Charakter braucht einen Namen.")
		elif names.has(n.to_lower()):
			errors.append("Name doppelt: %s" % n)
		names[n.to_lower()] = true
		if not ClassRegistry.has_class(c.class_id):
			errors.append("Unbekannte Klasse: %s" % c.class_id)
		elif not meets_requirements(c.class_id, c.attributes):
			errors.append("%s erfüllt die Anforderungen der Klasse nicht." % n)
		if c.row == 0:
			front += 1
			if c.is_front_fighter():
				front_fighter = true
	if front > int(pcfg.get("front_max", 3)):
		errors.append("Höchstens %d Charaktere in der vorderen Reihe." % pcfg.get("front_max", 3))
	if not members.is_empty() and front == 0:
		warnings.append("Niemand steht vorne – die Hinterreihe wird direkt angegriffen.")
	if not members.is_empty() and not front_fighter:
		warnings.append("Empfehlung: mindestens ein Krieger in der vorderen Reihe.")
	if members.size() < int(pcfg.get("min_start", 4)) and not members.is_empty():
		warnings.append(
			"Empfohlen sind %d bis %d Charaktere." % [pcfg.get("min_start", 4), max_size]
		)
	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}
