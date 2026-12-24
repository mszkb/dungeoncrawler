# Idle-System – Design (Issue #56)

**Zurzeit ausgeblendet** (Wunsch des Projektinhabers, v0.21.0): `"enabled": false` in
`data/idle/config.json`. Kein Zugang, kein Ertrag, kein Bericht nach der Rückkehr; Code, Daten und
Spielstände bleiben. Mit `true` ist alles wieder da.

Status: verbindlich für #57–#59. Zahlen sind Startwerte für das Balancing und
liegen vollständig in `data/idle/*.json` – dieses Dokument beschreibt Modell
und Begründung, nicht die finalen Werte.

## Leitidee

> **Der Dungeon erobert, die Idle-Schleife erntet.**

Aktives Spielen (manuelles Erkunden neuer Gebiete, Kämpfe, Rätsel) ist der
einzige Weg, *neue* Idle-Quellen freizuschalten. Die Idle-Schleife liefert
danach laufend Ressourcen aus den bereits eroberten Gebieten, mit denen das
**Lager** (Basis) ausgebaut wird – und das Lager macht die Party im Dungeon
stärker. Daraus entsteht ein geschlossener Kreislauf:

```
 Dungeon (aktiv)  ── Gebiet erkundet/abgeschlossen ──▶  neue Idle-Quelle
       ▲                                                      │
       │                                                      ▼
 Party-Boni (Angriff, HP, Licht …) ◀── Lager-Upgrades ◀── Ressourcen/s
       │                                                      ▲
       └── Auto-Erkundung (sichtbar, #59) ── Meisterschaft ───┘
```

Begründung: Idle soll den Grind abnehmen (Gold/XP/Material), aber nie die
Exploration ersetzen. Deshalb gibt es **keine** Idle-Quelle ohne vorheriges
aktives Erobern, und die stärksten Boni wirken nur im aktiven Spiel.

## Ressourcen (`data/idle/resources.json`)

| ID | Name | Herkunft (Biom) | Verwendung |
|---|---|---|---|
| `gold` | Gold | überall | Lager-Upgrades, später Händler |
| `xp` | Erfahrung | überall (Kämpfe) | „Übungsplatz“-Pool, den die Party abrufen kann (Vertrag Charakter) |
| `wood` | Holz | Wald | Bau-Upgrades (Sägewerk, Lagerhaus) |
| `ore` | Erz | Keller | Schmiede (Angriff/Verteidigung) |
| `essence` | Essenz | Gewölbe | Bibliothek/Tempel (Magie, Heilung) |

Alle Werte sind `float` (Bruchteile pro Sekunde akkumulieren sauber); die UI
zeigt abgerundet mit Notation (`1.23K`, `4.50M`, `7.89B`, `1.00T`, danach
`aa`, `ab` …) über `IdleEngine.format_number()`.

## Quellen (`data/idle/sources.json`)

Eine **Quelle** ist ein erobertes Dungeon-Gebiet, das die Party im Hintergrund
„abläuft“ (abstrahierte Auto-Runs). Jede Quelle hat:

