class_name UiData
extends RefCounted
## Datenzugriff der UI auf andere Bereiche (Party, Items, Idle, Zauber).
##
## Die Bereichs-Autoloads entstehen parallel und sind anfangs Stubs. UiData prüft
## per Duck-Typing, ob der echte Autoload die Schnittstelle aus docs/interfaces.md
## schon erfüllt – sonst springt ein Mock aus scripts/ui/mocks/ ein. So bleibt die
## UI lauffähig und testbar, ohne fremden Code anzufassen.

const ITEM_DIR := "res://data/items/"
const MOCK_ITEMS := "res://scripts/ui/mocks/mock_items.json"

## Ausrüstungs-Slots der Mocks (Paperdoll). Slot-ID -> Anzeigename. Echte Slots: slots().
const SLOTS := {
	"head": "Kopf",
	"amulet": "Amulett",
	"body": "Körper",
	"hand_r": "Hand R",
	"hand_l": "Hand L",
	"legs": "Beine",
	"feet": "Füße",
	"ring_1": "Ring",
	"ring_2": "Ring",
}
## Anzeigenamen der echten Slots (ItemDB.SLOTS, Bereich Klassen & Party).
const REAL_SLOT_NAMES := {
	"weapon": "Waffe",
	"offhand": "Nebenhand",
	"head": "Kopf",
	"body": "Körper",
	"hands": "Hände",
	"feet": "Füße",
	"accessory": "Schmuck",
}
const ATTRIBUTES := {
	"str": "Stärke",
	"dex": "Geschick",
	"con": "Konstitution",
	"int": "Intelligenz",
	"wis": "Weisheit",
	"cha": "Charisma",
}
const DERIVED := {
	"attack": "Angriff",
	"defense": "Verteidigung",
	"speed": "Tempo",
	"magic": "Magie",
	"hit": "Treffer %",
	"evasion": "Ausweichen %",
	"crit": "Kritisch %",
	"carry": "Tragkraft",
}
const CLASSES := {"warrior": "Krieger", "mage": "Magier", "cleric": "Kleriker", "rogue": "Schurke"}
const RARITY_COLORS := {
	"common": UiPalette.TEXT,
	"uncommon": UiPalette.GREEN,
	"rare": UiPalette.BLUE,
	"epic": UiPalette.VIOLET,
	"legendary": UiPalette.ORANGE,
}

## Erzwingt Mocks (Tests, Screenshots), auch wenn echte Autoloads existieren.
static var force_mocks := false
static var _mock_party: UiMockParty
static var _mock_idle: UiMockIdle
static var _items: Dictionary = {}
static var _items_loaded := false
static var _items_mock_mode := false
## Icon-Cache: hält die Texturen am Leben (sonst gibt Godot sie nach _draw() frei
## und der Zeichenbefehl rendert ein weißes Rechteck).
static var _icon_cache: Dictionary = {}


static func autoload(node_name: String) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null(NodePath(node_name))


# --- Party ------------------------------------------------------------------------


## Echter Party-Autoload erfüllt den Vertrag (members, get_alive)?
static func has_real_party() -> bool:
	var p := autoload("Party")
	return not force_mocks and p != null and p.has_method("get_alive") and "members" in p


## Party-Objekt (Autoload oder Mock). Felder/Methoden laut docs/interfaces.md.
static func party() -> Object:
	if has_real_party():
		return autoload("Party")
	if _mock_party == null:
		_mock_party = UiMockParty.create_default()
	return _mock_party


static func members() -> Array:
	var p := party()
	return Array(p.members) if p else []


static func reset_mocks() -> void:
	_mock_party = null
	_mock_idle = null


## Legt eine Standard-Party an (Neues Spiel ohne Charakter-Generator).
## Echter Autoload: `Party.create_default_party()` oder Character.from_dict() der
## Mock-Daten; ohne echten Autoload: frische Mock-Party.
static func create_default_party() -> void:
	if not has_real_party():
		_mock_party = UiMockParty.create_default()
		Events.party_changed.emit()
		return
	var p := autoload("Party")
	if p.has_method("create_default_party"):
		p.call("create_default_party")
		return
	var gen := global_class_script("CharacterGenerator")
	if gen and p.has_method("start_new_party"):
		p.call("start_new_party", gen.call("build_preset", "classic"))
		return
	var char_script := global_class_script("Character")
	if char_script == null or not p.has_method("add_member"):
		return
	for mock: UiMockCharacter in UiMockParty.create_default().members:
		var c: Object = char_script.call("from_dict", mock.to_dict())
		if c:
			p.call("add_member", c)


## Skript einer globalen Klasse (class_name) oder null – ohne harte Abhängigkeit.
static func global_class_script(global_name: String) -> Script:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry.get("class", "") == global_name:
			return load(entry.path) as Script
	return null


## Aktive Ausrüstungs-Slots: Slot-ID -> Anzeigename.
static func slots() -> Dictionary:
	return REAL_SLOT_NAMES if has_real_party() else SLOTS


static func slot_name(slot: String) -> String:
	return str(slots().get(slot, SLOTS.get(slot, REAL_SLOT_NAMES.get(slot, slot))))


## Anzeigename eines Attributs (echt: ClassRegistry, z. B. „Agilität“).
static func attribute_name(attr: String) -> String:
	if has_real_party():
		return ClassRegistry.attribute_name(attr)
	return str(ATTRIBUTES.get(attr, attr))


