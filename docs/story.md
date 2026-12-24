# Story & Figuren (Issue #48)

Ton: **düster, mit leichtem Augenzwinkern** (Wizardry-Charme). Die Welt ist
gefährlich, die Leute darin sind schrullig. Niemand hält lange Reden, und der
Bösewicht ist eher eitel als dämonisch. Kein Grimdark-Zynismus, kein Klamauk.

## Rahmenhandlung: „Die gestohlenen Namen“

**Setting.** Die Hagenmark, ein vergessenes Grenzland. Am Rand des
*Düsterforsts* steht das Wirtshaus **„Zum Krummen Krug“**. Darunter liegt ein alter
Keller, und noch tiefer das **Gewölbe** der aufgegebenen Abtei Sankt Ambrosius.
Dort lagerten die Mönche einst das *Namensbuch* der Mark, das Register aller
Geborenen.

**Das Problem.** Seit drei Wochen vergessen die Menschen der Mark ihre
Namen. Zuerst die Kleinigkeiten (die Wirtin weiß nicht mehr, wie ihr Hund heißt),
dann sich selbst. Wer seinen Namen ganz verliert, wird zum *Schemen*: eine
graue Gestalt, die durch den Wald irrt und Reisende anfällt.

**Der Antagonist.** **Magister Velmor, der Kerzenlose**: ein Archivar der
Abtei, der sich vor hundert Jahren weigerte zu sterben, bevor er „das Register
vollendet“ hat. Er tilgt die Namen der Lebenden aus dem Namensbuch und schreibt
sie in sein eigenes Buch, damit er für immer der Einzige ist, an den man sich
erinnert. Er ist eitel, pedantisch, korrigiert gern die Grammatik der Party und
hält sich für den Helden der Geschichte.

**Die Party.** Eine Gruppe glückloser Abenteurer, angelockt von einem Aushang
des Vorstehers (*„Belohnung: 300 Gold. Und ein Name, falls noch übrig.“*).
Sie ist noch nicht betroffen, weil sie fremd ist. Niemand in der Mark kennt ihre
Namen, also kann Velmor sie auch nicht stehlen. Das macht sie zu den Einzigen,
die ins Gewölbe gehen können.

**Das Graue Jahr (Paket B).** Vor hundert Jahren ließ Abt Korvin die Fieberkranken aus
dem Namensbuch streichen, damit der Tod sie nicht findet. Sie starben nicht, sie hörten
auf, jemand zu sein: die ersten Schemen, aus Mitleid gemacht. Velmor führte die Feder,
Selene las die Namen vor. Bruder Moos und Rigo sind selbst Gestrichene und leben deshalb
noch. Diese Namen sind ausgeschabt und kehren auch nach Velmors Ende nicht von allein
zurück. Entwurf und Entscheidungen: [`story-paket-b.md`](story-paket-b.md).

### Ziel pro Biom

| Biom | Karte | Ziel | Wendepunkt |
|---|---|---|---|
| **Stadt** (Hagenbrück) | `town_1` | Den Auftrag annehmen, durch das Waldtor hinaus | Anselm schickt die Gruppe zum Turm im Wald. Zum Pass, ins Moor und zur Südbrücke geht es erst nach einer Warnung; am Pass und im Moor steht etwas viel zu Starkes. Der Südbrücke fehlt die Mitte. Das Westtor bleibt zu. |
| **Wald** (Düsterforst) | `forest_1` | Den Weg zum Krummen Krug finden, erste Schemen, Hinweise sammeln | Der Einsiedler erkennt, dass die Schemen Menschen ohne Namen sind. Der befreite Händler hat gesehen, wie ein „Mann ohne Kerze“ in den Keller des Wirtshauses stieg. |
| **Keller** (Krummer Krug) | `cellar_1` | Durch den verfallenen Keller zur Abtei-Treppe | Der Geist des Braumeisters und die verschüttete Wache verraten, wie man das Siegel des Gewölbes öffnet: mit dem **Gewölbeschlüssel** der Wache und dem **Losungswort**, das der Geist kennt. |
| **Gewölbe** (Abtei) | `vault_1` | Velmor stellen, das Namensbuch zurückgewinnen | Die Chronistin verrät Velmors Schwäche: Er kann nicht ertragen, wenn man ihn bei seinem eigenen, längst vergessenen Namen nennt (**„Wendelin“**). Mit ihm geschwächt, kommt es zum Endkampf. |

