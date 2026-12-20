class_name BiomeTheme
extends Resource
## Optik + Stimmung eines Bioms. Ablage: res://data/biomes/<id>.tres
## Der Renderer tauscht nur dieses Resource aus, um das Tileset zu wechseln.
## Texturen: 64x64 px empfohlen (siehe docs/style-guide.md), Filter Nearest.

@export var id: String = ""
@export var display_name: String = ""

@export_group("Texturen")
@export var wall: Texture2D
## Optionale Varianten; werden deterministisch pro Wandfläche gewählt.
@export var wall_variants: Array[Texture2D] = []
@export var floor_tex: Texture2D
@export var ceiling: Texture2D
@export var door: Texture2D
## Türrahmen mit transparenter Mitte (offene Tür).
@export var door_open: Texture2D
@export var grate: Texture2D
@export var stairs_down: Texture2D
## Deckenloch über einer Treppe nach oben.
@export var stairs_up: Texture2D
@export var pit: Texture2D

@export_group("Licht & Atmosphäre")
## Ohne Decke (Wald): Hintergrund = sky_color.
@export var has_ceiling: bool = true
@export var sky_color: Color = Color.BLACK
## Farbe, zu der entfernte Flächen abdunkeln (Nebel/Dunkelheit).
@export var fog_color: Color = Color.BLACK
## Sichtweite in Tiles (harte Grenze; Spieldesign: 5).
@export_range(1.0, 8.0, 0.1) var light_radius: float = 5.0
## Bis zu dieser Distanz volle Helligkeit.
@export_range(0.0, 4.0, 0.1) var light_full: float = 0.8
## Minimale Helligkeit innerhalb des Radius.
@export_range(0.0, 1.0, 0.01) var ambient: float = 0.0
## Helligkeitsstufen (0 = stufenlos). Stufen geben den klassischen "Tiefenband"-Look.
@export_range(0, 16) var light_steps: int = 5
## Abfall-Kurve: >1 = Licht fällt schneller ab (Fackel), 1 = linear.
@export_range(0.5, 4.0, 0.1) var light_curve: float = 1.6
## Fackelflackern (0 = aus).
@export_range(0.0, 0.3, 0.01) var flicker: float = 0.04
@export var tint: Color = Color.WHITE

@export_group("Audio")
@export_file("*.ogg", "*.wav", "*.mp3") var music: String = ""
@export_file("*.ogg", "*.wav", "*.mp3") var ambient_sound: String = ""
## Schrittgeräusch pro Feld (Bereich Grafik & Audio, z. B. res://assets/sfx/step_cellar.ogg).
@export_file("*.ogg", "*.wav", "*.mp3") var step_sfx: String = ""


## Lädt res://data/biomes/<id>.tres; Fallback: "cellar".
static func load_biome(biome_id: String) -> BiomeTheme:
	var path := "res://data/biomes/%s.tres" % biome_id
	if ResourceLoader.exists(path):
		return load(path) as BiomeTheme
	push_warning("Biom '%s' nicht gefunden, nutze 'cellar'" % biome_id)
	return load("res://data/biomes/cellar.tres") as BiomeTheme


func wall_for(cell: Vector2i, dir: int) -> Texture2D:
	if wall_variants.is_empty():
		return wall
	var h := absi(cell.x * 73856093 ^ cell.y * 19349663 ^ dir * 83492791)
	var n := wall_variants.size() + 1
	var i := h % n
	return wall if i == 0 else wall_variants[i - 1]
