# Welt: Spielzeit, Tageszeit, Wetter (#74)

Autoload **`World`** (`scripts/core/world.gd`), Daten in `data/world/`.

## Spielzeit und Tageszeit (#76)

- `World.minutes` zählt die Spielminuten seit Spielbeginn (Start 08:00, `start_minutes`).
- Zeit vergeht nur durch Aktionen (`data/world/time.json`):

  | Aktion | Spielzeit |
  |---|---|
  | Schritt | `minutes_per_step` (2) |
  | Drehen | `minutes_per_turn` (0) |
  | Rasten | `rest_minutes` (8 h) |
  | Kampf | 1 Minute pro Runde, mindestens 3 |
  | Idle-Abwesenheit | 1:1 |

  Dialoge, Menüs und Kampf-Eingaben halten die Zeit an. Schritte zählen nur im Modus `EXPLORE`.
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
  Der Wald nutzt die freigestellte Baumlinie (`forest/w7/backdrop_treeline.png`). Dahinter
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

- **Zustände:** `clear`, `wind`, `rain`, `snow`, definiert in `data/world/weather.json`.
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

Tests: `tests/world/test_weather_world.gd`.