**Immer Tag.** In der Mark ist es nie dunkel. Niemand kennt die Nacht, also vermisst sie auch
niemand. Das ändert sich, sobald die Gruppe den ersten Turm öffnet.

**Finale/Outro.** Velmor zerfällt zu Staub und Tintenflecken. Sein eisernes Lineal ist die zweite
Hälfte dessen, was den Turm im Wald öffnet. Es wird Nacht, und die Gruppe geht zurück nach Hagenbrück. Die Namen
fließen ins Namensbuch zurück, und oben im Wirtshaus erinnert sich die Wirtin an
den Namen ihres Hundes (Knurrhahn). Der Vorsteher zahlt, verwechselt aber die
Namen der Party. Ende mit Augenzwinkern.

## Wer spricht? (Textregeln)

Die Geschichte liegt in der Welt, die Gruppe findet sie. Niemand erzählt oder deutet sie.

| Text | Wer spricht | Regel |
|---|---|---|
| Dialog | eine Figur mit Namen | nur, was sie weiß und sagen würde; kein Knoten ohne Sprecher |
| Schild, Brief, Inschrift | wer es geschrieben hat | Zitat in „…“, dazu höchstens, was man sieht |
| Fund im Buch | die Gruppe | Notiz: Material, Maß, Zustand. Keine Deutung |
| Szenentext (Gegner, Orte, unterwegs) | niemand, direkt an die Gruppe | „ihr/euch“, es passiert etwas; siehe unten |
| Log, Türen, Hebel | niemand | nüchtern: „Verschlossen.“, „Kein Licht.“ Nie „ihr/euch/eure“ |

**Fotoprobe** (alles außer Szenentexten)**:** Beschrieben wird nur, was auf einem Foto zu sehen wäre. „Kratzspuren, alle von
links nach rechts“ geht, „ein unheimlicher Ort“ nicht.

**Szenentexte** (`data/flavor/<biom>.json`) erscheinen unten wie ein Schild oder
Dialog: Die Steuerung verschwindet, drei bis vier kurze Zeilen stehen zusammen da.

**Ankunft:** Beim ersten Betreten jeder Karte kommt eine längere Szene in drei Absätzen (`arrive`),
die man weiterklickt: erst Geräusch und Geruch, dann das Bild, dann eine Bewegung. Danach folgt
der Text des Ortes, an dem die Gruppe steht. Nur einmal je Spielstand.

- **Es passiert etwas**, statt dass etwas beschrieben wird: Geräusch, Bewegung, Beben.
- **Erst hören oder riechen, dann sehen.** Die erste Zeile endet meist mit „...“.
- **Die Gruppe wird angesprochen** („ihr“, „euch“), trockener Humor ist erlaubt. Sie erleidet
  dabei nichts, was die Regeln nicht kennen (kein Schaden, kein Verlust).
- **Die Stimme lenkt nicht.** Sie beschreibt nur, was geschieht und was die Gruppe wahrnimmt. Keine
  Ziele, Hinweise, Aufforderungen oder Wegweisung („ihr solltet“, „hier könnt ihr“), und keine
  Entscheidungen oder Gefühle, die der Gruppe in den Mund gelegt werden („ihr beschließt“).
- **Geheimnisse bleiben zu:** Türme, Velmor, Namen und der ewige Tag werden nie erklärt oder gedeutet.
- **Nie eine Zahl der Gegner** nennen, sie steht erst im Kampf fest.

Nicht jedes Mal: ein Ort einmal je Spielstand, eine Gegnerart erst nach 150 Schritten wieder. Im
Log steht der Text am Stück, bei Orten der nüchterne Text der Karte, bei Zufallskämpfen nur dort.

![Lagerfeuer](images/ui_scene_camp.png) ![Gegner erblickt](images/ui_scene_ogre.png)
![Unterwegs](images/ui_scene_walk.png) ![Nachts](images/ui_scene_night.png)

**Klangregel:** Glocken läuten nie zufällig. Hört man eine, bedeutet sie etwas.

`tests/dialog/test_no_narrator.gd` prüft das.