## Effektiver Attributwert (inkl. Ausrüstung, falls der Charakter das kann).
static func attribute_value(c: Object, attr: String) -> int:
	if c.has_method("get_attribute"):
		return int(c.get_attribute(attr))
	return int(c.attributes.get(attr, 0))


static func skill_name(skill_id: String) -> String:
	if has_real_party():
		return str(ClassRegistry.get_skill(skill_id).get("name", skill_id.capitalize()))
	return skill_id.capitalize()


static func class_name_of(c: Object) -> String:
	if c.has_method("class_display_name"):
		return str(c.class_display_name())
	var cid := str(c.get("class_id"))
	return CLASSES.get(cid, cid.capitalize())


## Gold der Party (0, wenn unbekannt).
static func gold() -> int:
	var p := party()
	return int(p.get("gold")) if p and "gold" in p else 0


# --- Inventar & Items ------------------------------------------------------------------


static func inventory() -> Object:
	var p := party()
	if p == null or not "inventory" in p:
		return null
	return p.inventory


## Inhalt des Party-Inventars als [{"id", "count"}]. Akzeptiert verschiedene Formen
## (get_items(), items als Dictionary ID->Anzahl oder Array).
static func inventory_items() -> Array:
	var inv := inventory()
	if inv == null:
		return []
	var raw: Variant = null
	if inv.has_method("get_items"):
		raw = inv.get_items()
	elif "items" in inv:
		raw = inv.items
	var out := []
	if raw is Dictionary:
		for item_id in raw:
			out.append({"id": str(item_id), "count": int(raw[item_id])})
	elif raw is Array:
		for e: Variant in raw:
			if e is Dictionary:
				out.append({"id": str(e.get("id", "")), "count": int(e.get("count", 1))})
			else:
				out.append({"id": str(e), "count": 1})
	return out.filter(func(e: Dictionary) -> bool: return e.count > 0)


## Item-Daten (Dictionary nach docs/interfaces.md). Unbekannte IDs -> Platzhalter.
static func item_data(item_id: String) -> Dictionary:
	if not force_mocks and has_item_db():
		var real: Dictionary = ItemDB.get_item(item_id)
		if not real.is_empty():
			return real
	_ensure_items()
	if _items.has(item_id):
		return _items[item_id]
	return {"id": item_id, "name": item_id.capitalize(), "type": "misc", "stats": {}}


static func has_item_db() -> bool:
	return global_class_script("ItemDB") != null


static func reload_items() -> void:
	_items_loaded = false
	_items.clear()


static func _ensure_items() -> void:
	if _items_loaded and _items_mock_mode == force_mocks:
		return
	_items.clear()
	_items_loaded = true
	_items_mock_mode = force_mocks
	_add_items_from(MOCK_ITEMS)
	# Echte Daten (Klassen & Party) überschreiben die Mocks – außer im Mock-Modus.
	if force_mocks:
		return
	if not DirAccess.dir_exists_absolute(ITEM_DIR):
		return
	var dir := DirAccess.open(ITEM_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".json"):
			_add_items_from(ITEM_DIR.path_join(f))


static func _add_items_from(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var list: Array = []
	if parsed is Array:
		list = parsed
	elif parsed is Dictionary:
		if parsed.has("items"):
			list = parsed["items"]
		elif parsed.has("id"):
			list = [parsed]
		else:
			for k: String in parsed:
				if parsed[k] is Dictionary:
					var d: Dictionary = parsed[k].duplicate()
					d["id"] = d.get("id", k)
					list.append(d)
	for d: Variant in list:
		if d is Dictionary and d.has("id"):
			_items[str(d["id"])] = d


static func item_icon(item: Dictionary) -> Texture2D:
	var key := "%s|%s" % [item.get("id", ""), item.get("icon", "")]
	if _icon_cache.has(key):
		return _icon_cache[key]
	var tex: Texture2D = null
	if not force_mocks and has_item_db() and item.has("id"):
		tex = ItemDB.get_icon(str(item.id))
	var path := str(item.get("icon", ""))
	if tex == null and not path.is_empty() and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[key] = tex
	return tex


static func rarity_color(item: Dictionary) -> Color:
	return RARITY_COLORS.get(str(item.get("rarity", "common")), UiPalette.TEXT)


# --- Idle ------------------------------------------------------------------------------


static func has_real_idle() -> bool:
	var i := autoload("Idle")
	return not force_mocks and i != null and i.has_method("tick") and "resources" in i


static func idle() -> Object:
	if has_real_idle():
		return autoload("Idle")
	if _mock_idle == null:
		_mock_idle = UiMockIdle.new()
	return _mock_idle


static func resource_name(res_id: String) -> String:
	var i := idle()
	if i and "engine" in i and i.engine and i.engine.has_method("resource_name"):
		return str(i.engine.resource_name(res_id))
	if i and i.has_method("display_name"):
		return str(i.display_name(res_id))
	return UiMockIdle.NAMES.get(res_id, res_id.capitalize())


# --- Hilfen ----------------------------------------------------------------------------


## Ruft `method` auf `obj` auf, falls vorhanden; sonst `fallback`.
static func try_call(
	obj: Object, method: String, args: Array = [], fallback: Variant = null
) -> Variant:
	if obj != null and obj.has_method(method):
		return obj.callv(method, args)
	return fallback


## Lädt eine Szene eines anderen Bereichs, falls sie (schon) existiert.
static func instantiate_if_exists(path: String) -> Node:
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	return ps.instantiate() if ps else null
