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
## Meldung vor einer Gitter-Kante, wenn sie hier etwas anderes ist (Brüstung); leer = Gitter.
@export var grate_text: String = ""
@export var stairs_down: Texture2D
## Deckenloch über einer Treppe nach oben.
@export var stairs_up: Texture2D
@export var pit: Texture2D

@export_group("Bögen & Säulen (Innenräume)")
## Bogen quer im Gang (1 Zelle breit und hoch, Mitte transparent); leer = keine.
@export var arch: Texture2D
## Im Gang alle so viele Felder ein Bogen, dazu immer am Übergang zu einem Raum.
@export_range(1, 8) var arch_spacing: int = 3
## Säule in Räumen (hochkant, Anker unten mittig, reicht bis zur Decke); leer = keine.
@export var pillar: Texture2D
## Säulen nur an Zellecken, deren x und y durch diesen Wert teilbar sind.
@export_range(1, 8) var pillar_spacing: int = 2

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

@export_group("Offene Optik (Wald, Wizardry-7-Stil)")
## Freigestellte Sprites statt Wandwürfeln: massive Zellen am Rand offener Felder bekommen
## 1–2 Billboards (Bäume/Dickicht, Anker unten mittig, Alpha 0/255). Leer = Würfel wie bisher.
@export var wall_sprites: Array[Texture2D] = []
## Breite eines Wand-Sprites in Zellen (Höhe folgt dem Seitenverhältnis); >1 = Nachbarn
## überlappen, das Raster verschwindet.
@export_range(0.5, 3.0, 0.05) var wall_sprite_width: float = 1.3
## Zufälliger Versatz der Sprites innerhalb der Zelle (deterministisch pro Zelle).
@export_range(0.0, 0.4, 0.01) var wall_sprite_jitter: float = 0.15
## Dickicht (#87): dichtes Unterholz hinter den Stämmen jeder Baum-Zelle, schließt die
## Lücken zur fernen Baumlinie. Dieselben Sprites stehen auf Wänden/Geheimgängen zwischen
## zwei offenen Feldern (statt der flachen Wandkachel). Leer = kein Dickicht.
@export var thicket_sprites: Array[Texture2D] = []
@export_range(0.5, 3.0, 0.05) var thicket_width: float = 1.5
## Niedriges Gebüsch am Fuß des Unterholzes: schließt die Lücken direkt am Boden.
@export var thicket_base_sprites: Array[Texture2D] = []
@export_range(0.3, 2.0, 0.05) var thicket_base_width: float = 0.9
## Tönung des Unterholzes (dunkler = tiefer im Wald).
@export var thicket_tint: Color = Color(0.6, 0.62, 0.65)
## Bodenvarianten (ersetzen floor_tex). Mit floor_blend: [0] = Basis, [1..3] werden in
## großen Flecken weich darüber gelegt (kein Zellraster); sonst Wechsel pro Zelle.
@export var floor_variants: Array[Texture2D] = []
@export var floor_blend: bool = true
## Flächenanteil der Varianten 1..3 bei floor_blend (z. B. Herbstlaub selten).
@export var floor_coverage: Vector3 = Vector3(0.35, 0.3, 0.1)
## Fleckgröße: Rausch-Perioden pro Zelle (klein = große Flecken).
@export_range(0.05, 2.0, 0.05) var floor_blend_scale: float = 0.35
## Große dunkle Flecken über dem Boden gegen das Kachelraster (0 = aus).
@export_range(0.0, 0.8, 0.05) var floor_stain: float = 0.0
## Bodentexturen gedreht mischen; nur für Böden ohne Fugen (Kies, Torf, Gras).
@export var floor_shuffle: bool = false
## Tageszeit wirkt auf Himmel, Licht und Nebel (World.atmosphere(), #76). Nur sinnvoll
## für Biome mit Himmel (Wald); Keller/Gewölbe bleiben ohne.
@export var day_night: bool = false
## Panorama (horizontal nahtlos, Baumlinie unten), springt pro Drehung um ein Viertel.
## Transparente Pixel zeigen den Himmel (Verlauf, Sterne, Mond aus der Tageszeit).
@export var backdrop: Texture2D
## Wolkenband oben im Himmel (horizontal nahtlos, Alpha, neutral zum Tönen); optional.
@export var clouds: Texture2D
@export_range(1, 4) var clouds_scale: int = 2
## Pixel-Skalierung des Panoramas in der Ansicht (800×80 bei 2 = 1600×160).
@export_range(1, 4) var backdrop_scale: int = 2
## Unterkante des Panoramas unter dem Horizont (Bildmitte), in Ansichts-Pixeln.
@export_range(-60, 60) var backdrop_offset: int = 10
## Dunst über dem Panorama (Anteil fog_color): gleicht ferne Bäume und Baumlinie an (#87).
@export_range(0.0, 1.0, 0.05) var backdrop_haze: float = 0.0
## Fernsicht (FarView): Panorama nur als einfarbige Silhouette. Das Bild gibt mit
## Rot die Reihe an (dunkel = nah), die Farben kommen aus Himmel und Nebel der Tageszeit.
@export var far_silhouette: bool = false
## Höhe des Nebelbands bei Nebelwetter über der Unterkante des Panoramas, in Ansichts-Pixeln.
@export_range(0, 80) var far_mist_height: int = 46
## So viele Felder jenseits der Sichtweite stehen Bäume als Umriss (0 = keine).
@export_range(0.0, 6.0, 0.5) var far_trees: float = 0.0
## Deko-Billboards (Büsche, Farn) am Rand offener Felder; Anteil der Felder mit Deko.
@export var deco_sprites: Array[Texture2D] = []
@export_range(0.0, 1.0, 0.05) var deco_chance: float = 0.5
@export_range(0.1, 1.0, 0.05) var deco_size: float = 0.45
## Boden-Clutter (Steine, Pilze, Laub …): kleine Billboards verstreut über offene Felder,
## 0..clutter_per_cell pro Feld (deterministisch). Unabhängig von wall_sprites nutzbar.
@export var clutter_sprites: Array[Texture2D] = []
@export_range(0, 4) var clutter_per_cell: int = 3
## Breite eines Clutter-Sprites in Zellen (64 px -> 0,5 Zelle; Inhalt darin kleiner).
@export_range(0.1, 1.0, 0.05) var clutter_size: float = 0.5