## Anfang und Ende

- **Anfang:** kein Intro. Die Gruppe trägt sich in ein Gästebuch ein (Gruppenerstellung) und
  steht danach in einem Zimmer (`inn_1`, nächster Abschnitt). Die Tür führt auf den Markt von
  Hagenbrück (`town_1`). Dort gibt Anselm den Auftrag `main_names`; erst danach öffnet das
  Waldtor. Der Aushang im Wald (`sign_notice`) bleibt und startet die Quest in alten Spielständen ebenso.
- **Ende:** Nach dem Sieg über Velmor spricht niemand; die Gruppe hat sein Lineal. Damit geht
  der Turm auf, die erste Nacht beginnt, und der Rückweg in die Stadt ist dunkel. Auf dem Markt
  zahlt Anselm (`outro`) und verwechselt die Namen. Berta hat im Krug eine eigene, freiwillige
  Szene; Line kommt darin vor, wenn `cellar_empty_bed` begonnen ist.

![Spielanfang](images/ui_start.png) ![Aushang](images/ui_start_notice.png)

## Der Spielstart: ein Zimmer

Niemand erklärt etwas, aber der nächste Schritt steht auf dem Tisch. Karte `inn_1`, nur im neuen
Spiel (`game/opening_map`); Heimatort für Zauber bleibt der Wald (`game/start_map`).

| Was man findet | Was es sagt |
|---|---|
| Tisch, Zettel | „Das Zimmer ist bezahlt. Der Stab gehört zum Tor im Wald.“ Das ist das Ziel |
| Gästebuch neben der Tür | Die eigenen Namen (`{gruppe}`), alles davor ist ausgeschabt: dieselbe Hand wie bei Velmor |
| Fenster | Mit Decken vernagelt, am Rand hell: Wer hier schläft, muss den Tag aussperren |
| Kreidestriche | Fünf, unter dem ersten steht „Wald“: fünf Türme, einer hat einen Ort |
| Betten | Frisch bezogen, der Staub davor ohne Fußspuren |
| Schwelle im Wald | Hinter der Tür liegt `forest_1`. Zurück bleibt eine Türschwelle im Gras, kein Haus |

Wer das Zimmer bezahlt hat und wohin das Haus verschwunden ist, bleibt offen. Alte Spielstände
laden wie bisher; dort liegt im Startlager zusätzlich die Schwelle.

![Gästebuch](images/ui_inn_creation.png) ![Zimmer](images/ui_inn_start.png)
![Zettel](images/ui_inn_note.png) ![Schwelle](images/ui_inn_threshold.png)

## Der erste Turm

Der erste Turm ist der **Kölner Dom**, mitten im Wald. Der Wegweiser nennt ihn nur „der Dom“. Den
vollen Namen kennt Selene aus dem ältesten Buch der Abtei (Fund `st_dom`); was Köln ist, weiß in der
Mark niemand. Innen steht der Name als Ortsname am Kompass (`name` in `tower_1.json`).

| Schritt | Wo | Was |
|---|---|---|
| Stab | Gepäck ab Spielbeginn | `iron_rod`, eine Elle, ein Ende hohl (`keepsakes` in `data/classes/progression.json`) |
| Tor | `forest_1` (9, 17) | `tower_gate`, ohne Griff; die Fuge daneben misst zwei Ellen |
| Lineal | nach dem Sieg über Velmor | `iron_ruler`, eine Elle, mit Zapfen; Selene kennt seine Herkunft |
| Öffnen | am Tor mit beidem | eine Glocke, Flag `tower_open`, die Uhr springt auf 22:00 |
| Innen | `tower_1` | Tisch mit fünf Stiften (einer versenkt), Scharte, Ritzlinien |
| Rückweg | Wald, Keller | nachts; Wegweiser, Moos, Fährmann, Ulf und Griselda sprechen darüber |

Die Frage `four_pins` („Wofür stehen die vier anderen Stifte?“) bleibt absichtlich ohne Deutung.
Das gilt auch für alte Spielstände: Beim Laden wird es wieder Tag, bis der Turm offen ist.
Das Aussehen: Der Turm ist der Kölner Dom, rußschwarz und verlassen, alle Fenster dunkel. Vom Rand der
Lichtung sieht man beide Turmspitzen, davor ragt er aus dem Bild. Kein Auge, kein Gesicht, kein Zeichen.

