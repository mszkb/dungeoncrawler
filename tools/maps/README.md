# Karten-Werkzeuge (Bereich Levels, #4)

Workflow und Formatdetails: [`docs/level-design.md`](../../docs/level-design.md#editor-workflow-4--entscheidung).

```bash
# Block-Skizzen (src/*.json) -> data/maps/*.json
godot --headless -s res://tools/maps/map_tool.gd -- build [ids]
# Prüfen (Format, Ziele, Erreichbarkeit, fehlende Assets)
godot --headless -s res://tools/maps/map_tool.gd -- check [ids]
# Ist data/maps aktuell?
godot --headless -s res://tools/maps/map_tool.gd -- stale
# Vorschau
godot --headless -s res://tools/maps/map_tool.gd -- ascii forest_1
godot --headless -s res://tools/maps/map_tool.gd -- png forest_1 --out=docs/images/levels
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 \
    res://tools/maps/level_screenshots.tscn -- --out=docs/images/levels
```