@export_group("Wasser (#81)")
## Tiefes Wasser (kachelnd, 1 Zelle); leer = Platzhalter aus assets/gfx/placeholder.
@export var water_tex: Texture2D
## Zweite Wasserschicht (gegenläufig verschoben); leer = water_tex.
@export var water_tex_2: Texture2D
## Flachwasser/Furt; leer = Platzhalter.
@export var water_shallow_tex: Texture2D
## Uferstreifen auf dem Landfeld (128×32, Wasserseite oben), wird je Richtung gedreht.
@export var shore_edge: Texture2D
## Uferecke (32×32, Wasser oben links) für Land, das Wasser nur diagonal berührt.
@export var shore_corner: Texture2D
## Unregelmäßiges Ufer: Land greift in Buchten ins Wasserfeld, 0 = gerade Kante.
@export_range(0.0, 0.5, 0.05) var shore_wobble: float = 0.0
## Clutter am Ufer im Wasser (Schilf, Steine); 64×64 wie clutter_sprites.
@export var water_clutter: Array[Texture2D] = []
@export_range(0, 4) var water_clutter_per_cell: int = 2
## Loop in Wassernähe (lauter, je näher), leer = keiner.
@export_file("*.ogg") var water_loop: String = ""
## Anteil Boden im Flachwasser (0 = nur Wasser).
@export_range(0.0, 1.0, 0.05) var shallow_ground_mix: float = 0.35
## Himmelsspiegelung (0 = keine).
@export_range(0.0, 1.0, 0.05) var water_reflect: float = 0.2

@export_group("Stadt (TownWalls)")
## Obergeschoss über jeder Hauswand, je Wandfläche gewählt; leer = einstöckig wie bisher.
@export var upper_walls: Array[Texture2D] = []
## Dachfläche über dem Obergeschoss; leer = kein Dach.
@export var roof: Texture2D
## Stadtmauer (zwei Reihen hoch) statt Hauswand vor den äußersten Zellen; leer = keine.
@export var border_wall: Texture2D
## So viele Zellreihen am Kartenrand gehören zur Mauer.
@export_range(0, 4) var border_depth: int = 2


## Offene Optik aktiv (Wand-Sprites statt Würfel)?
func uses_wall_sprites() -> bool:
	return not wall_sprites.is_empty()


## Deterministischer Hash einer Zelle (für Varianten/Versatz), ≥ 0.
static func cell_hash(cell: Vector2i, salt: int = 0) -> int:
	return absi(cell.x * 73856093 ^ cell.y * 19349663 ^ (salt + 1) * 83492791)


## Bodentextur einer Zelle: mit Varianten nur diese (Basis bzw. pro Zelle), sonst floor_tex.
func floor_for(cell: Vector2i) -> Texture2D:
	if floor_variants.is_empty():
		return floor_tex
	if uses_floor_blend():
		return floor_variants[0]
	return floor_variants[cell_hash(cell, 7) % floor_variants.size()]


## Boden als überblendete Basis (ein Material für alle normalen Bodenfelder)?
func uses_floor_blend() -> bool:
	return floor_blend and floor_variants.size() >= 2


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