![Vom Rand der Lichtung](images/ui_tower_far.png) ![Turm am Tag](images/ui_tower_day.png) ![Erste Nacht](images/ui_tower_night.png)
![Tor](images/ui_tower_gate.png) ![Tor offen](images/ui_tower_open.png)
![Innen](images/ui_tower_inside.png)

## Forscherbuch

Autoload `Research`, Ansicht `scenes/dialog/journal.tscn` (Taste J). Drei Register:

- **Aufgaben** (`Quests`) stehen vorn: je Aufgabe ein Satz, was gerade offen ist (`todo` in
  `data/quests`, folgt Gepäck und Flags). Erledigtes ist durchgestrichen.
- **Funde** entstehen von selbst: Schild gelesen, Ort betreten, Aussage gehört.
- **Fragen** erscheinen, sobald zwei passende Funde da sind. Man legt zwei oder drei Funde
  auf. Haben sie etwas gemeinsam, verbindet sie eine Linie (Zeit, Person, Ort, Zahl,
  Zeichen); sind alle verbunden, kann man eine Deutung wählen. Ob sie stimmt, sagt das
  Buch nicht. Die Welt antwortet: Selene, der Fährmann und Velmor reagieren darauf, und ein
  widersprechender Fund streicht eine falsche Deutung durch.

**Stichwörter:** In Funden und Aufgaben ist unterstrichen, wonach man Figuren fragen kann. Das
Buch nennt keine Liste und sagt nicht, wer es versteht. Quelle sind die `keywords` der Dialoge,
Ausnahmen stehen in `data/keywords.json`.

| Frage | Richtig | Belohnung in der Welt |
|---|---|---|
| `grey_year` Was geschah im Grauen Jahr? | `struck` | Selene erzählt alles, der Fährmann nennt genaue Fundorte (60 XP) |
| `who_strikes` Wer streicht heute die Namen? | `archivist` | Velmor verrät, wo sein Name steht (60 XP) |

Der Hauptweg hängt an keiner Frage. Formate: `data/finds/README.md`,
`data/questions/README.md`.

![Funde](images/ui_journal.png) ![Fragen](images/ui_journal_question.png)

## Figuren

| Figur | Rolle | Ton / Charakter |
|---|---|---|
| **Bruder Moos** | Einsiedler im Wald, ehemaliger Mönch der Abtei | gutmütig, zerstreut, redet mit Pilzen. Weiß mehr über die Abtei, als er zugibt |
| **Der Wegweiser „Pfahl“** | verzauberter, sprechender Wegweiser | gelangweilt, sarkastisch, zeigt grundsätzlich in die falsche Richtung, außer man ist höflich |
| **Gerold Krämer** | gefangener Händler im Käfig der Wegelagerer | geschwätzig, geschäftstüchtig; nach der Befreiung Händler im Keller |
| **Berta Krummkrug** | Wirtin des Krummen Krugs, Händlerin und Herberge | resolut, laut, herzlich; hat den Namen ihres Hundes vergessen und ist darüber empört |
| **Der alte Ulf** | Geist des Braumeisters im Keller | melancholisch und vergesslich (er ist ja tot); kennt das Losungswort, wenn man ihm seinen Ring bringt |
| **Hauptmann Rigo** | verschüttete Wache der Abtei, unter Trümmern eingeklemmt | pflichtbewusst, trocken, schlechte Witze; besitzt den Gewölbeschlüssel |
| **Archivarin Selene** | Geist der letzten Chronistin der Abtei | würdevoll, präzise, bitter gegenüber Velmor; kennt seinen wahren Namen |
| **Magister Velmor, der Kerzenlose** | Endboss im Gewölbe | eitel, pedantisch, korrigiert Grammatik; hält sich für den Helden |
| **Der Fährmann** | setzt am Fluss im Wald die Toten über, wenn er ihren Namen kennt | müde, höflich, trocken; weder böse noch der Tod |
| **Line** | Bertas vergessene Tochter (nur Texte) | hat Angst im Dunkeln |
| **Vorsteher Anselm** | Auftraggeber auf dem Markt, zahlt am Ende | wohlmeinend, vergesslich |
| **Torwache Ott** | steht am Waldtor | wortkarg, schläft im Stehen |
| **Wenzel** | steht am Westtor. Warum es zu ist? „Weil es zu ist.“ | zufrieden mit dieser Antwort |
| **Fuhrfrau Hanne** | am Nordtor, ihr Wagen ist zerbeult; warnt vor den Trollen, verkauft Fackeln und Proviant | trocken, handfest |
| **Torfstecher Matthes** | am Moortor; warnt vor dem Moor | leise, noch nicht ganz zurück |

