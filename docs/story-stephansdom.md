# Story-Konzept: Der erste Turm (bisher: Der letzte Turm)

Status: **Konzept zur Entscheidung**, noch nichts davon ist im Spiel. Nach Freigabe ersetzt es die
Rahmenhandlung in [`story.md`](story.md); Figuren und Texte aus
[`story-paket-b.md`](story-paket-b.md) bleiben größtenteils erhalten.

> **Spoiler.** Dieses Dokument verrät die ganze Geschichte, und das Repo ist öffentlich.

Vorgaben des Projektinhabers: Fortsetzung eines Idle-Spiels · fünf magische Türme · eine kleine
Expedition will in den letzten, den Stephansdom · Start in einer Stadt, dann durchs Land · die Gruppe
trägt den Gegenstand, der den Turm öffnet · kein Erzähler, der Spieler erarbeitet sich alles selbst ·
sehr mysteriöser Anfang · Gruppe frei zusammenstellbar.

**Zeichen im Text:** **[V1]** bis **[V6]** hängen vom Vorgängerspiel ab, das hier nicht bekannt ist
(Liste in Abschnitt 7). Was dort steht, ist Platzhalter, kein Fakt. Ortsnamen sind Arbeitstitel.

## Neue Richtung (2026-12-23), geht allem Folgenden vor

Entscheidung des Projektinhabers: Der Crawler endet am **ersten** Turm. Die Gruppe öffnet ihn.
Der Stephansdom und die übrigen Türme bleiben für spätere Geschichten offen. Der Rest dieses
Dokuments stammt aus der Zeit davor und wird nach den offenen Antworten umgeschrieben.

| Abschnitt | Folge |
|---|---|
| 1 Welt | „Der letzte Turm hält das Ende zurück“ entfällt als Lösung. Was die Türme tun, bleibt im Spiel eine offene Frage |
| 1 Gegenstand | Der Stab bleibt Fundstück, Maß und Schlüssel. Stufe 4 (Klöppel) gehört zum Dom und entfällt vorerst |
| 1 Wer die Expedition ist | „Sie war schon einmal im Turm“ passt nicht mehr zu einem Turm, der zum ersten Mal aufgeht; entfällt |
| 2 Archäologie, Forscherbuch | bleibt unverändert |
| 3 Spielstart | bleibt, ohne die verklebte Seite mit den eigenen Namen |
| 4 Reise | Stadt → Wald (Turm, verschlossen) → Keller → Kanäle → Gewölbe → zurück in den Wald → **erster Turm**. `plain_1`, `city_1`, `dom_1` bis `dom_3` entfallen |
| 6 Etappen | 5 und 6 werden zu einer: Turm und Rückweg. Das Spiel wird deutlich kleiner |

**Vorschlag für den Schluss.** Der Turm ist keine weitere lange Karte, sondern ein kurzer, stiller Ort, den man
nach Velmor betritt. Der Spieler setzt den Stab selbst ein, ohne Rückfrage und ohne Text. Danach geht er zu Fuß durch
bekannte Karten zurück, die sich verändert haben. Was sich ändert, liest er an Orten und Figuren ab. Im
Forscherbuch bleibt eine letzte Frage ohne Deutung stehen: der Anschluss an die übrigen Türme.

**Ort (entschieden): Der erste Turm steht im Wald.** Vorschläge, was daraus folgt:

- Man kommt früh an ihm vorbei und kann nichts tun. Das Tor ist zu, daneben eine Fuge. Er wird zum ersten
  großen Fund im Buch und zum Ziel, ohne dass es jemand ausspricht.
- Damit er nicht sofort aufgeht, fehlt etwas, das erst im Gewölbe liegt. Was das ist, ist offen.
- Nach Velmor führt der Weg zurück durch bekannte Karten. Der Wald ist Anfang und Schluss.
- Auf `forest_1` (24×24, Größe bleibt wegen alter Spielstände) stehen nur Fuß und Tor. Innen ist er eine
  eigene kleine Karte.
- Grafik: Turmfuß mit Tor als großes Bild im Wald, dazu Innenwände. Von Weitem ist er nach der geltenden
  Sichtregel nicht zu sehen; eine Ausnahme bräuchte eine eigene Entscheidung.

**Tageszeit (entschieden): Bis der erste Turm offen ist, ist immer Tag.** Erst danach wird es Nacht, zum
ersten Mal. Vorschläge, was daraus folgt (noch nicht gebaut):

