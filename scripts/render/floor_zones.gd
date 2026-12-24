class_name FloorZones
extends RefCounted
## Untergründe je Feld aus der Karten-Meta: `"ground": [[Variante, x, y, Breite, Höhe], …]`.
## Variante 1..4 = Eintrag in BiomeTheme.floor_variants, 0 = Basis mit Flecken; spätere
## Rechtecke liegen oben. Rein optisch, die Übergänge macht open_floor.gdshader.


## Bild mit einem Pixel je Feld (Rot = Variante), null ohne Einträge.
static func image(map: DungeonMap, variants: int) -> Image:
	var rects: Array = map.meta.get("ground", []) if map != null else []
	if rects.is_empty() or variants < 1:
		return null
	var img := Image.create_empty(map.width, map.height, false, Image.FORMAT_R8)
	for r: Array in rects:
		var layer := int(r[0])
		if layer > variants:
			push_warning("Karte '%s': Untergrund %d gibt es im Biom nicht" % [map.id, layer])
			continue
		img.fill_rect(Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4])), Color8(layer, 0, 0))
	return img
