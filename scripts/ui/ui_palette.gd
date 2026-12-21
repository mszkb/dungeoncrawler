class_name UiPalette
extends RefCounted
## Farben der Oberfläche (Auszug aus Resurrect 64, siehe docs/style-guide.md).
## Normal- und Kontrast-Variante; `current()` liefert die aktive.

const INK := Color("2e222f")
const DARK := Color("3e3546")
const MID := Color("625565")
const LIGHT := Color("966c6c")
const PAPER := Color("ab947a")
const TEXT := Color("c7dcd0")
const WHITE := Color("ffffff")
const GOLD := Color("f9c22b")
const ORANGE := Color("f79617")
const RED := Color("ea4f36")
const DARK_RED := Color("b33831")
const GREEN := Color("1ebc73")
const DARK_GREEN := Color("239063")
const BLUE := Color("4d9be6")
const DARK_BLUE := Color("4d65b4")
const VIOLET := Color("905ea9")
const GREY := Color("7f708a")
## Nebentext auf Stein (Säule): heller als GREY, das dort im Schaft untergeht
const MUTED := Color("9babb2")
const TEAL := Color("0eaf9b")

## Statuseffekt-ID -> [Farbe, Kürzel, Name] (Schema: docs/interfaces.md).
const STATUS := {
	"poison": [GREEN, "G", "Vergiftet"],
	"sleep": [BLUE, "S", "Schlafend"],
	"paralyze": [GOLD, "L", "Gelähmt"],
	"silence": [VIOLET, "Z", "Verstummt"],
	"blind": [GREY, "B", "Geblendet"],
	"shield": [TEAL, "Sc", "Schild"],
	"haste": [ORANGE, "E", "Eile"],
	"bless": [WHITE, "+", "Segen"],
	"regen": [DARK_GREEN, "R", "Regeneration"],
}

## Hohe Kontraste (Option „Kontrast“): reines Schwarz/Weiß, kräftige Akzente.
static var high_contrast := false


static func bg() -> Color:
	return Color.BLACK if high_contrast else INK


static func panel() -> Color:
	return Color.BLACK if high_contrast else DARK


static func border() -> Color:
	return WHITE if high_contrast else MID


static func text() -> Color:
	return WHITE if high_contrast else TEXT


static func accent() -> Color:
	return Color.YELLOW if high_contrast else GOLD


static func status_info(effect_id: String) -> Array:
	return STATUS.get(effect_id, [PAPER, effect_id.left(1).to_upper(), effect_id])