- Die Uhr läuft weiter, das Licht draußen bleibt hell. Niemand kommentiert es. Dass es nie dunkel wird, ist
  ein Rätsel, das der Spieler selbst bemerkt.
- Nach dem Öffnen gelten die Phasen aus `data/world/time.json` wie heute.
- Innenräume und Karten unter der Erde bleiben dunkel, Fackeln behalten dort ihren Zweck. Draußen braucht man
  sie erst nach dem Öffnen.
- Dialogzeilen mit „nachts“, „jede Nacht“ oder „seit Neumond“ passen vorher nicht und werden umgeschrieben.
  Alles, was an der Tageszeit hängt (Musik, Klänge, Begegnungen), wird vor dem Bau durchgesehen.
- **Alte Spielstände behalten Tag und Nacht**, nur neue Spiele beginnen im Dauertag. Dafür merkt sich der
  Spielstand, ob die Nacht schon freigegeben ist; fehlt die Angabe, gilt sie als freigegeben.
- Grafik: für den Dauertag nichts Neues. Der Übergang wechselt ohne Animation.

**Schluss (entschieden): mit Rückweg.** Das Spiel endet nicht im Turm. Die Gruppe geht danach zu Fuß durch
bekannte Karten zurück, die jetzt zum ersten Mal dunkel sind.

**Offen:** Name des ersten Turms. Hier wird bewusst keiner erfunden.

## Kurzfassung

- **Die Wahrheit:** Der letzte Turm hält das *Ende* zurück. Seit hundert Jahren wird im Land niemand
  mehr begraben, weil nichts mehr zu Ende geht. Menschen verblassen stattdessen.
- **Der Gegenstand:** ein Eisenstab, den niemand erklärt. Er ist nacheinander Werkzeug, Maß, Schlüssel und
  zuletzt der **Klöppel** der Glocke, die seit hundert Jahren schweigt.
- **Die Wendung:** Die Expedition öffnet den Turm nicht zum ersten Mal. Sie hat ihn damals verschlossen.
- **Das Spielen:** Fundstücke sammeln, den Stab anlegen, im **Forscherbuch** Funde zu Deutungen
  verbinden. Die Welt bestätigt oder widerlegt, kein Text löst auf.
- **Das Vorhandene:** Wald, Keller, Kanäle, Gewölbe und Gruft bleiben als erste Hälfte der Reise.
  Velmor wird vom Endgegner zum Gegner in der Mitte.

---

## 1. Welt und verborgene Wahrheit

Nur für uns. Im Spiel sagt das niemand am Stück.

### Was geschah

1. **Fünf Türme** wurden gebaut, um den Menschen je eine Last abzunehmen. Einmal in Gang gesetzt, arbeiten
   sie allein weiter, ob jemand da ist oder nicht. Jeder nimmt mit der Last auch ihr Gegenstück.
   Welche Lasten die ersten vier trugen: **[V1]**.
2. **Der fünfte** ist der Stephansdom. Seine Glocke läutete jedem Menschen einmal: am Ende. Wer sie hörte,
   durfte gehen.
3. **Das Graue Jahr**, vor hundert Jahren. Das Fieber kam. Abt Korvin ließ zuerst die Namen der Kranken
   aus dem Namensbuch streichen, damit das Läuten sie nicht findet. Hundertzwölf an einem Abend.
4. Das reichte nicht. Also schickte er eine **kleine Expedition** in den Turm. Sie nahm den Klöppel aus der
   Glocke, verschloss das Tor und ging. Seitdem läutet nichts mehr.
5. **Die Folge:** Niemand stirbt zu Ende. Wer alt oder krank wird, verblasst, wird vergessen und geht
   „in den Wald“. Das sind die Schemen. Neue Gräber gibt es nicht.
6. **Die anderen vier Türme** stehen still. Wer das bewirkt hat und wie, gehört dem Vorgänger: **[V2]**.
   Darum ist dieser der letzte: der einzige, der noch wirkt, und der einzige, in den niemand hineinkam,
   weil der Schlüssel fort war.
7. **Heute.** Der Stab ist wieder unterwegs, und die Türme spüren das. Seit dem letzten Neumond streicht
   Velmor deshalb auch die Gesunden: Läutet die Glocke wieder, soll sie keinen finden. Er hat Angst und
   hält es für Fürsorge.

### Wer die Expedition ist

Es sind dieselben Leute wie damals. Auch sie konnten nicht enden, auch sie sind verblasst, bis sie nicht
mehr wussten, was sie bei sich tragen. **Das Spiel behauptet das nie.** Es legt nur Belege aus, die zum
Schluss führen, vor allem die selbst gewählten Namen der Gruppe an Stellen, an denen sie nicht stehen
dürften (Abschnitt 3).

