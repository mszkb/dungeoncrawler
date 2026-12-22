# Überleben: Rasten, Fackeln, Proviant (Paket D)

Regelwerk zu Paket D. Leitlinie: Das Spieltempo ist ruhig, Vorräte sollen **spürbar, aber
nicht nervig** sein. Deshalb gilt überall:

- Nichts davon tötet, und nichts führt in eine Sackgasse (Rasten geht immer, auch hungrig).
- Kein Klein-Klein: Die Gruppe isst selbst und zündet die nächste Fackel selbst an.
- Kampfwerte bleiben unberührt. Dunkelheit und Hunger geben **keine** Kampfabzüge.
- Verbraucht wird nur beim Erkunden (`EXPLORE`). Auto-Erkundung (`IDLE`), Offline-Zeit,
  Dialoge und Menüs kosten weder Fackel noch Proviant.
- Alle Werte stehen in `data/survival/survival.json`, Startvorräte in
  `data/classes/progression.json` (`party`).

## Fackeln und Dunkelheit

| Regel | Wert |
|---|---|
| Brenndauer | 240 Schritte (8 Spielstunden), je Kampfrunde 1 Schritt |
| Licht | +1,5 Felder; in den letzten 24 Schritten nur noch +0,7 und eine Warnung |
| Dunkel ohne Licht | Sicht 2,9 statt 5 Felder, auch die Karte zeichnet nur noch so weit mit |
| Startvorrat | 4 Fackeln, Nachschub bei Wirtin und Händler (5 Gold), sparsam in Truhen von Wald, Gewölbe und Gruft |

- **Dunkel** ist jede Karte, deren Biom eine Decke hat (Keller, Gewölbe, künftig Gruft).
  Ausnahme je Karte: `meta.dark` = `true`/`false`. Rast-Zonen (`safe_zone`) sind beleuchtet.
- Im Freien brennt eine Fackel nur nachts und wird nie von selbst angezündet. Bei Tag steckt
  sie weg und verbraucht nichts, ebenso in Rast-Zonen.
- Beim Betreten einer dunklen Karte und beim Abbrennen zündet die Gruppe selbst eine Fackel
  aus dem Vorrat an. Wer sie löscht (Taste **L** oder Klick auf die Anzeige), behält den Rest.
- **Lichtzauber** ersetzen die Fackel: Solange einer wirkt, brennt sie nicht ab.
- Die harte Grenze von 5 Feldern bleibt.

## Proviant

| Regel | Wert |
|---|---|
| Mahlzeit | 1 Proviant pro lebendem Mitglied |
| Fällig | bei jeder Rast, sonst nach 18 Spielstunden (540 Schritte) automatisch |
| Hungrig | nach 18 Stunden ohne Essen: nur Warnung und orange Anzeige |
| Ausgehungert | nach 36 Stunden: alle 12 Schritte 1 TP, höchstens bis zur halben TP-Zahl |

Reicht der Vorrat nur für einen Teil, wird geteilt und der Hunger sinkt anteilig.

## Rasten

Taste **R** öffnet ein Fenster in der Mitte: Lagerfeuer vor der aktuellen Umgebung, Risiko,
Proviant und erwartete Erholung. Erst die Bestätigung (Enter oder nochmal R) rastet.

- 8 Stunden Rast mit vollem Proviant: volle TP und MP (wie bisher).
- Zu wenig Proviant: Erholung nur bis zu einer Obergrenze, ohne Essen bis 50 %.
- **Überfall:** ein Wurf pro Rast. Die Gruppe wacht nach 2–6 Stunden auf, hat sich
  anteilig erholt, und ein normaler Kampf aus der Zufallstabelle des Gebiets beginnt.

| Ort | Grundrisiko | Tabelle |
|---|---|---|
| Gasthaus, Lagerfeuerstelle, befriedete Karte (`clear_on_flag`) | 0 % | – |
| Wald | 15 % | `forest_random` |
| Keller | 25 % | `cellar_random` |
| Gewölbe | 35 % | `vault_random` |
| Gruft | 25 % | `crypt_random` (schwächer als das Gewölbe) |

