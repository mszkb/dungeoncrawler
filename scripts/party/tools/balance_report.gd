extends SceneTree
## Gibt die Balancing-Tabellen (BalanceSim) als Markdown aus (#30).
##   godot --headless -s res://scripts/party/tools/balance_report.gd


func _init() -> void:
	print(BalanceSim.markdown_report())
	quit()