Warum das passt: Die Wahrheit betrifft den Spieler selbst, der Gruppenaufbau bekommt eine Bedeutung, und
die alten Texte bekommen einen doppelten Boden. Der Fährmann sagt schon heute: „Ihr seid zu früh. Oder
ihr habt euch verlaufen.“

*Falls das Vorgängerspiel die Expedition schon festlegt **[V3]** oder die Wendung nicht gefällt:* Dann waren
es Vorgänger, und die Gruppe findet deren Lager, Handschrift und Ausrüstung. Alles andere bleibt gleich.

### Der Gegenstand

Ein Eisenstab, gut unterarmlang, an einem Ende rund und blank. Er steckt in einem Tuch mit
Zickzackborte. Er ist nicht verkäuflich und nicht ablegbar.

| Stufe | Was der Spieler glaubt | Woran er es merkt |
|---|---|---|
| 1 | Ein Stück Eisen | Er liegt auf dem Tisch, als das Spiel beginnt |
| 2 | Ein **Maß** | Türen, Stufen und Grabplatten sind genau ein, zwei oder drei Stäbe lang |
| 3 | Ein **Schlüssel** | An alten Bauten gibt es Fugen, in die er passt. Etwas antwortet |
| 4 | Der **Klöppel** | Bild einer Glocke ohne Inneres; das runde Ende ist vom Schlagen blank, nicht vom Greifen |

Der reale Dom liefert den Anker: Neben dem Hauptportal, dem Riesentor, sind bis heute eiserne Wiener
Ellen eingelassen, alte Tuchmaße. Im Spiel ist dort eine Stelle leer.
Der Name im Inventar ändert sich mit der Deutung des Spielers, nicht durch einen Hinweistext.

### Warum das zu einem Idle-Spiel passt

Alles läuft weiter, auch wenn niemand hinsieht: Das ist die Regel eines Idle-Spiels und hier die Tragik
der Welt. Auch das heutige Lager arbeitet in Abwesenheit. Vorschlag: Der Offline-Bericht wird zum
**Lagerbuch**. Jemand führt es weiter, in der Handschrift der Gruppe. Ob das Lager und die Rohstoffe an den
Vorgänger anknüpfen, ist offen: **[V4]**.

### Der reale Dom

- Vorbild sind Bauteile, die man wiedererkennt: Riesentor, hoher Südturm, unvollendeter Nordturm,
  Dach aus glasierten Ziegeln im Zickzackmuster, Katakomben, Türmerstube im Südturm.
- Vorschlag: **andere Welt, echtes Bauwerk.** Keine realen Personen, Daten oder Ereignisse. „Wien“ fällt nicht, der
  Name des Doms taucht erst spät und nur bruchstückhaft auf („S · STEPH · · ·“).
- Der Dom ist eine genutzte Kirche: kein Spott über Glauben, keine Kämpfe am Altar.
- Alle Bilder entstehen neu, keine Fotos als Vorlage ohne passende Lizenz. Maße und Details
  (Ellenlängen, Stufenzahl) vor dem Bauen an einer Fachquelle prüfen.

---

## 2. Archäologie statt Erzähler

### Wer im Spiel sprechen darf

| Erlaubt | Beispiel |
|---|---|
| Text, der in der Welt steht | „Ablösung verspätet. Rigo.“ |
| Figuren, die nur ihre eigene Ecke kennen und sich irren dürfen | „Gräber? Ich pflanze hier Rüben.“ |
| Sachliche Meldungen ohne Stimmung und ohne „ihr“ | „Verschlossen.“ · „12 Gold“ |
| Notiz im Forscherbuch: Material, Maß, Zustand, ein Satz | „Kalkstein. Zwölf Zeilen, alle abgeschlagen.“ |

Verboten: Gefühle vorgeben, Zusammenhänge erklären, Ziele ausrufen, Vergangenes zusammenfassen.
Probe für jeden Text: *Könnte man das fotografieren oder jemand gesagt haben?* Wenn nein, streichen.

### Fundarten