## NPC-Liste (stabile IDs, für den Levels-Bereich)

Der **Levels-Bereich** platziert diese NPCs auf den Karten als Entity vom Typ
`npc`, mit `props.dialog` = Dialog-ID und `props.sprite` (Platzhalter bis Grafik
liefert). NPCs sollten `"blocks": true` haben. Die Entity-ID **muss** der NPC-ID
entsprechen, weil Dialog-Effekte (z. B. „Gefangener verlässt den Käfig“) die
Entity über diese ID ansprechen.

```json
{"id": "npc_forest_hermit", "type": "npc", "x": 0, "y": 0, "facing": "S",
 "props": {"dialog": "forest_hermit", "sprite": "res://assets/gfx/npc/hermit.png", "blocks": true}}
```

| NPC-ID (= Entity-ID) | Karte | Figur | Dialog-ID (`props.dialog`) | Sprite (`props.sprite`) | Platzierung / Hinweis |
|---|---|---|---|---|---|
| `npc_town_mayor` | `town_1` | Anselm | `town_mayor` | `npc/mayor.png` | Markt, Mitte |
| `npc_town_guard` | `town_1` | Ott | `town_guard` | `npc/gate_guard.png` | Waldtor (Osten) |
| `npc_town_warden` | `town_1` | Wenzel | `town_warden` | `npc/gate_warden.png` | Westtor |
| `npc_town_carter` | `town_1` | Hanne | `town_carter` | `npc/carter.png` | Nordtor; Laden `carter` |
| `npc_town_peat` | `town_1` | Matthes | `town_peat` | `npc/peat_cutter.png` | Moortor |
| `npc_forest_signpost` | `forest_1` | Wegweiser „Pfahl“ | `forest_signpost` | `npc/signpost.png` | nahe Start, an einer Weggabelung |
| `npc_forest_hermit` | `forest_1` | Bruder Moos | `forest_hermit` | `npc/hermit.png` | Lichtung/Hütte, abseits des Hauptwegs |
| `npc_forest_prisoner` | `forest_1` | Gerold Krämer (im Käfig) | `forest_prisoner` | `npc/merchant.png` | Lager der Wegelagerer; in der Nähe eine Begegnung (`forest_bandits`), deren Anführer den `cage_key` fallen lässt |
| `npc_ferryman` | `forest_1` | Der Fährmann | `forest_ferryman` | `npc/ferryman.png` | Westufer der Spinnenwiese; verschwindet mit `ferryman_gone` |
| `npc_cellar_innkeeper` | `cellar_1` | Berta Krummkrug | `cellar_innkeeper` | `npc/innkeeper.png` | nahe Start/Treppe von oben (Schankraum-Keller) |
| `npc_cellar_merchant` | `cellar_1` | Gerold Krämer (befreit) | `cellar_merchant` | `npc/merchant.png` | erscheint, sobald Flag `prisoner_freed` gesetzt ist (siehe unten) |
| `npc_cellar_ghost` | `cellar_1` | Der alte Ulf | `cellar_ghost` | `npc/ghost.png` | altes Braugewölbe, hinterer Teil; `ulf_ring` irgendwo im Keller (Truhe/Fass) |
| `npc_cellar_guard` | `cellar_1` | Hauptmann Rigo | `cellar_guard` | `npc/guard.png` | eingestürzter Gang vor der Treppe ins Gewölbe |
| `npc_vault_chronicler` | `vault_1` | Archivarin Selene | `vault_chronicler` | `npc/chronicler.png` | Skriptorium, vor der Boss-Halle |
| `npc_vault_boss` | `vault_1` | Magister Velmor | `vault_boss` | `npc/velmor.png` | Boss-Halle; Dialog startet den Endkampf (Begegnung `vault_boss`) |