- `rates`: Grundertrag pro Sekunde je Ressource,
- `unlock`: Bedingung, wann sie aktiv wird,
- `map` (optional): Karten-ID für die sichtbare Auto-Erkundung (#59),
- `run_seconds`: Dauer eines abstrahierten Runs (nur für den Bericht: „~N Runs“).

Freischaltung (`unlock`), alle Bedingungen sind ODER-verknüpft:

| Schlüssel | Bedeutung |
|---|---|
| `flag` | `Game.get_flag(flag)` ist wahr (z. B. vom Bereich Levels/Dialoge gesetzt, Konvention `area_cleared_<map_id>`) |
| `explored` | `{"map": id, "ratio": 0.8}` – Anteil betretener begehbarer Zellen der Karte |
| `always` | `true` – von Anfang an aktiv (Startquelle, damit der Kreislauf sofort sichtbar ist) |

Zusätzlich kann jeder Bereich `Idle.unlock_source(id)` aufrufen.

### Meisterschaft

Jeder **vollständige sichtbare Auto-Run** (#59) einer Quelle erhöht deren
Meisterschaft um 1. Pro Stufe +5 % Ertrag, gedeckelt bei +100 % (20 Runs).
So lohnt es sich, die Auto-Erkundung gelegentlich aktiv laufen zu lassen –
das ist die „aktiv schlägt passiv“-Regel innerhalb der Idle-Schleife.

## Lager-Upgrades (`data/idle/upgrades.json`)

Kostenkurve pro Stufe `n` (0-basiert): `kosten(n) = base · growth^n` je
Ressource, abgerundet. `growth` 1.15–1.6 (klassische Idle-Kurve: linearer
Nutzen, exponentielle Kosten ⇒ natürliche Verlangsamung, keine harte Wand).

Effekt-Typen (pro Stufe additiv):

| `type` | Felder | Wirkung |
|---|---|---|
| `rate_mult` | `resource`, `value` | +value auf den Multiplikator dieser Ressource (`"*"` = alle) |
| `offline_cap` | `value` (Sekunden) | verlängert den Offline-Deckel |
| `offline_efficiency` | `value` | erhöht den Offline-Effizienzfaktor |
| `bonus` | `key`, `value` | Dungeon-Bonus, abfragbar über `Idle.get_bonus(key)` |

Startausbau: Schatzkammer (Gold), Übungsplatz (XP), Sägewerk (Holz),
Schmiede (Erz + Bonus `attack`), Bibliothek (Essenz + Bonus `magic`),
Tempel (Bonus `hp_max`), Lagerhaus (Offline-Deckel), Kundschafter
(Offline-Effizienz), Fackelmacher (Bonus `light`).

**Idle → Dungeon**: Die Boni (`attack`, `defense`, `hp_max`, `magic`,
`light` …) sind reine Zahlen; Party/Kampf/Engine fragen sie mit
`Idle.get_bonus(key)` ab (z. B. `Character.get_stat("attack") + Idle.get_bonus("attack")`).
Damit bleibt der Idle-Bereich unabhängig von deren Implementierung.

## Formeln (deterministisch)

```
rate[r] = Σ_quelle_aktiv  quelle.rates[r] · (1 + 0.05 · min(meisterschaft, 20))
          · (1 + Σ rate_mult[r] + Σ rate_mult["*"])
          · global_mult                       # Prestige-Hook, aktuell 1.0
tick(s):    resources[r] += rate[r] · s       # s = explizite Sekunden
offline(s): s' = min(s, cap);  gains[r] = rate[r] · s' · efficiency
```

Raten ändern sich nur durch Spieleraktionen (Upgrade kaufen, Quelle
freischalten, Meisterschaft). Während Offline-Zeit passiert nichts davon,
also ist die Offline-Berechnung **geschlossen** (eine Multiplikation statt
Simulation) und exakt gleich zu `tick()` mit Faktor `efficiency`.
Kein Zufall in der Engine ⇒ Tests ohne Zeitabhängigkeit.

### Online-Tick

`Idle._process(delta)` akkumuliert echte Zeit und ruft `tick()` in festen
Schritten (0,25 s) auf – unabhängig von der Framerate. Pausiert, wenn
`get_tree().paused` oder `Game.mode == MENU`. In allen anderen Modi
(Erkunden, Kampf, Dialog, Idle) läuft der Ertrag mit 100 %.

### Offline (#58)

| Parameter | Start | Ausbau |
|---|---|---|
| Deckel | 8 h | Lagerhaus +1 h/Stufe, max. 4 Stufen ⇒ 12 h |
| Effizienz | 50 % | Kundschafter +5 %/Stufe, max. 6 Stufen ⇒ 80 % |

Begründung: Offline < Online, damit aktives Spielen lohnender bleibt, aber
genug, dass sich das Zurückkommen anfühlt wie eine Belohnung.

**Uhr-Schutz** (nur Hinweis, kein Anti-Cheat): Differenz < 0 ⇒ 0 s und
Hinweis `clock_warning = "negative"`; Differenz > 30 Tage ⇒ Deckel greift
ohnehin, Hinweis `"too_large"`. Zusätzlich merkt sich das Savegame den
letzten bekannten Unix-Zeitpunkt; liegt die aktuelle Zeit davor, ebenfalls
`"negative"`.

## Auto-Erkundung (#59)

- Nur auf Karten mit einer freigeschalteten Quelle mit `map`, und nur über
  bereits **betretene** Zellen (`explored == 2`) und offene Kanten/offene
  Türen. Geschlossene Türen, Gitter, Fels und blockierende Entities sind tabu.
- Ein Run besucht alle erreichbaren betretenen Zellen (gierig: nächstes noch
  nicht besuchtes Feld per Breitensuche) und kehrt zum Startfeld zurück.
- Schritte über `Game.mover` (sofortige Tile-Sprünge, gleicher Code wie
  manuelle Bewegung ⇒ Automap/Renderer/Events funktionieren mit), getaktet
  mit `step_interval` (Standard 0,35 s). Keine Tweens.
- `Game.mode = IDLE` während des Runs (manuelle Steuerung gesperrt). Jede
  Taste/Mausklick bricht ab und stellt den vorherigen Modus wieder her.
- Kämpfe: Betritt die Party ein Feld mit `monster_spawn`, oder würfelt der
  Zufallsbegegnungs-Check (`encounter_chance` pro Schritt, mit festem Seed
  pro Run), wird `Combat.simulate(encounter, party)` aufgerufen (Fallback:
  `IdleCombatMock`, gleiches Ergebnisformat). Sieg ⇒ XP/Loot gutgeschrieben;
  Niederlage oder HP-Anteil der Party unter `retreat_hp_ratio` (30 %) ⇒
  Abbruch („Rückzug“). Echte Begegnungs-Events (`encounter_triggered`) von
  außen brechen ebenfalls ab.
- Run abgeschlossen ⇒ `run_reward` der Quelle + Meisterschaft +1.

## Prestige (später, optional)

Hook vorhanden: `global_mult` in der Engine. Geplant als „Ruhm“: Reset der
Lager-Stufen gegen einen permanenten Multiplikator. Nicht Teil von M-Idle.

## Balancing-Grundidee

- Startquelle ~1 Gold/s ⇒ erstes Upgrade (25 Gold) nach < 30 s, damit die
  Mechanik sofort verstanden wird.
- Jede neue Quelle ≈ ×2–3 des bisherigen Gesamtertrags ⇒ Erobern eines neuen
  Gebiets ist immer der größte Sprung (Dungeon > Idle).
- Upgrade-Nutzen linear (+10–25 %/Stufe), Kosten exponentiell ⇒ nach einigen
  Stufen ist die nächste Quelle (= aktives Spiel) wieder attraktiver.
- Offline 8 h × 50 % ≈ 4 h Online-Ertrag ⇒ reicht für 1–3 Upgrades.

## API (Kurzfassung, Details in `docs/interfaces.md` Abschnitt Idle)

```gdscript
Idle.resources            # {id: float}
Idle.rates                # {id: float} pro Sekunde
Idle.tick(seconds)
Idle.compute_offline(seconds, apply := true) -> Dictionary   # Bericht
Idle.buy_upgrade(id) -> bool; Idle.upgrade_cost(id) -> Dictionary
Idle.unlock_source(id); Idle.get_bonus(key) -> float
Idle.start_auto_explore() -> bool; Idle.stop_auto_explore(reason)
Events.idle_report_ready(report)
```

Beispiel-Bericht: `data/idle/example_report.json`.