| Fundart | Beispiel | Technisch |
|---|---|---|
| **Inschrift** | Grenzstein mit weggekratztem Wort | gibt es (`sign`) |
| **Schriftstück** | Brief, Braubuch, Liste | gibt es (`note_*`), Text ohne Rahmensatz |
| **Gegenstand** | Münze, die keiner mehr kennt | Item mit Fundbild |
| **Spur am Ort** | Friedhof, dessen jüngster Stein hundert Jahre alt ist | neu: `find`, nur Bild und Notiz |
| **Maß** | Eine Fuge, genau so lang wie der Stab | neu: Aktion „Stab anlegen“ |
| **Bild** | Relief mit fünf Türmen, vier davon ausgeschlagen | neu: Fundbild groß in der Ansicht |
| **NPC-Bruchstück** | „Großvater ist in den Wald gegangen.“ | gibt es (Dialog), neu: landet im Buch |
| **Klang** | Nirgends läutet je eine Glocke | Regel für den Ton, siehe unten |
| **Fehlendes** | Leerer Haken, Uhr ohne Zeiger | wie Spur am Ort |

**Leitmotiv Zickzackband.** Vom ersten Zimmer an taucht dasselbe farbige Muster auf: am Tuch des Stabs, an
einer Schwelle, in einer Gruft, auf einer Scherbe. Am Ende steht man davor, und es ist das Dach des Doms.

**Klangregel.** Bis zum Finale hört man keine Glocke. Heute gibt es zwei: `forest_bell` (Wald) und
`vault_toll` (Gewölbe) in `data/ambient_sounds.json`. Beide müssen raus, sonst ist der wichtigste
Moment des Spiels verschenkt.

### Das Forscherbuch

Es ersetzt das Journal (Taste J, Mitte des Rahmens, 400×250) und ist anfangs leer.

1. **Funde:** Bild, Notiz, Fundort, wörtlicher Text. Einträge entstehen von selbst.
2. **Fragen:** statt Aufgaben. Eine Frage erscheint, sobald zwei Funde nicht zusammenpassen, etwa ein großer
   Friedhof und kein neues Grab: *„Wo sind die Gräber?“*
3. **Karte und Maße:** Skizzen der Orte, Stellen für den Stab.

**So setzt man zusammen:**

1. Der Spieler legt zwei oder drei Funde zu einer Frage. Haben sie etwas gemeinsam (Zeit, Person,
   Zeichen, Maß), verbindet sie ein Strich. Kein Text.
2. Er wählt eine von drei bis vier möglichen **Deutungen**. Das Buch sagt nicht, ob sie stimmt.
3. **Die Welt antwortet.** Eine gute Deutung gibt ein neues Stichwort für Gespräche, macht eine
   Maßstelle erkennbar oder verändert, wie Figuren reagieren. Eine falsche hält, bis ein Fund ihr
   widerspricht; dann ist sie im Buch durchgestrichen, und man darf neu wählen.

Die Dialoge können schon freie Stichworte. Damit ist das Buch der Ort, an dem man sie sich verdient.

**Die fünf großen Fragen** (jede mit mehr Belegen, als man braucht):

| Frage | Belege (Auswahl) | Antwort |
|---|---|---|
| Was ist der Stab? | Fugen, Ellen am Tor, Glockenbild, blankes Ende | Der Klöppel |
| Wo sind die Gräber? | Friedhof, Rübenbeet, „in den Wald gegangen“, `stone_well` | Seit dem Grauen Jahr endet niemand |
| Was geschah im Grauen Jahr? | `note_jorun`, `note_abbot`, `sign_struck`, Selene | Streichen aus Mitleid, dann der Turm |
| Was taten die Türme? | Reliefs, Bruchstücke von vier Bauten **[V1]** | Sie nahmen Lasten ab |
| Wer war vor uns hier? | Gästebuch, Lagerreste, Handschrift, Namen | Wir |

**Niemand bleibt stecken.** Der Hauptweg öffnet sich immer durch Dinge, die man tun kann (Stab anlegen,
Schlüssel, Kampf). Deutungen öffnen Abkürzungen, Gespräche und Schlüsse. Wer nichts deutet, erreicht den Dom,
versteht aber nicht, was er dort tut. In den Optionen gibt es „Offene Spuren auf der Karte zeigen“.

### Was wegfällt oder umgeschrieben wird

Bestand auf `main` (v0.11.0), gezählt: 21 von 169 Dialogtexten spricht der Erzähler, dazu die Texte in den
Karten, den Quests und ein Teil der Meldungen.