Sprite-Pfade relativ zu `res://assets/gfx/` (Manifest des Grafik-Bereichs,
`docs/assets.md`). `hermit`, `merchant`, `innkeeper` und `guard` stehen dort
schon; `signpost`, `ghost`, `chronicler` und `velmor` sind neu (siehe unten).
Fehlt ein Sprite, sollte Levels vorerst ein vorhandenes Platzhalter-Billboard nehmen.

**Bedingte NPCs:** Ein NPC mit `props.requires_flag: "<flag>"` ist nur
ansprechbar, wenn das Flag gesetzt ist; mit `props.hidden_flag: "<flag>"` ist er
verschwunden, sobald das Flag gesetzt ist. Der Dialog-Autoload entfernt bzw.
ignoriert solche NPCs selbst; Levels muss nur die Props setzen:

- `npc_forest_prisoner`: `"hidden_flag": "prisoner_freed"`
- `npc_forest_hermit`: `"hidden_flag": "hermit_gone"`
- `npc_ferryman`: `"hidden_flag": "ferryman_gone"`
- `npc_cellar_merchant`: `"requires_flag": "prisoner_freed"`
- `npc_vault_boss`: `"hidden_flag": "velmor_defeated"`

### Weitere Dialog-IDs (ohne NPC)

| Dialog-ID | Auslöser |
|---|---|
| `outro` | startet bei Anselm (`town_mayor`), sobald der Turm offen ist |
| `note_*` | Notiz am Boden: `trigger` mit `dialog` und `sprite`. Der Dialog gibt das gleichnamige Item und entfernt die Entity (Notiz-ID = Dialog-ID = Item-ID) |
| `demo` | Testdialog für `scenes/dialog/dialog_box.tscn` (eigenständig lauffähig) |

## Quests (IDs)

| Quest-ID | Typ | Gegeben von | Ziel | Belohnung |
|---|---|---|---|---|
| `main_names` | Hauptquest | Anselm (`town_mayor`) oder Aushang `sign_notice` (`forest_1`) | „Der Turm im Wald“: hineingehen und Anselm sagen, was dort vor sich geht | 300 Gold (Outro) |
| `forest_herbs` | Nebenquest | Bruder Moos | 3× Nebelkraut (`fog_herb`) sammeln | Heiltränke, Hinweis zur Abtei |
| `forest_prisoner` | Nebenquest | Gerold Krämer | Käfigschlüssel (`cage_key`) besorgen und ihn befreien | Händler im Keller, Rabatt |
| `cellar_ghost` | Nebenquest | Der alte Ulf | Ulfs Siegelring (`ulf_ring`) im Keller finden | Losungswort „Hopfenseele“ |
| `cellar_guard` | Nebenquest | Hauptmann Rigo | Rigo befreien (Brecheisen `crowbar` **oder** Krieger in der Party) | Gewölbeschlüssel (`vault_key`) |
| `forest_ferryman` | Nebenquest | Der Fährmann | Namen von Jorun, Hemmo und Oda finden und rufen (Antwort oder Stichwort) | Schriftrolle der Rückkehr, `traverse_water` |
| `hermit_name` | Nebenquest | Bruder Moos (nach `forest_herbs`) | Novizenliste (`note_novices`) finden; Wahrheit sagen oder lügen | XP; Wahrheit: 3 Heiltränke, Moos geht. Lüge: er heilt weiter |
| `cellar_empty_bed` | Nebenquest | Berta | Lines Holzschild (`note_line`) finden; gleich sagen oder bis nach dem Finale schweigen | Ring (`ring_vigor`), XP |

### Notizen und Inschriften

| ID | Karte (Feld) | Inhalt |
|---|---|---|
| `note_jorun` | `forest_1` (3, 2) | Brief einer Mutter an den Abt, im Räuberlager |
| `note_hemmo` | `cellar_1` (5, 17) | Braubuch: Lehrling Hemmo, im Braugewölbe |
| `note_oda` | `cellar_2` (18, 14) | Oda schreibt gegen das Vergessen an |
| `note_line` | `cellar_2` (4, 15) | Holzschild „LINE“, bei den Kultisten |
| `note_abbot` | `vault_1` (5, 1) | Erlass des Abtes; schaltet eine Frage an Velmor frei |
| `note_novices` | `vault_1` (5, 20) | Novizenliste: Moos hieß Aurel Lindgrund |

