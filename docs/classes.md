# Klassen, Progression & Balancing (#24–#31)

Alle Zahlen sind **Daten** unter `data/classes/` – zum Balancen JSON ändern,
`tools/run_tests.sh -gdir=res://tests/party` laufen lassen (Leitplanken in
`tests/party/test_balance.gd`) und die Tabellen unten neu erzeugen:

```bash
godot --headless -s res://scripts/party/tools/balance_report.gd > /tmp/report.md
```

## Dateien

| Datei | Inhalt |
|---|---|
| `progression.json` | Attribut-Namen, XP-Kurve, Punkte pro Level, Formeln der abgeleiteten Werte, Status-Boni, Rasten, Wiederbelebung, Party-Größe, Simulations-Gegner |
| `<klasse>.json` | `warrior`, `mage`, `cleric`, `rogue`: Boni, Mindestwerte, HP/MP-Wachstum, erlaubte Ausrüstung, Start-Ausrüstung/-Items/-Fähigkeiten, Skillbaum, Zauberschulen + Zauberstufen, Titel |
| `races.json` | Völker (Mensch, Zwerg, Elf, Halbling): Attribut-Modifikatoren, HP-Bonus, Stat-Boni |
| `skills.json` | Fähigkeiten (`active` / `passive` / `utility`) |
| `presets.json` | Schnellstart-Gruppen für den Charakter-Generator |
| `data/items/*.json` | Waffen, Rüstungen, Verbrauchsgüter, Schlüssel/Misc |

## Attribute

| Schlüssel | Anzeige | Wirkt auf |
|---|---|---|
| `str` | Stärke | Angriff, Tragkraft |
| `dex` | Agilität | Treffer, Ausweichen, Tempo (Initiative), Fallen/Schlösser |
| `con` | Vitalität | HP (Basis + Wachstum), Gift-/Elementresistenz |
| `int` | Intelligenz | Magie + MP des Magiers |
| `wis` | Frömmigkeit | Magie + MP des Klerikers/Waldläufers, Magieresistenz |
| `cha` | Glück | Krit, Ausweichen, Geheimtüren finden |

Modifikator = Attribut − 10. Abgeleitete Werte (`progression.json → derived`):
`wert = base + Σ koeff × Modifikator + koeff_level × Level`, dazu Klassen-
(`stat_bonus`, `stat_per_level`) und Volksboni, Ausrüstung (`stats`),
Modifikatoren (`add_modifier`), passive Fähigkeiten, Statuseffekte
(`status_stats` × `power`) und Biom-Boni (`biome_bonus`). `magic_attr` steht für
das Zauberattribut der Klasse.

**HP** = `hp_base + Volk + Vit-Mod + (Level−1) × max(1, hp_per_level + ⌊Vit-Mod/2⌋)` + Boni.
**MP** erst ab der ersten Zauberstufe: `mp_base + Zauber-Mod + (Level−Startlevel) × max(0, mp_per_level + ⌊Mod/2⌋)` + Boni.

## Level-Up (#30)

- XP-Kurve: `xp(L) = 100 × (L−1)^1.8` (oder explizite `xp_curve.table`), Max-Level 20.
  Für Idle-Skalierung nur `base`/`exponent` anpassen.
- Pro Level: +1 Attributpunkt, +1 Fähigkeitspunkt (`spend_attribute_point`, `learn_skill`).
  Attribute max. 25 (Erstellung max. 18). HP/MP wachsen sofort mit.