Nacht im Freien ×1,5. Kartengegner in höchstens 4 Feldern (auch hinter Wänden): +25 Prozentpunkte.
Höchstens 60 %. Unbekannte Biome: 25 % mit der Tabelle der Begegnungszone; gibt es
keine, ist es dort sicher. Eigene Werte je Karte unter `rest.maps`.
Das Fenster nennt das Risiko in Worten: sicher, gering, mittel, hoch.

### Sichere Orte

Wunsch des Projektinhabers: Rasten soll nicht frustrieren, und niemand soll die Regel
auswendig kennen müssen, auch nicht nach einer langen Spielpause.

- **Gasthaus:** Bertas Schankraum im alten Keller. Wer bei ihr ein Zimmer nimmt, wird nie
  angegriffen; Rasten mit eigenem Proviant (R) ist dort ebenso sicher.
- **Lagerfeuerstellen:** gut zu verteidigende Winkel, meist eine Nische mit nur einem Zugang.
  Jedes Gebiet hat mindestens zwei, eine davon vor dem schwersten Gegner oder einem Tor.
- Dort gibt es weder Überfälle noch Zufallskämpfe, und umherziehende Gegner bleiben draußen.
- **Der Text sagt es jedes Mal:** beim Vorbeigehen („Feuerschein fällt aus …“), bei jedem
  Betreten, nach dem Laden und im Rast-Fenster, immer mit „… könnt ihr sicher rasten“.
  An unsicheren Stellen nennt das Fenster, wo man sicher rastet.
- Benutzen (Leertaste) am Feuer öffnet das Rast-Fenster. Die Karte färbt sichere Orte grün
  und zeigt Lagerfeuer; beides steht in der Legende.

| Karte | Sichere Orte |
|---|---|
| Wald | Startlager, (11, 6) am Weg zur Ruine, (17, 13) an der Ostwiese |
| Keller | Gasthaus, Vorratsraum des Händlers, (14, 9) in der Fallenflur, (18, 17) am Hebelraum |
| Kanäle | (13, 7) im Gang nach der Eingangshalle, (10, 15) vor dem Gewölbetor |
| Gruft | (8, 14) am Eingang, (10, 6) vor dem Gruftwächter |
| Gewölbe | Eingang, (11, 13) an der Halle, (21, 22) an der Sternenhalle, (16, 9) vor Velmor |

Grafik: `campfire.png` als selbstleuchtendes Billboard mit Lichtschein an Wand und Boden
(`CampfireSprite`, `campfire.gdshader`), auch ohne Fackel bis 5 Felder weit zu sehen.

| Schein verrät die Nische im Gang | Feuerstelle im Gewölbe |
|---|---|
| ![](images/survival_camp_cellar_corridor.png) | ![](images/survival_camp_enter.png) |

| Rast-Fenster an der Feuerstelle | Karte mit sicheren Orten |
|---|---|
| ![](images/survival_camp_rest.png) | ![](images/survival_automap.png) |

## Anzeige und Grafik

Im Balken über der Ansicht (#84), also im Blickfeld:

- **links** Fackel: Symbol, Anzahl, Restbalken. Klick zündet an oder löscht.
- **rechts** Proviant: Symbol, Anzahl, Zustand (satt/hungrig/ausgehungert). Klick öffnet Rasten.

| Bedarf | Datei | Stand |
|---|---|---|
| Symbole 24×24 | `icons/items/torch.png`, `ration.png` | vorhanden |
| Lagerfeuer 96×96, Alpha, Anker unten mittig | `deco/forest/campfire.png` | vorhanden, Flackern im Code |
| Anzünden | `sfx/spell_fire.ogg` | vorhanden, leise |
| Lagerfeuer-Knistern (Loop) | – | offen, Wunsch an die Assets-Session |

## Speicherstände

Eigener Abschnitt `survival`. Fehlt er (Stand vor Paket D), beginnt die Gruppe satt und
bekommt einmalig 4 Fackeln, damit sie im Keller nicht im Dunkeln steht.

## Bilder

Aus dem echten Spielrahmen, erzeugt mit `tools/survival_shots.tscn`.

| Mit Fackel | Ohne Licht |
|---|---|
| ![](images/survival_torch.png) | ![](images/survival_dark.png) |

| Rasten im Keller | Wald bei Nacht mit Fackel |
|---|---|
| ![](images/survival_rest_cellar.png) | ![](images/survival_forest_night.png) |

Tests: `tests/survival/`.
