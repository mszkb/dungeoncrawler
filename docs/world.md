# Welt: Spielzeit, Tageszeit, Wetter (#74)

Autoload **`World`** (`scripts/core/world.gd`), Daten in `data/world/`.

## Spielzeit und Tageszeit (#76)

- `World.minutes` zählt die Spielminuten seit Spielbeginn (Start 08:00, `start_minutes`).
- Zeit vergeht nur durch Aktionen (`data/world/time.json`):

  | Aktion | Spielzeit |
  |---|---|
  | Schritt | `minutes_per_step` (2) |
  | Drehen | `minutes_per_turn` (0) |
  | Rasten | `rest_minutes` (8 h), bei Überfall bis zum Aufwachen |
  | Kampf | 1 Minute pro Runde, mindestens 3 |
  | Idle-Abwesenheit | 1:1 |

  Dialoge, Menüs und Kampf-Eingaben halten die Zeit an. Schritte zählen nur im Modus `EXPLORE`.
- **Immer Tag:** In einem neuen Spiel gelten Licht und Phase von `eternal_day_hour`, bis das
  Flag `night_flag` (`tower_open`) gesetzt ist. Die Uhr läuft weiter. Dann springt sie auf
  `first_night_hour` vor, `Events.first_night_began` kommt und `first_night` ist gesetzt.
  Der Sprung macht nicht hungrig. Spielstände ohne `night_free` haben Tag und Nacht wie bisher.
  `World.set_time_of_day()` (Debug, Werkzeuge) gibt die Nacht ebenfalls frei.
- Phasen `dawn`, `day`, `dusk` und `night` (Grenzen in `phases`). `World.tags()` liefert
  z. B. `["time:night"]`. Diese Tags sind die Bedingungen für datengetriebene Regeln: Kampf #78,
  Skills/Items #79, Umgebungsgeräusche #75.
- `World.atmosphere()` interpoliert die `keyframes` zyklisch:
  - Himmel oben/unten
  - Nebel
  - Tönung der Welt und des Panoramas
  - Lichtreichweite (`light_scale`)
  - Sterne
- Renderer: Biome mit `day_night = true` (nur der Wald) übernehmen diese Werte bei jedem
  `Events.world_time_changed` sofort, ohne Tween. Bei 2 Minuten pro Schritt wirkt das weich.
  Der Wald nutzt eine Baumsilhouette (`forest/w7/far_silhouette.png`, `FarView`). Dahinter
  zeichnet `backdrop_panorama.gdshader` den Himmelsverlauf sowie prozedurale Sterne und
  Mond, darüber liegt das Wolkenband `sky/clouds.png` (`BiomeTheme.clouds`, getönt). Ist
  ein Panorama deckend, wird es nur getönt.
- Anzeige: Uhrzeit unter dem Kompass („Tag 1, 08:00“). Speicherstand: Schlüssel `world`.
- Debug: F6 → „Uhrzeit“ (`21`, `6:30` oder `+90`).

| Morgen | Tag | Abend | Nacht |
|---|---|---|---|
| ![](images/forest_time_dawn_n.png) | ![](images/forest_time_day_n.png) | ![](images/forest_time_dusk_n.png) | ![](images/forest_time_night_n.png) |

Nacht mit Mond (Blick Osten, 01:00): ![](images/forest_time_night_e.png)

Tests: `tests/world/test_world_time.gd`, `tests/graphics/test_open_biome.gd`.

## Zufällige Umgebungsgeräusche (#75)

`AmbientScheduler` (`scripts/core/ambient_scheduler.gd`, als `Audio.ambient_random`) spielt
beim Erkunden einzelne Geräusche in unregelmäßigen Abständen, wie in Wizardry 7.

- **Daten:** `data/ambient_sounds.json`, je Biom `file`, `volume_db`, `weight`, `cooldown`
  (Sekunden), `pan` (`left`/`right`/`center`/`random`) und Bedingungen. `when` verlangt
  alle Tags, `when_any` mindestens einen, Tags aus `World.tags()`, z. B. die Eule nur bei
  `time:night`/`time:dusk`. Pausen `pause_min`–`pause_max`, erste Pause `first_pause`.
- **Wiederholung:** Kein Geräusch zweimal hintereinander. Jedes Geräusch hat einen eigenen
  Cooldown, Auswahl gewichtet per RNG.
- **Bus:** Eigener Bus **Atmo** mit Panner für die Stereo-Position und Regler „Geräusche“ in
  den Optionen.
- **Ducking:** Bei Dialog, Kampf und Menü wird der Bus um `duck_db` abgesenkt, es startet
  nichts Neues und der Timer steht.