| Heute | Umfang | Künftig |
|---|---|---|
| `intro` | 5 Texte | **entfällt**, ersetzt durch Abschnitt 3 |
| `outro` | 4 Erzähler-Texte, 2 Figuren | **entfällt**, ersetzt durch spielbaren Schluss (Abschnitt 4) |
| Notizen `note_*` | 6 | Zitat bleibt, der Rahmensatz („Ein Brief, an den Rändern verkohlt:“) wird zum Fundbild |
| Erzähler in Dialogen | 6 (Fährmann 4, Moos 1, Pfahl 1) | Als Bild oder Geräusch zeigen, sonst streichen |
| Ortstexte `trigger` | 14 | Fast alle streichen; Warnungen werden Geräusch oder Spur |
| Eingangstexte `enter_text` | 5 + Standardtext | Nur noch Ortsname |
| Treppen und Teleporter | 10 | Streichen |
| Rastplätze `safe_zone` | 15 | Kurz und sachlich |
| Schilder `sign` | 22 (ohne Testkarte) | Zitate bleiben, deutende Sätze raus |
| Quests | 8 | Fragen im Forscherbuch; `main_names` ist kein Auftrag mehr |
| „Ihr …“-Meldungen im Code | rund 25 | Sachlich: „Ihr findet 12 Gold.“ → „12 Gold“ |
| Titelbild, Startmeldung | 2 | „Wald · Keller · Gewölbe“ und „Eure Gruppe betritt den Dungeon.“ entfallen |

**Auch Figuren erklären heute zu viel.** Moos, Selene und Rigo lösen die Handlung in wenigen Sätzen auf.
Ihre Stimmen bleiben, das Wissen wird verteilt.

| Heute | Neu |
|---|---|
| Moos: „Schemen. Menschen, die ihren Namen ganz verloren haben.“ | Moos: „Der Große dort hinten? Den grüße ich immer. Er trägt meinen alten Schal.“ |
| Friedhof: „Die Statue hat kein Gesicht mehr, und jemand hat alle Namen abgekratzt.“ | Fundbild. Notiz: „Sandstein. Kratzspuren, alle von links nach rechts.“ |
| Selene: „Die ersten Schemen hat das Mitleid gemacht.“ | Erst nach passender Deutung, sonst: „Ich habe eine klare Stimme, hieß es immer.“ |
| Quest: „Dorthin!“ | Buch: Zeichnung eines Mannes mit Buch, dahinter ein leerer Kerzenhalter |

---

## 3. Der Spielstart

Ziel: etwa zehn Minuten, in denen niemand etwas erklärt und trotzdem immer klar ist, was man tun *kann*.

| # | Was der Spieler sieht und tut | Was es auslöst |
|---|---|---|
| 0 | **Titelbild:** ein Tuch mit Zickzackborte, etwas Langes darunter. „Neues Spiel“ | Kein Untertitel, keine Musik, nur Wind |
| 1 | **Ein aufgeschlagenes Gästebuch.** Die Zeilen sind leer. Hier trägt man die Gruppe ein | Das ist die Gruppenerstellung im neuen Kleid |
| 2 | Tinte trocknet. **Schwarz.** Eisen auf Stein, einmal. Dann steht man im Zimmer | Kein Text |
| 3 | So viele Betten wie Mitglieder. Dicker Staub, aber nicht auf den Betten. Auf dem Tisch das Tuch, darin **der Stab** | Bewegen, Schauen, Nehmen lernen |
| 4 | Das Forscherbuch hat jetzt eine Seite: eine Skizze des Stabs. Keine Notiz, nur Platz dafür | Buch lernen |
| 5 | **Flur.** An der Wand fünf Kreidestriche, vier durchgestrichen. Unten der Wirt: „Bezahlt ist.“ – „Von wem?“ – „Steht im Buch.“ | Erstes NPC-Bruchstück |
| 6 | **Das Gästebuch am Tresen:** oben die eigenen Namen. Darunter klebt eine Seite fest | Merken, noch nicht lösbar |
| 7 | **Marktplatz.** Eine Turmuhr ohne Zeiger. Am Brunnen ein ausgeblichener Aushang: „Mutige gesucht. 300 –“, der Rest fehlt | Alter Aushang aus dem Intro, jetzt als Fund |
| 8 | **Friedhof.** Voll und gepflegt. Alle Steine sind alt. In einer Ecke gräbt jemand: „Gräber? Ich pflanze hier Rüben.“ | Erste Frage erscheint: *„Wo sind die Gräber?“* |
| 9 | **Stadttor, zu.** Neben dem Bogen eine Fuge, oben Zickzack. Der Stab passt | Erste Maßstelle |
| 10 | Staub rieselt. Lange nichts. Dann, sehr weit weg, **ein einziges dumpfes Geräusch**. Keine Glocke | Das stärkste Fragezeichen des Anfangs |
| 11 | Die Torwache öffnet, ohne zu fragen, und nimmt den Helm ab. „Dann seid ihr das also.“ Mehr sagt sie nicht | Der Weg in den Wald ist frei |