Inschriften (`sign`): `sign_notice`, `stone_border`, `stone_flood`, `stone_well` (Wald), `sign_mugs`,
`sign_heights`, `sign_tally` (Keller), `sign_cult` (Kanäle), `sign_struck`,
`sign_wendelin` (Gewölbe).

![Fährmann am Ufer](images/ferryman_shore.png) ![Dialog mit dem Fährmann](images/dialog_ferryman.png)

## Umsetzung (#49)

Alle Dialoge liegen als Daten in `data/dialogs/`, die Quests in `data/quests/`,
die Händler in `data/dialogs/shops/` (`innkeeper`, `merchant` mit 20 % Rabatt nach
der Befreiung). Format: `data/dialogs/README.md`. `tests/dialog/test_story_flow.gd`
spielt die Story vom Aushang bis zum Outro durch.

![Dialogfenster](images/dialog_box.png) ![Händler](images/dialog_shop.png)
![Einsiedler](images/dialog_hermit.png) ![Aufgaben](images/ui_journal_tasks.png)

### Ablauf der Hauptquest `main_names`

| Stufe | Gesetzt durch |
|---|---|
| 0 | Anselms Auftrag angenommen oder Aushang gelesen |
| 1 | Bruder Moos (nach dem Nebelkraut) oder Gerold („etwas Seltsames gesehen?“) |
| 2 | Berta („Wohin führt der Keller?“) oder Ulf (Ring zurück) |
| 3 | Hauptmann Rigo nach der Befreiung |
| 4 | Selene verrät Velmors wahren Namen |
| 5 | Sieg über Velmor, Lineal erhalten |
| 6 | Turm geöffnet |
| erledigt | Outro bei Anselm in der Stadt (300 Gold, 500 XP) |

Stufen gehen nur vorwärts, deshalb dürfen Hinweise in beliebiger Reihenfolge kommen.

## Abhängigkeiten zu anderen Bereichen (IDs)

- **Items** (Klassen & Party, `data/items/`): `fog_herb`, `cage_key`, `ulf_ring`,
  `crowbar`, `vault_key`, `healing_potion`, `mana_potion`, `torch`, `rations`,
  `names_book` (Questgegenstand). Fundorte platziert Levels (Truhen/Loot).
- **Begegnungen** (Kampf, `data/encounters/`): `vault_boss` (Velmor + 2 Tintenschemen),
  `forest_bandits` (Wegelagerer am Käfig, Loot `cage_key`).
- **Flags**, die Levels nutzen kann (z. B. für Türen/Siegel):
  `vault_seal_password` (Losungswort bekannt), `vault_key_obtained`,
  `vault_gate_open` (Losungswort am Tor in `cellar_2` gesagt, Dialog `vault_gate`),
  `velmor_defeated`, `prisoner_freed`, `guard_freed`.
- **Portraits** (Grafik, 32×32 laut Manifest; die Dialog-UI skaliert ganzzahlig):
  `res://assets/gfx/portraits/npc_<rolle>.png` mit den Rollen `hermit`, `merchant`,
  `innkeeper`, `guard` (schon im Manifest) und neu `signpost`, `ghost`,
  `chronicler`, `velmor`, `mayor`. Fehlt eine Datei, erzeugt die Dialog-UI einen
  Platzhalter (Silhouette).
- **NPC-Billboards** (Grafik, 64×64): neu `npc/signpost.png`, `npc/ghost.png`,
  `npc/chronicler.png`, `npc/velmor.png` (Boss evtl. 128×128 als Monster-Sprite, Kampf).
- **Kampf**: Hat der Spieler Velmor mit seinem wahren Namen angesprochen, ist das
  Flag `velmor_weakened` gesetzt. Der Kampf-Bereich kann es auswerten, z. B. mit
  weniger HP oder einer schwächeren Verteidigung für Velmor. Nach dem Sieg
  (`Events.combat_ended`, `result: "victory"`, `entity_id: "npc_vault_boss"`)
  setzt Dialog `velmor_defeated` und gibt `names_book` und `iron_ruler`.