- **Dateien:** Test-Geräusche liegen unter `assets/sfx/random/<biom>_<name>.ogg` (kein Loop).
  Die Serie liefert die Assets-Session, eingetragen wird sie nur in der JSON.

Tests: `tests/graphics/test_ambient_random.gd`.

## Wetter (#77)

- **Zustände:** `clear`, `wind`, `rain`, `snow`, `fog` (Nebel), definiert in `data/world/weather.json`.
- **Wechsel:** je Biom gewichtet (`biomes`), Dauer `duration_min`–`duration_max` Spielminuten.
  Der Wechsel geschieht beim Zeitfortschritt und folgt einem Seed (`weather_seed`, im
  Speicherstand), ist also deterministisch. Biome ohne Eintrag (Keller, Gewölbe) haben immer
  `clear`. Tags: `weather:<id>`, Signal `Events.weather_changed(old, new)`.
- **Optik:**
  - `WeatherOverlay` (`scripts/render/weather_overlay.gd`, im `OverlayHost` des
    Spielrahmens) zeigt `CPUParticles2D` aus `states.<id>.particles`: Regenstreifen,
    Schneeflocken sowie Blätter und Staub bei Wind.
  - `DungeonView.with_weather()` dunkelt ab (`darken`) und mischt Nebel und Himmel zur
    Wetterfarbe (`fog_mix`, `fog_color`).
  - Bodennebel in der Ferne (`mist` 0..1, `FarView`): bei klarem Himmel und Wind keiner, Regen und
    Schnee etwas, voll nur bei Nebelwetter.
  - Der Boden (`open_floor.gdshader`) wird nass (`wet`) und bekommt Pfützen- bzw.
    Schneeflecken (`puddles`, `snow`).
- **Audio:** Wetter-Loop (`loop`) auf dem Ambient-Bus zusätzlich zum Biom-Ambient, nachts im
  Wald ohne Wetter `night_forest`. Wechsel mit Überblendung (`Audio.update_weather_loop()`).
- **Anzeige:** Icons für Tageszeit und Wetter am Kompass. Debug: F6 → „Wetter“.
- **Leistung (Web, SwiftShader):** Regen −11 % gegenüber ohne Wetter.

| Klar | Wind | Regen | Schnee |
|---|---|---|---|
| ![](images/forest_weather_clear_n.png) | ![](images/forest_weather_wind_n.png) | ![](images/forest_weather_rain_n.png) | ![](images/forest_weather_snow_n.png) |

Regen bei Nacht: ![](images/forest_weather_rain_night_e.png)

Fernsicht bei Sonne, Dämmerung, Nebel, Regen, Schnee und Nacht:
![](images/wald_fernsicht.png)

Tests: `tests/world/test_weather_world.gd`, `tests/graphics/test_far_view.gd`.

## Kampf bei Wetter und Tageszeit (#78)

`CombatModifiers` (`scripts/combat/combat_modifiers.gd`) liest Regeln aus
`data/combat/conditions.json` im Format `{ "when": [tags], "effect": {...}, "label" }`.

- **Effekte:** `damage_mult` (multiplikativ), `hit_add` (Prozentpunkte) und `initiative_add`.
  Mit den Filtern `element` (Schadensart) und `attack` (`melee`/`reach`/`ranged`/`spell`)
  lassen sie sich einschränken.
- **Gültigkeit:** Beim Kampfbeginn übernimmt `Combat` die Tags aus `World.tags()`, sie gelten
  bis zum Kampfende.
- **Für beide Seiten gleich:** eingebaut in `CombatRules.initiative`, `hit_chance`,
  `physical_attack` und `apply_effect` (Zauberschaden).
- **Startwerte:**

  | Bedingung | Wirkung |
  |---|---|
  | Regen | Feuer −25 %, Blitz +25 %, Fernkampf −5 % |
  | Schnee | Eis +25 %, Feuer −15 %, Initiative −2 |
  | Wind | Fernkampf −15 %, Blitz +10 % |
  | Nacht | Treffer −5 %, Dunkel +20 %, Heilig −10 % |
  | Tag | Heilig +10 % |

- **Anzeige:** Die Rundenzeile zeigt die Bedingungen („Runde 1 · Nacht, Regen“), das Kampflog
  zu Beginn eine Zeile je Bedingung.
- **Später (#79):** Skills und Items bringen eigene Regeln über `CombatModifiers.extra_rules`
  bzw. eigene Tags mit.

![Kampf bei Regen in der Nacht](images/combat_conditions.png)

Tests (inkl. Balancing-Grenzen für alle Kombinationen): `tests/combat/test_combat_conditions.gd`.
