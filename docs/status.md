# Projektstand (Integration, 2026-12-20)

Stand von Branch `main` (vormals `claude/integration`): alle acht Bereiche gemergt, **541 GUT-Tests grün**,
gdlint/gdformat sauber, CI grün inkl. Exporte Linux/Windows/Web; der Web-Build wird
automatisch nach Branch `web-build` veröffentlicht. Startkarte: `forest_1`.

Legende: ✅ erledigt · 🟡 teilweise · ⬜ offen

| # | Issue | Stand | Anmerkung |
|---|---|---|---|
| 1 | Godot-Projekt | ✅ | Godot 4.8, Compatibility, 640×360 (seit #72) |
| 2 | Grid-Bewegung | ✅ | ohne Tween, Kollision, Automap-Hook |
| 3 | Map-Format | ✅ | `docs/map-format.md` |
| 4 | Level-Editor-Workflow | ✅ | Block-Skizzen + `tools/maps/map_tool.gd` |
| 5 | SPIKE Rendering | ✅ | Hybrid 3D + Billboards, `docs/adr/0001-rendering.md` |
| 6 | Dungeon-Renderer | ✅ | 5 Tiles, Tiefenbänder, Biome, Billboards, Licht-Bonus |
| 7 | Savegame & Zeitstempel | ✅ | Provider-System, 6 Slots + Autosave (UI) |
| 8 | Stil-Guide & Palette | ✅ | Resurrect 64, Pixel-Fonts aus #9 |
| 9 | Assets recherchieren/lizenzieren | ✅ | CC0/CC-BY, `CREDITS.md`, `docs/assets.md` |
| 10 | Asset-Pipeline | ✅ | `tools/assets/` |
| 11 | Biom Wald | 🟡 | Texturen selbst erzeugt (prozedural), kein Fremd-Pack |
| 12 | Biom Keller | ✅ | |
| 13 | Biom Gewölbe | ✅ | |
| 14 | Monster & NPC-Sprites | 🟡 | alle Sprites da, keine Animationsframes |
| 15 | Items, Icons, Zauber-Effekte | 🟡 | Icons komplett; einige VFX/Deko prozedural |
| 16 | Audio | ✅ | SFX, Musik, Ambient, Crossfade, Busse |
| 17 | UI Hauptlayout | ✅ | |
| 18 | Inventar & Ausrüstung | ✅ | Paperdoll, Drag & Drop, Tragkraft |
| 19 | Charakterbogen & Level-Up | ✅ | |
| 20 | Automap | ✅ | Mini-Map, Vollbild, Notizen |
| 21 | Hauptmenü, Party-Erstellung, Optionen, Pause | ✅ | |
| 22 | Idle-/Basis-Screen | ✅ | |
| 23 | Tooltips, Textbox, Eingabe-Hinweise | 🟡 | grafische Input-Prompts (Gamepad-Icons) fehlen |
| 24 | Charakter-Datenmodell | ✅ | |
| 25 | Party & Formation | ✅ | |
| 26–29 | Klassen Krieger/Magier/Kleriker/Dieb-Waldläufer | ✅ | Dieb+Waldläufer = eine Klasse `rogue` |
| 30 | Progression & Balancing | 🟡 | Prestige (optional) offen |
| 31 | Charakter-Generator | ✅ | |
| 32 | Kampf-Entscheidung | ✅ | rundenbasiert nach Wizardry 7, `docs/combat.md` |
| 33–38 | Kampf: Zustand, Aktionen, Status, KI/Begegnungen, Loot, UI | ✅ | |
| 39 | Auto-Kampf / Idle | 🟡 | Simulation + Presets + Auswahl im Charakterbogen; kein Regel-Editor |
| 40–43 | Zauber: System, Angriff, Heilung, Utility | ✅ | |
| 44 | Zauber-VFX & Audio | ✅ | teils prozedurale Frames |
| 45–49 | Dialoge, Dialog-UI, NPCs/Quests, Story, Level-Dialoge | ✅ | `docs/story.md` |
| 50 | Level-Design-Dokument | ✅ | `docs/level-design.md` |
| 51–53 | Level Wald, Keller (+ Keller 2), Gewölbe | ✅ | Endboss Magister Velmor |
| 54 | Übergänge & Ambiente | ✅ | |
| 55 | Interaktive Objekte | ✅ | |
| 56–59 | Idle: Konzept, Engine, Offline, Auto-Erkundung | ✅ | `docs/idle-design.md` |
| 60 | Test & CI | ✅ | GUT, gdtoolkit, Actions, Exporte, web-build |
| 61 | MVP-Meilensteine & Board | ⬜ | nicht bearbeitet |
| 71 | Debug-Werkzeuge für Playtests | ✅ | Truhen-Bug behoben, F3/F4/F1/F6 (Cheats mit `?debug=1`), Pausemenü „Steuerung“/„Bug melden“, Automap-Legende, `docs/controls.md` |
| 72 | UI-Rahmen im Wizardry-7-Stil | ✅ | 640×360, Party-Panels links/rechts, unterer Rand mit Controls-/Text-/Kampf-Modus, Fenster in der Mitte, `docs/ui-layout.md` |

## Bekannte Punkte / Empfehlungen

- **Balancing:** Gewölbe auf niedriger Stufe schwer (Velmor Stufe 5: 4/20 Siege,
  geschwächt 13/20). Spieltest nötig.
- **Spells:** offizielles „stilles“ Wirken für `Combat.simulate` (statt Zugriff auf
  interne Methoden) wäre sauberer.
- **Grafik:** Animationsframes für Gegner, Wald-Fremdtexturen, Gamepad-Input-Prompts.
- **#61:** Meilensteine/Board anlegen (organisatorisch, nicht im Code).
- Hygiene-Tests sichern parallele Arbeit ab: eindeutige `class_name`, alle
  `res://`-Verweise in `data/` existieren, alle Begegnungsgruppen existieren.
