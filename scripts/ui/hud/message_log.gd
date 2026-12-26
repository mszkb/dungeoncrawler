class_name UiMessageLog
extends RichTextLabel
## Nachrichten-Log (#17): Events.message_logged, farbig nach Kategorie, scrollbar
## (Mausrad), max. HISTORY Zeilen.

const HISTORY := 200
const COLORS := {
	"info": UiPalette.TEXT,
	"combat": UiPalette.RED,
	"loot": UiPalette.GOLD,
	"dialog": UiPalette.BLUE,
	"system": UiPalette.MUTED,
	"warning": UiPalette.ORANGE,
}

var lines: Array[String] = []
var _last_bump := ""
var _last_bump_ms := 0


func _init() -> void:
	bbcode_enabled = true
	scroll_active = true
	scroll_following = true
	selection_enabled = false
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	add_to_group(&"ui_text_size")
	Events.message_logged.connect(add_message)
	Events.player_bumped.connect(_on_bumped)
	apply_text_size()


func apply_text_size() -> void:
	var s := UiSettings.text_size()
	add_theme_font_size_override("normal_font_size", s)


func add_message(msg: String, category: String = "info") -> void:
	var col: Color = COLORS.get(category, UiPalette.TEXT)
	if UiPalette.high_contrast and category == "info":
		col = Color.WHITE
	lines.append("[color=#%s]%s[/color]" % [col.to_html(false), _escape(msg)])
	if lines.size() > HISTORY:
		lines = lines.slice(lines.size() - HISTORY)
	text = "\n".join(lines)


func clear_log() -> void:
	lines.clear()
	text = ""


func _on_bumped(p: Vector2i, d: int, reason: String) -> void:
	var msg := bump_text(p, d, reason)
	if msg.is_empty():
		return
	# Tasten-Repeat beim Halten: dieselbe Meldung nicht im Sekundentakt wiederholen.
	var now := Time.get_ticks_msec()
	if msg == _last_bump and now - _last_bump_ms < 1500:
		return
	_last_bump = msg
	_last_bump_ms = now
	add_message(msg, "info")


## Hinweistext beim Anrempeln (Issue #71): was blockiert und welche Taste hilft.
static func bump_text(p: Vector2i, d: int, reason: String) -> String:
	var use := UiInputHints.key_for(&"interact")
	var key := (" [%s]" % use) if not use.is_empty() else ""
	var map: DungeonMap = Game.map
	match reason:
		"door":
			var door := _locked_door(map, p, d) if map != null else {}
			if not door.is_empty():
				return "Eine verschlossene Tür.%s Benutzen%s." % [key, _lock_hint(door)]
			return "Eine geschlossene Tür.%s Öffnen." % key
		"grate":
			var other := BiomeTheme.load_biome(map.biome).grate_text if map != null else ""
			var grate := "Ein Gitter versperrt den Weg – irgendwo muss ein Mechanismus sein."
			return grate if other.is_empty() else other
		"water":
			return "Tiefes Wasser. Nur mit Boot oder Schwimmkunst."
		"blocker":
			if map == null:
				return ""
			for e in map.get_entities_at(p + Dir.vec(d)):
				match str(e.get("type", "")):
					"chest":
						return "Eine Truhe.%s Öffnen." % key
					"npc":
						return "Jemand steht im Weg.%s Ansprechen." % key
					"monster_spawn":
						return "Ein Gegner versperrt den Weg!"
			return "Etwas versperrt den Weg.%s Untersuchen." % key
	return ""


## Props der verschlossenen Tür auf dieser Kante, sonst leer.
static func _locked_door(map: DungeonMap, p: Vector2i, d: int) -> Dictionary:
	var other := p + Dir.vec(d)
	for e in map.get_entities_of_type("door"):
		var c := Vector2i(int(e.get("x", -1)), int(e.get("y", -1)))
		var f := int(e.get("facing", -1))
		var here := c == p and f == d
		var there := c == other and f == Dir.opposite(d)
		var props: Dictionary = e.get("props", {})
		if (here or there) and props.get("locked", false):
			return props
	return {}


## Nennt nur, was dieses Schloss wirklich öffnet (Regeln: `DungeonObjects._unlock`). Tore, die
## auf ein Gespräch oder einen Auftrag warten, und Tore mit mehreren Siegeln bleiben ohne Hinweis.
static func _lock_hint(props: Dictionary) -> String:
	if props.has("requires") or not str(props.get("requires_flag", "")).is_empty():
		return ""
	match LevelRules.required_keys(props).size():
		0:
			return " (Dietrich)"
		1:
			return " (Schlüssel)"
	return ""


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")
