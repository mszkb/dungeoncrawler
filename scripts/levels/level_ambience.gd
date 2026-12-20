class_name LevelAmbience
extends Node
## Ebenenwechsel & Ambiente (Bereich Levels, #54). Kind von DungeonObjects.
##
## Bei jedem `Events.map_loaded` einer ANDEREN Karte:
## - kurzer Schwarz-Fade (nur beim Ebenenwechsel, keine Kamera-Tweens) mit
##   Eingabesperre "level_fade"
## - Übergangstext im Log (`meta.enter_text`, sonst "Ihr betretet: <Name>")
## - Musik/Ambient-Loop: `meta.music` / `meta.ambient`, sonst aus dem BiomeTheme
## - Licht/Nebel-Overrides: `meta.ambience` = {fog_color, sky_color, light_full,
##   ambient, light_curve, light_steps, flicker, tint} -> Kopie des BiomeTheme an
##   die DungeonView. Die Sichtgrenze (light_radius, 5 Tiles) bleibt unangetastet.

const FADE_TIME := 0.35
const INPUT_BLOCK := "level_fade"
const OVERRIDE_KEYS := [
	"fog_color",
	"sky_color",
	"tint",
	"light_full",
	"ambient",
	"light_curve",
	"light_steps",
	"flicker"
]

## Für Tests abschaltbar.
var fade_enabled := true
var current_map_id := ""
## Zuletzt angeforderte Musik/Ambient-Pfade (Debug/Tests).
var current_music := ""
var current_ambient := ""

var _layer: CanvasLayer
var _rect: ColorRect
var _tween: Tween


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.color = Color.BLACK
	_rect.modulate.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_rect)
	Events.map_loaded.connect(_on_map_loaded)


func _on_map_loaded(m: DungeonMap) -> void:
	if m == null:
		return
	var is_new := m.id != current_map_id
	var first := current_map_id.is_empty()
	current_map_id = m.id
	# Overrides nach dem Renderer anwenden (dessen set_map lädt das Biom neu)
	_apply_ambience.call_deferred(m)
	if not is_new:
		return
	var theme := BiomeTheme.load_biome(m.biome)
	current_music = str(m.meta.get("music", theme.music if theme else ""))
	current_ambient = str(m.meta.get("ambient", theme.ambient_sound if theme else ""))
	Audio.play_music(current_music)
	Audio.play_ambient(current_ambient)
	var text := str(m.meta.get("enter_text", "Ihr betretet: %s" % m.display_name))
	Events.log_message(text, "system")
	if not first and fade_enabled:
		_fade_in()


## Schwarz einblenden und sofort weich ausblenden (die Karte ist schon geladen).
func _fade_in() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_rect.modulate.a = 1.0
	Game.push_input_block(INPUT_BLOCK)
	_tween = create_tween()
	_tween.tween_property(_rect, "modulate:a", 0.0, FADE_TIME)
	_tween.finished.connect(func() -> void: Game.pop_input_block(INPUT_BLOCK))


## Liefert ein BiomeTheme mit den Overrides aus `meta.ambience` (oder das Original).
static func themed(m: DungeonMap) -> BiomeTheme:
	var base := BiomeTheme.load_biome(m.biome)
	var amb: Variant = m.meta.get("ambience", {})
	if base == null or not amb is Dictionary or (amb as Dictionary).is_empty():
		return base
	var t := base.duplicate() as BiomeTheme
	for k in OVERRIDE_KEYS:
		if not (amb as Dictionary).has(k):
			continue
		var v: Variant = amb[k]
		if k in ["fog_color", "sky_color", "tint"]:
			t.set(k, Color(str(v)))
		elif k == "light_steps":
			t.set(k, int(v))
		else:
			t.set(k, float(v))
	return t


func _apply_ambience(m: DungeonMap) -> void:
	if not m.meta.has("ambience") or Game.map != m:
		return
	var view := DungeonView.find_in(get_tree())
	if view != null and view.map == m:
		view.set_biome(themed(m))
