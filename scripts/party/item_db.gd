class_name ItemDB
extends RefCounted
## Item-Datenbank (Vertrag: docs/interfaces.md, Abschnitt Item).
## Lädt alle `data/items/*.json` (Format `{"items": [ {...}, ... ]}`) beim ersten
## Zugriff. Laufzeit-Items sind Dictionaries – nie verändern, ggf. `duplicate()`.
## Aliase: `{"id": "healing_potion", "alias_of": "potion_heal"}` – überall
## gleichwertig, das Inventar speichert immer die kanonische ID.

const DATA_DIR := "res://data/items/"
const SLOTS := ["weapon", "offhand", "head", "body", "hands", "feet", "accessory"]
const TYPES := ["weapon", "armor", "consumable", "key", "misc"]

static var _items: Dictionary = {}
static var _aliases: Dictionary = {}
static var _loaded := false


static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_items.clear()
	_aliases.clear()
	if not DirAccess.dir_exists_absolute(DATA_DIR):
		return
	for file in DirAccess.get_files_at(DATA_DIR):
		if not file.ends_with(".json"):
			continue
		var d := ClassRegistry.load_json(DATA_DIR.path_join(file))
		for item: Dictionary in d.get("items", []):
			if item.has("alias_of"):
				_aliases[item["id"]] = str(item["alias_of"])
				continue
			if _items.has(item.get("id", "")):
				push_warning("ItemDB: doppelte Item-ID %s" % item["id"])
			_items[item["id"]] = _normalize(item)


## Fehlende Felder mit Standardwerten auffüllen.
static func _normalize(item: Dictionary) -> Dictionary:
	var d := item.duplicate(true)
	d.get_or_add("name", d["id"])
	d.get_or_add("type", "misc")
	d.get_or_add("slot", "")
	d.get_or_add("icon", "")
	d.get_or_add("value", 0)
	d.get_or_add("weight", 0)
	d.get_or_add("stats", {})
	d.get_or_add("category", "")
	return d


## Registriert ein Item zur Laufzeit (Tests, generierte Beute). Überschreibt gleiche ID.
static func register(item: Dictionary) -> void:
	_ensure_loaded()
	_items[item["id"]] = _normalize(item)


## Kanonische ID (löst Aliase auf; unbekannte IDs bleiben unverändert).
static func canonical(id: String) -> String:
	_ensure_loaded()
	return _aliases.get(id, id)


static func has_item(id: String) -> bool:
	return _items.has(canonical(id))


## Item-Daten ({} wenn unbekannt). Aliase liefern das Ziel-Item.
static func get_item(id: String) -> Dictionary:
	return _items.get(canonical(id), {})


static func all_ids() -> Array:
	_ensure_loaded()
	return _items.keys()


static func ids_of_type(type: String) -> Array:
	_ensure_loaded()
	return _items.keys().filter(func(k: String) -> bool: return _items[k]["type"] == type)


static func is_equippable(id: String) -> bool:
	var it := get_item(id)
	return not it.is_empty() and str(it.get("slot", "")) in SLOTS


## Icon als Textur oder null, falls (noch) nicht vorhanden – UI zeigt dann Platzhalter.
static func get_icon(id: String) -> Texture2D:
	var path := str(get_item(id).get("icon", ""))
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
