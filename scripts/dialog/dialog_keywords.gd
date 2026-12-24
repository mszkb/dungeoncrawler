class_name DialogKeywords
extends RefCounted
## Stichwörter im Forscherbuch: findet in einem Text die Wörter, nach denen man Figuren
## fragen kann, und unterstreicht sie. Quelle sind die `keywords` der Dialoge, dadurch
## versteht immer mindestens eine Figur genau das unterstrichene Wort.
## Ausnahmen stehen in data/keywords.json.

const RULES := "res://data/keywords.json"
## Testdialog, im Spiel nicht zu treffen
const NOT_IN_GAME := ["demo"]

static var _regex: RegEx
static var _other_meaning: Dictionary = {}


## BBCode mit unterstrichenen Stichwörtern, jedes nur beim ersten Mal. `entry`: Fund-ID oder
## "quest:<id>"; `used` merkt sich die Wörter über mehrere Absätze einer Seite.
static func mark(text: String, entry := "", used := {}) -> String:
	var out := ""
	var at := 0
	for m in _find(text, entry, used):
		out += escape(text.substr(at, m.get_start() - at))
		out += "[u]%s[/u]" % escape(m.get_string())
		at = m.get_end()
	return out + escape(text.substr(at))


## Die Wörter, die mark() unterstreicht.
static func words(text: String, entry := "") -> Array[String]:
	var out: Array[String] = []
	for m in _find(text, entry, {}):
		out.append(m.get_string())
	return out


static func escape(text: String) -> String:
	return text.replace("[", "[lb]")


static func _find(text: String, entry: String, used: Dictionary) -> Array[RegExMatch]:
	if _regex == null:
		_load()
	var out: Array[RegExMatch] = []
	var skip: Array = _other_meaning.get(entry, [])
	for m in _regex.search_all(text):
		var word := m.get_string()
		var key := word.to_lower()
		# Kleingeschrieben ist es kein Name und kein Ding („weg“, „alt“)
		if word[0] == key[0] or key in skip or used.has(key):
			continue
		used[key] = true
		out.append(m)
	return out


static func _load() -> void:
	var rules := DialogData.read_json(RULES)
	_other_meaning = rules.get("other_meaning", {})
	var plain: Array = rules.get("plain", [])
	var found := {}
	for id in DialogData.list_ids(DialogData.DIALOG_DIR):
		if id in NOT_IN_GAME:
			continue
		var data := DialogData.load_dialog(id)
		var tables: Array = [data.get("keywords", {})]
		for node: Dictionary in data.get("nodes", {}).values():
			tables.append(node.get("keywords", {}))
		for table: Dictionary in tables:
			for key: String in table:
				for alt in key.split("|"):
					var word := alt.strip_edges().to_lower()
					if not word.is_empty() and not word in plain:
						found[word] = true
	var list: Array = found.keys()
	# Längere zuerst: „Hemmo Traut“ vor „Hemmo“
	list.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	_regex = RegEx.create_from_string("(?i)(?<!\\p{L})(?:%s)(?!\\p{L})" % "|".join(list))