**Später zahlt es sich aus:** Wer mit einem Messer aus dem Keller zurückkommt, löst die verklebte Seite.
Dort stehen **dieselben Namen**, in brauner, hundert Jahre alter Tinte. Wer nicht zurückkommt, findet sie im Dom.
Damit das stimmt, merkt sich der Spielstand die Gründungsmitglieder; später Angeworbene fehlen auf der Seite.

**Führung ohne Text:** In Zimmer, Flur und Platz gibt es immer nur einen neuen Schritt. Tastenhinweise bleiben
als neutrale Anzeige erlaubt. Kämpfe gibt es in der Stadt keine, der erste kommt im Wald.

---

## 4. Die Reise

```
 AKT I            AKT II                                  AKT III            AKT IV
 Stadt  ──Tor──>  Wald ──Brunnen──> Keller > Kanäle > Gewölbe ──> Land ──> Alte Stadt ──> STEPHANSDOM
 (neu)            └ Gruft                   Velmor      (neu)     (neu)     Langhaus · Katakomben · Südturm
```

| Ort | Karte | Stufe | Rolle in der neuen Geschichte |
|---|---|---|---|
| **Letztmarkt** (Startstadt) | neu `town_1` | 1 | Alles funktioniert, etwas stimmt nicht. Rückkehrort, Anwerben, Händler |
| **Düsterwald** | `forest_1` | 1–3 | „In den Wald gegangen“ wird wörtlich: Hier sind die Verblassten |
| **Gruft der Totenwache** | `crypt_1` | 2–4 | Die Totenwache hütete den Turm. Maßstelle und Glockenbild; bleibt optional |
| **Krummer Krug, Keller** | `cellar_1` | 3–5 | Menschen, die auf jemanden warten, der nicht endet |
| **Kanäle** | `cellar_2` | 4–6 | Kultisten: Sie wollen verblassen. Die andere Antwort auf dieselbe Welt |
| **Gewölbe der Abtei** | `vault_1` | 6–9 | Archiv des Grauen Jahres. Velmor. Beleg für den Auftrag des Abtes |
| **Das Land** | neu `plain_1` | 8–10 | Leere Höfe, gedeckte Tische, Reste der vier Türme **[V2]**, ein altes Lager mit bekannter Handschrift |
| **Die alte Stadt** | neu `city_1` | 9–11 | Ruinen rund um den Dom. Alle Straßen sind in Stäben vermessen |
| **Stephansdom** | neu `dom_1` bis `dom_3` | 10–14 | Riesentor und Langhaus, Katakomben, Südturm mit Türmerstube und Glocke |

Übergänge: Der Wald beginnt künftig am Stadttor statt am Lagerplatz (Kartengröße bleibt, sonst brechen alte
Spielstände). Hinter Velmor führt ein zweiter Ausgang der Abtei ins Land. Der Fluss des Fährmanns trennt
beide Hälften.

### Was aus dem Vorhandenen wird

| Vorhanden | Entscheidung | Änderung |
|---|---|---|
| **Namensbuch** | bleibt, wird Teil des Ganzen | Es war das Verzeichnis, nach dem die Glocke rief |
| **Velmor** | bleibt, Gegner der Mitte | Hat Angst vor dem Läuten. „Wendelin“ findet man selbst heraus, Selene verrät es nicht mehr direkt |
| **Fährmann** | bleibt, wird wichtiger | Er wartet auf das Läuten. Erkennt die Gruppe, sagt es aber nicht |
| **Moos, Rigo** | bleiben | Belege dafür, dass niemand endet |
| **Ulf** | bleibt | Vor zwanzig Jahren ertrunken und doch noch da: derselbe Beleg |
| **Berta und Line** | bleiben | Emotionaler Kern der ersten Hälfte. Knurrhahn auch |
| **Selene** | bleibt | Ihr Geständnis wird zum Fund, den man ihr vorlegt |
| **Anselm** | zieht nach Letztmarkt | Kennt keinen Auftrag. Der Aushang trägt seine Unterschrift, aber er war es nicht |
| **Pfahl, Gerold, Rätsel, Kämpfe** | bleiben | Nur Texte anpassen |
| **Nebenquests** | bleiben als Fragen | Ziele unverändert, Aufträge werden Bitten |
| **300 Gold vom Dorfvorsteher** | entfällt | Belohnung wandert in Velmors Halle |