- Skillbaum je Klasse: Eintrag `{"skill", "level", "requires": [...]}`; Fähigkeit hat `max_rank`.
- XP verteilt `Party.award_xp` gleichmäßig auf Lebende (Tote bekommen nichts).
- Die Level-Up-UI baut der UI-Bereich (#19) und hört auf `Party.character_leveled_up`.

## Klassen

| Klasse | Rolle | HP (Basis/Lvl) | MP (Basis/Lvl) | Waffen | Rüstung | Zauberschulen |
|---|---|---|---|---|---|---|
| Krieger | Front, Tank | 16 / 8 | – | Dolch, Schwert, Axt, Kolben, Speer + Schild | alle | – |
| Magier | Hinten, Schaden | 8 / 4 | 10 / 4 (Int) | Dolch, Stab | Robe | Feuer, Eis, Blitz, Arkan (Stufe 1–7) |
| Kleriker | Flex, Heilung | 11 / 4 | 8 / 3 (Fröm.) | Kolben, Stab + Schild | Robe, leicht, mittel | Heilig, Natur (Stufe 1–7) |
| Dieb/Waldläufer | Hinten, Fernkampf, Utility | 10 / 5 | 6 / 2 (Fröm.) ab Lvl 8 | Dolch, Schwert, Bogen, Schleuder | Robe, leicht | Natur (Stufe 1–3) |

**Fähigkeiten**

- Krieger: Schildblock (aktiv, + passiv Vert. mit Schild), Kraftschlag, Provozieren,
  Zähigkeit, **Berserker** (passiv, < 50 % HP), Waffenmeister.
- Magier: Arkanes Wissen, Meditation, Zauberfokus, Manaschild. Zauberlisten liefert Bereich Zauber.
- Kleriker: **Untote vertreiben**, Hingabe, Heilende Hände, Zähigkeit, Göttlicher Schutz.
  Wiederbelebung/Entgiftung/Segen sind Zauber (`holy`) bzw. Items.
- Dieb/Waldläufer: **Fallen entschärfen, Schlösser knacken, Geheimtüren finden** (Utility-
  Proben über `Party.skill_check`), Hinterhalt, Bogenschießen, **Waldkunde** + Klassen-Wald-
  bonus (`biome_bonus.forest`), Meucheln. Entscheidung: Dieb und Waldläufer sind **eine**
  Klasse (`rogue`), der Waldläufer-Aspekt kommt über Waldbonus, Bogen und Naturzauber.

**Zauberstufen** (`spell_levels`: Charakterlevel → höchste Zauberstufe):
Magier und Kleriker 1→1, 3→2, 5→3, 7→4, 9→5, 11→6, 13→7 ·
Dieb/Waldläufer 8→1, 12→2, 16→3. Dieselbe Tabelle steht als Array
`spell_progression` (Level für Stufe 1, 2, …) in der Klassendatei – das Format,
das der Bereich Zauber liest (`docs/spells.md`). Beide Felder müssen übereinstimmen
(Test `test_spell_tables_consistent`).

## Formation & Party (#25)

- 1–6 Mitglieder (Start empfohlen 4). Reihe 0 = vorne (max. 3), 1 = hinten.
- Nahkampf (`range: melee`) nur aus Reihe 0; Speer (`reach`) und Fernkampf (`ranged`) auch hinten.
- Alle tot → `Events.party_wiped` (Game-Over). Wiederbelebung: Schriftrolle, Zauber
  oder Tempel (`Party.revive(c, true)`, 50 Gold × Level, 25 % HP).
- Rasten (`Party.rest()`): 1 Proviant pro lebendem Mitglied, 8 Stunden, volle HP/MP,
  entfernt Schlaf/Blind/Stille/Lähmung. Signal `Party.rested(report)` für Idle.

## Charakter-Generator (#31)

![Charakter-Generator](images/character_creation.png)

Szene `scenes/party/character_creation.tscn` (Logik `CharacterGenerator`):
Name, Volk, Klasse, Portrait, Bonuspunkte würfeln (4W4+2) oder feste Punkte (12),
Verteilung per +/−, Klassen-Mindestwerte, Reihe, Presets. Validierung: Fehler
blockieren (leer, > 6, doppelte Namen, Anforderungen, > 3 vorne), Hinweise warnen
(kein Krieger vorne, niemand vorne, < 4 Mitglieder).
Signale: `party_created(members)`, `cancelled`. Screenshot neu erzeugen:
`xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 -s res://scripts/party/tools/creation_screenshot.gd`

## Balancing-Tabellen

Simulation (`BalanceSim`): Mensch, 12 Punkte automatisch verteilt, pro Level
1 Attributpunkt in Primärattribute, erste lernbare Fähigkeit, Startausrüstung plus
angenommener Ausrüstungsfortschritt (+0,6 Schaden/Level). Referenzgegner gleichen
Levels: HP 8 + 6×L, Angriff 3 + 1,2×L, Vert. 0,5×L. *Schaden/Rd* = Nahkampf/Fernkampf
(ohne Zauber), *Treffer bis K.O.* = Gegnertreffer, die der Charakter aushält.
Die echte Kampfformel gehört dem Bereich Kampf – die Tabelle dient nur zum Abgleich.


### Kleriker (`cleric`)

| Lvl | XP | HP | MP | Angr. | Vert. | Magie | Treffer % | Zauberstufe | Schaden/Rd | Gegner-HP | Runden bis Sieg | Treffer bis K.O. |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0 | 16 | 13 | 0 | 4 | 4 | 67 | 1 | 3.2 | 14 | 4.4 | 8 |
| 2 | 100 | 22 | 20 | 1 | 5 | 5 | 68 | 1 | 3.6 | 20 | 5.5 | 9 |
| 3 | 348 | 31 | 26 | 1 | 6 | 6 | 69 | 2 | 4.1 | 26 | 6.3 | 11 |
| 5 | 1213 | 46 | 39 | 2 | 7 | 8 | 71 | 3 | 5.1 | 38 | 7.4 | 9 |
| 8 | 3320 | 75 | 72 | 4 | 9 | 14 | 74 | 4 | 6.8 | 56 | 8.3 | 10 |
| 10 | 5220 | 92 | 100 | 5 | 10 | 18 | 76 | 5 | 7.9 | 68 | 8.6 | 10 |
| 15 | 11562 | 163 | 156 | 7 | 13 | 23 | 81 | 7 | 11.0 | 98 | 8.9 | 12 |
| 20 | 20033 | 249 | 223 | 10 | 16 | 28 | 86 | 7 | 14.4 | 128 | 8.9 | 14 |

### Magier (`mage`)

| Lvl | XP | HP | MP | Angr. | Vert. | Magie | Treffer % | Zauberstufe | Schaden/Rd | Gegner-HP | Runden bis Sieg | Treffer bis K.O. |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0 | 9 | 16 | 0 | 3 | 6 | 74 | 1 | 2.7 | 14 | 5.1 | 4 |
| 2 | 100 | 13 | 23 | 1 | 3 | 9 | 75 | 1 | 3.2 | 20 | 6.2 | 4 |
| 3 | 348 | 17 | 29 | 1 | 3 | 11 | 77 | 2 | 3.8 | 26 | 6.8 | 4 |
| 5 | 1213 | 25 | 46 | 3 | 4 | 15 | 81 | 3 | 5.5 | 38 | 6.9 | 4 |
| 8 | 3320 | 37 | 85 | 4 | 5 | 19 | 85 | 4 | 6.9 | 56 | 8.1 | 4 |
| 10 | 5220 | 45 | 108 | 6 | 6 | 22 | 89 | 5 | 8.9 | 68 | 7.7 | 4 |
| 15 | 11562 | 65 | 164 | 9 | 8 | 38 | 98 | 7 | 13.1 | 98 | 7.5 | 4 |
| 20 | 20033 | 85 | 250 | 12 | 10 | 44 | 106 | 7 | 16.2 | 128 | 7.9 | 4 |

### Dieb/Waldläufer (`rogue`)

| Lvl | XP | HP | MP | Angr. | Vert. | Magie | Treffer % | Zauberstufe | Schaden/Rd | Gegner-HP | Runden bis Sieg | Treffer bis K.O. |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0 | 12 | 0 | 1 | 5 | -1 | 85 | 0 | 4.4 | 14 | 3.2 | 8 |
| 2 | 100 | 18 | 0 | 2 | 5 | -1 | 88 | 0 | 5.2 | 20 | 3.9 | 8 |
| 3 | 348 | 24 | 0 | 3 | 5 | 0 | 90 | 0 | 6.5 | 26 | 4.0 | 7 |
| 5 | 1213 | 36 | 0 | 4 | 6 | 1 | 95 | 0 | 8.3 | 38 | 4.6 | 6 |
| 8 | 3320 | 54 | 3 | 6 | 7 | 2 | 103 | 1 | 10.6 | 56 | 5.3 | 7 |
| 10 | 5220 | 66 | 3 | 7 | 8 | 3 | 108 | 1 | 12.2 | 68 | 5.6 | 6 |
| 15 | 11562 | 96 | 3 | 10 | 10 | 6 | 120 | 2 | 16.9 | 98 | 5.8 | 6 |
| 20 | 20033 | 126 | 3 | 13 | 12 | 8 | 133 | 3 | 21.4 | 128 | 6.0 | 6 |

### Krieger (`warrior`)

| Lvl | XP | HP | MP | Angr. | Vert. | Magie | Treffer % | Zauberstufe | Schaden/Rd | Gegner-HP | Runden bis Sieg | Treffer bis K.O. |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0 | 22 | 0 | 6 | 7 | 0 | 68 | 0 | 5.0 | 14 | 2.8 | 22 |
| 2 | 100 | 33 | 0 | 8 | 8 | 1 | 69 | 0 | 5.8 | 20 | 3.4 | 33 |
| 3 | 348 | 45 | 0 | 9 | 10 | 1 | 70 | 0 | 6.7 | 26 | 3.9 | 45 |
| 5 | 1213 | 72 | 0 | 11 | 13 | 2 | 72 | 0 | 8.2 | 38 | 4.7 | 29 |
| 8 | 3320 | 109 | 0 | 15 | 15 | 4 | 75 | 0 | 10.7 | 56 | 5.2 | 25 |
| 10 | 5220 | 143 | 0 | 18 | 16 | 5 | 77 | 0 | 12.7 | 68 | 5.3 | 21 |
| 15 | 11562 | 231 | 0 | 24 | 20 | 7 | 82 | 0 | 17.8 | 98 | 5.5 | 21 |
| 20 | 20033 | 331 | 0 | 30 | 23 | 10 | 87 | 0 | 23.0 | 128 | 5.6 | 22 |

## Offen / Ideen

- Prestige/Neustart für Idle-Langzeitmotivation (#30, optional) – noch nicht umgesetzt.
- Portraits: `assets/gfx/portraits/<portrait_id>.png` (Bereich Grafik); bis dahin
  zeichnet der Generator farbige Platzhalter.
