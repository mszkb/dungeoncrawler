class_name IdleReportPanel
extends PanelContainer
## Einfaches „Willkommen zurück“-Panel (#58) – Referenz/Fallback für die UI (#22).
##
## Baut sich im Code auf (keine Szene nötig). Verwendung:
##     var panel := IdleReportPanel.new()
##     add_child(panel)
##     panel.show_report(report)      # oder auto_listen = true
## Die UI darf ein eigenes Panel bauen; das Berichtsformat steht in docs/interfaces.md.

signal closed

## Hört selbst auf Events.idle_report_ready und zeigt sich dann.
@export var auto_listen: bool = false

var _title: Label
var _lines: VBoxContainer
var _button: Button


func _init() -> void:
	visible = false
	var box := VBoxContainer.new()
	add_child(box)
	_title = Label.new()
	_title.text = "Willkommen zurück"
	box.add_child(_title)
	_lines = VBoxContainer.new()
	box.add_child(_lines)
	_button = Button.new()
	_button.text = "Weiter"
	_button.pressed.connect(close)
	box.add_child(_button)


func _ready() -> void:
	if auto_listen:
		Events.idle_report_ready.connect(show_report)


func show_report(report: Dictionary) -> void:
	for c in _lines.get_children():
		c.queue_free()
	for line: String in report.get("lines", []):
		var l := Label.new()
		l.text = line
		_lines.add_child(l)
	visible = true
	_button.grab_focus.call_deferred()


func line_count() -> int:
	return _lines.get_child_count()


func close() -> void:
	visible = false
	closed.emit()
