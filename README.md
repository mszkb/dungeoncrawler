# Dungeon Crawler (Arbeitstitel)

Grid-basierter Ego-Dungeon-Crawler mit Idle-Elementen in **Godot 4.8 (GDScript)** –
inspiriert von Wizardry 6/7, Dungeon Master und Legend of Grimrock.
Pixelart, 2.5D (Low-Res-3D + Billboards), Bewegung ohne Animation, 5 Tiles Sicht.
Biome: Wald, Keller, Gewölbe.

## Setup

1. [Godot 4.8 stable](https://godotengine.org/download) installieren (Standard-Version, nicht .NET).
2. Repo klonen, `project.godot` im Editor öffnen (Import dauert beim ersten Mal kurz).
3. F5 startet `scenes/main/main.tscn` (Testkarte).

### Steuerung (M0)

| Taste | Aktion |
|---|---|
| W / ↑ | vorwärts |
| S / ↓ | rückwärts |
| A / D | Seitenschritt links/rechts |
| Q / ← , E / → | drehen links/rechts |
| Leertaste / F | interagieren (Tür öffnen/schließen, Schild lesen) |
| F3 | Debug-Overlay (Position, Richtung, 2D-Karte) |

## Entwicklung

```bash
tools/run_tests.sh                   # Import + GUT-Tests headless (GODOT=/pfad/zu/godot)
pip install "gdtoolkit==4.*"
gdlint scripts tests tools && gdformat --check scripts tests tools
godot --headless --export-release Linux   # Export (Templates nötig), Presets: Linux, Windows, Web
```

CI (GitHub Actions): Lint + Tests bei jedem Push, Exporte als Artefakte auf `main`/manuell.

## Dokumentation

- [Architektur & Konventionen](docs/architecture.md) · [Schnittstellen](docs/interfaces.md)
- [Map-Format](docs/map-format.md)
- [ADR 0001: Rendering](docs/adr/0001-rendering.md)
- [Stil-Guide & Palette](docs/style-guide.md)
- [Oberfläche (UI)](docs/ui.md)
- [Steuerung & Debug-Werkzeuge](docs/controls.md)
- [Projektstand pro Issue](docs/status.md)
- [Versionen & Releases](docs/releases.md)
- [Credits & Lizenzen](CREDITS.md)

## Lizenz

Code: noch festzulegen. Assets: siehe [CREDITS.md](CREDITS.md).