### Der Schluss, ohne Erzähler

In der Glockenstube hängt eine Glocke ohne Klöppel. Der Spieler hat den Stab in der Hand. Kein Menü fragt.

- **Einhängen.** Zum ersten Mal läutet es. Der Rückweg ist frei begehbar und still: Der Fährmann ist fort,
  Rigos Platz ist leer, auf dem Friedhof ist frische Erde. Am Tresen liegt das Gästebuch, und die Tinte
  der eigenen Namen ist trocken.
- **Wieder gehen und abschließen.** Alles bleibt, wie es war. Berta deckt ein Bett mehr.
- **Mit Namensbuch einhängen** (nur mit passenden Deutungen): Die Gestrichenen stehen wieder darin. Sie werden
  gerufen, beim Namen, einer nach dem anderen.

Keiner der Schlüsse wird bewertet. Ob danach etwas weiterläuft, hängt am Idle-Teil: **[V5]**.

---

## 5. Die Gruppe als Expedition

| Heute vorhanden | Fehlt |
|---|---|
| 1 bis 6 Mitglieder, Vorder- und Hinterreihe (max. 3 vorne) | Mitglieder **nach dem Start** anwerben oder zurücklassen |
| Generator: Name, 4 Völker, 4 Klassen, Porträt, Attribute | Eine **Reserve**, die in der Stadt wartet |
| Drei fertige Gruppen zum Schnellstart | Aufgaben, die nur eine Expedition kennt |
| Startgold, Proviant, Fackeln fest vorgegeben | Eigene Wahl der **Ausrüstung** |
| `Party.add_member()` und `remove_member()` im Code | Oberfläche dafür |

**Vorschlag:**

1. **Frei erstellen wie heute**, im Gästebuch. Die Schnellstart-Gruppen bleiben.
2. **Ein Fach pro Mitglied**, zusätzlich zur Klasse. Es gibt bei passenden Funden *eine Beobachtung mehr*,
   nie die Lösung:

   | Fach | Sieht zusätzlich |
   |---|---|
   | Schriftkunde | Alter der Tinte, Handschrift, Getilgtes |
   | Baukunde | Maße, spätere Umbauten, hohle Wände |
   | Naturkunde | Wie lange etwas liegt, was hier wächst und was nicht |
   | Menschenkunde | Wenn jemand ausweicht |
   | Handwerk | Wozu ein Gegenstand gut war, Gebrauchsspuren |
   | Zeichnen | Bessere Skizzen: Details auf dem Fundbild werden sichtbar |

   Bei sechs Fächern und vier empfohlenen Mitgliedern sieht jede Gruppe andere Einzelheiten.
3. **Schwarzes Brett im Gasthaus:** anwerben, austauschen, zurücklassen. Vier bis sechs vorbereitete Leute mit
   je einem eigenen Grund mitzugehen, dazu frei erstellte. Mindestens ein Gründungsmitglied bleibt dabei.
4. **Packliste vor dem Tor:** ein kleines Budget für Fackeln, Proviant, Seil, Werkzeug, Papier.
5. **Lagerfeuer:** Beim Rasten sagt ab und zu jemand einen Satz über einen Fund. Eine Meinung, keine Auflösung.

---

## 6. Umsetzung in Etappen

Jede Etappe ist für sich spielbar und wird mit Screenshots aus dem echten Renderer belegt.

| Etappe | Inhalt | Fertig, wenn |
|---|---|---|
| **0 Entscheiden** | Fragen unten, Material zum Vorgänger | [V1] bis [V6] beantwortet oder bewusst offen |
| **1 Stille** | Erzähler raus: Texte aus Abschnitt 2, Glockengeräusche raus, Schreibregeln in `story.md` | Kein Erzähler-Text mehr, ein Test sichert das ab |
| **2 Forscherbuch** | `data/finds/`, `data/questions/`, Aktion „Stab anlegen“, Buch statt Journal, vorhandene Notizen und Schilder als Funde | Die Frage „Graues Jahr“ ist im heutigen Spiel lösbar |
| **3 Der Anfang** | `town_1`, Gästebuch, Fächer, Packliste, Anbindung an den Wald | Abschnitt 3 ist komplett spielbar |
| **4 Akt I und II** | Figurentexte neu verteilen, Velmor als Mitte, zweiter Ausgang, Anwerben | Von der Stadt bis hinter Velmor ohne Bruch |
| **5 Das Land** | `plain_1`, Reste der vier Türme, altes Lager | Der Dom ist erreichbar |
| **6 Der Dom** | `city_1`, `dom_1` bis `dom_3`, Schlüsse, begehbarer Epilog | Spiel durchspielbar |

