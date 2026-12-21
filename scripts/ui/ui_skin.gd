class_name UiSkin
extends Resource
## Grafik-Skin der Oberfläche (#80): optionale 9-Slice-Texturen je Element. Fehlt eine
## Textur, baut UiThemeBuilder wie bisher eine StyleBoxFlat aus UiPalette (Rückfall).
## Bei „Hoher Kontrast“ werden Texturen nie verwendet. Datei: data/ui/skin.tres.
##
## Ränder (`*_margin`) = 9-Slice-Ränder in Pixeln (gleich auf allen Seiten);
## `content_margin` = Innenabstand des Inhalts.

const PATH := "res://data/ui/skin.tres"

static var _cached: UiSkin = null

@export_group("Fenster & Panels")
@export var panel: Texture2D
@export var panel_margin := 8
@export var window: Texture2D
@export var window_margin := 8
@export var title_bar: Texture2D
@export var title_bar_margin := 6
@export var view_frame: Texture2D
@export var view_frame_margin := 12
@export var dialog_box: Texture2D
@export var dialog_box_margin := 8
@export var combat_panel: Texture2D
@export var combat_panel_margin := 6
## Aktive Einheit im Kampf; leer = combat_panel, goldgetönt (active_tint).
@export var combat_panel_active: Texture2D
@export var combat_panel_active_margin := 6
@export var active_tint := Color(1.0, 0.86, 0.45)
@export var slot_frame: Texture2D
@export var slot_frame_margin := 6
@export var portrait_frame: Texture2D
@export var portrait_frame_margin := 4

@export_group("Spielrahmen")
## Kachelbarer Steingrund hinter Rahmen, Text und Fenstern
@export var frame_ground: Texture2D
## Säule hinter einer Party-Spalte (112×250), rechts gespiegelt
@export var frame_pillar: Texture2D

@export_group("Buttons & Eingaben")
@export var button_normal: Texture2D
@export var button_hover: Texture2D
@export var button_pressed: Texture2D
@export var button_disabled: Texture2D
@export var button_margin := 6
@export var line_edit: Texture2D
@export var line_edit_margin := 4


## Aktueller Skin (data/ui/skin.tres) oder ein leerer Skin.
static func current() -> UiSkin:
	if _cached == null:
		_cached = load(PATH) as UiSkin if ResourceLoader.exists(PATH) else UiSkin.new()
		if _cached == null:
			_cached = UiSkin.new()
	return _cached


static func reset_cache() -> void:
	_cached = null


## StyleBoxTexture für ein Element oder null (keine Textur gesetzt).
func style_for(key: String, content_margin := -1) -> StyleBoxTexture:
	var tex: Texture2D = get(key)
	if tex == null:
		return null
	var m := int(get(key + "_margin")) if (key + "_margin") in self else button_margin
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = m
	s.texture_margin_top = m
	s.texture_margin_right = m
	s.texture_margin_bottom = m
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var cm := content_margin if content_margin >= 0 else m
	s.set_content_margin_all(cm)
	return s
