class_name UiRestScreen
extends UiScreen
## Rast-Fenster (Paket D): Lagerfeuer vor der aktuellen Umgebung, darunter Risiko,
## Proviant und erwartete Erholung. Erst `confirm()` (Knopf, Enter, nochmal R) rastet.

const RISK_COLORS := {
	"sicher": UiPalette.GREEN,
	"gering": UiPalette.TEXT,
	"mittel": UiPalette.ORANGE,
	"hoch": UiPalette.RED,
}
const LABEL_WIDTH := 84

var _values: Dictionary = {}
var _yes: Button
var _why: Label


func build() -> void:
	var body := make_window("Rasten", Rect2(120, 40, 400, 250))
	body.add_theme_constant_override("separation", 5)
	var picture := UiCampPicture.new()
	picture.name = "Picture"
	picture.custom_minimum_size = Vector2(0, 112)
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(picture)
	_why = UiWidgets.label("")
	_why.name = "Why"
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why.custom_minimum_size = Vector2(0, 26)
	body.add_child(_why)
	for key: String in ["Überfall", "Proviant", "Erholung"]:
		var row := HBoxContainer.new()
		var name_label := UiWidgets.label(key, UiPalette.MUTED)
		name_label.custom_minimum_size.x = LABEL_WIDTH
		row.add_child(name_label)
		var value := UiWidgets.label("")
		row.add_child(value)
		_values[key] = value
		body.add_child(row)
	body.add_child(UiWidgets.spacer())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	body.add_child(buttons)
	_yes = UiWidgets.button("Rasten", confirm)
	_yes.name = "Yes"
	_yes.custom_minimum_size = Vector2(90, 20)
	buttons.add_child(_yes)
	var no := UiWidgets.button("Weiterziehen", close)
	no.name = "No"
	no.custom_minimum_size = Vector2(90, 20)
	buttons.add_child(no)


func refresh() -> void:
	var info: Dictionary = Survival.rest_info()
	var risk := str(info["risk"])
	_set_value("Überfall", "Risiko %s" % risk, RISK_COLORS.get(risk, UiPalette.text()))
	if float(info["chance"]) <= 0.0:
		_set_value("Überfall", "Hier seid ihr sicher.", UiPalette.GREEN)
	_why.text = Survival.safety_text()
	var enough: bool = info["have"] >= info["need"]
	_set_value(
		"Proviant",
		"%d von %d nötig, Vorrat %d" % [info["have"], info["need"], Survival.food_count()],
		UiPalette.text() if enough else UiPalette.ORANGE
	)
	var cap := roundi(float(info["cap"]) * 100.0)
	_set_value(
		"Erholung",
		(
			"%d Stunden, TP und MP voll" % Survival.rest_hours()
			if cap >= 100
			else "nur bis %d %% der TP und MP" % cap
		),
		UiPalette.text() if cap >= 100 else UiPalette.ORANGE
	)


func _set_value(key: String, text: String, color: Color) -> void:
	var l: Label = _values[key]
	l.text = text
	l.add_theme_color_override("font_color", color)


## Rasten. Schließt zuerst, damit ein Überfall ohne offenes Fenster beginnt.
func confirm() -> void:
	if not is_open:
		return
	close()
	var res: Dictionary = Survival.rest()
	if not res.get("ok", false):
		Events.log_message(str(res.get("text", "")), "warning")


func _focus_first() -> void:
	if is_open:
		_yes.grab_focus()