**Empfehlung:** Nach Etappe 3 anhalten und testen. Dann zeigt sich an zehn Minuten Spiel, ob Rätselhaftigkeit
und Buch tragen, bevor Land und Dom gebaut werden.

**Alte Spielstände:** Wer mitten in `main_names` steckt, kann die neue Geschichte nicht sinnvoll fortsetzen.
Vorschlag: Mit Etappe 4 beginnt die Geschichte neu, die Gruppe wird übernommen.

**Technik:** Neue Entity-Art `find` und Datenordner sind additiv. Quests bleiben als Unterbau für
Zustände. Zu ändern sind `docs/interfaces.md`, `docs/map-format.md` und der Startablauf in `main.gd`.

### Grafik

Größen nach [`style-guide.md`](style-guide.md), gemalter düsterer Stil. Billboards und Wand-Sprites mit
hartem Alpha, Anker unten mittig; Texturen kachelbar und ohne Alpha.

| Etappe | Bedarf | Maße |
|---|---|---|
| 1 | Neues Titelbild (Tuch und Stab) | 640×360 |
| 2 | **Fundbilder** `assets/gfx/finds/<id>.png`, etwa 15 zum Start | 160×120, ohne Alpha (neu, im Buch zu prüfen) |
| 2 | Stab-Icon, Buchseiten-Hintergrund, Strich zwischen Funden | 24×24 · 400×250 · UI |
| 2 | Maßstelle: Fuge in der Wand, leer und mit Stab | 96×96, Wand-Sprite |
| 3 | Biom `town`: Fassaden, Pflaster, Tür, Tor; innen Putz, Dielen, Decke | Wände 128×128 |
| 3 | Bett, Tisch, Tresen, Brunnen, Grabsteine, Uhr ohne Zeiger | 96×96 |
| 3 | Wirt, Totengräber, Torwache, je mit Porträt | 96×96 · 64×64 |
| 5 | Biom `plain`: Felder, Zäune, kahle Bäume, Hofruinen, Panorama | wie Wald (ADR 0002) |
| 6 | Biom `dom`: Quader, Bündelpfeiler, Maßwerk, Glasfenster, Boden, Zickzackdach | Wände 128×128 |
| 6 | Riesentor, Glocke, neue Gegner | eigenes Großbild, sonst 96×96 bis 160×160 |

Drei Punkte vorab klären:

1. **Höhe.** Wände sind heute genau ein Feld hoch. Ein Kirchenschiff braucht mehr. Vor Etappe 6 ein
   Versuch im Renderer: höhere Wände, oder keine Decke und nach oben Dunkelheit mit Pfeilern.
2. **Den Turm von Weitem sehen.** Das Panorama darf laut Stil-Guide kein erreichbares Motiv zeigen, und die Sicht
   endet nach fünf Feldern. Vorschlag ohne Regelbruch: **Aussichtspunkte**, an denen ein ganzes
   Bild (400×218) erscheint. Der Turm ist jedes Mal näher.
3. **Herkunft der Bilder.** Neue KI-Grafik über ElevenLabs kostet Guthaben und braucht einen Auftrag. Ohne Auftrag:
   CC0/CC-BY und Umfärbungen.

---

## 7. Offen: das Vorgängerspiel

| | Frage | Betrifft |
|---|---|---|
| **V1** | Wie heißen die fünf Türme, wo stehen sie, was tun sie? | Kapitel 1, vierte große Frage |
| **V2** | Was geschah mit den ersten vier? Wer hat sie bezwungen, betrieben oder abgeschaltet? | „Warum der letzte“, das Land |
| **V3** | Wer war der Spieler im Vorgänger? Gibt es Figuren, die wiederkehren müssen? | Wer die Expedition ist |
| **V4** | Welche Rohstoffe, Begriffe und Bilder kennt man von dort? | Lager, Idle-Teil, Wiedererkennen |
| **V5** | Wie endete es? Kam der Stephansdom schon vor, und wurde ein Schlüssel erwähnt? | Stab, Schluss |
| **V6** | Titel, Ton, Rechte: Darf hier alles davon verwendet und öffentlich genannt werden? | Repo ist öffentlich |

Hilfreich wären ein Link, Screenshots oder einfach zehn Sätze aus dem Gedächtnis. Vertrauliches bitte nicht ins
Repo legen.
