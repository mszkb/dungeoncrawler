# Weltplan: Stadt, Wege, Sperren

Status: **Etappe 1** (v0.25.0) und **Etappe 2** (v0.26.0) gebaut. **Etappe 3** ist gebaut, aber noch nicht live. Prüfen: [`testliste-stadt.md`](testliste-stadt.md),
[`testliste-pass-moor.md`](testliste-pass-moor.md), [`testliste-bruecke.md`](testliste-bruecke.md).
Namen von Stadt und neuen Figuren sind Arbeitstitel.

![Weltplan](images/weltplan.png)

## Ablauf

1. **Zimmer** (`inn_1`) bleibt der Anfang. Die Tür führt künftig in die Stadt statt in den Wald.
2. **Hagenbrück** (`town_1`, neu, etwa 20×20): Marktplatz mit Brunnen, Herberge, Rathaus, Händler, fünf Tore.
   Keine Kämpfe, sicher rasten.
3. **Der Auftrag:** Vorsteher Anselm steht auf dem Markt. „Der Turm im Wald. Geht hinein, seht nach,
   was da vor sich geht, und sagt es mir. 300 Gold.“ Erst danach öffnet die Wache das Waldtor.
4. **Wald, Keller, Kanäle, Gewölbe, Turm** bleiben, wie sie sind. Der Wald bekommt beim Startlager einen
   Weg zurück in die Stadt. Der Krumme Krug ist der zweite Hub, tief im Gebiet.
5. **Schluss:** Vom Turm ist es nicht weit zur Stadt. Es ist Nacht, und Anselm zahlt auf dem Markt.
   Berta behält ihre Szene im Krug, sie ist dann freiwillig.

## Die versperrten Wege

| | Weg | Was sperrt | Wer davor warnt |
|---|---|---|---|
| A | **Nordpass** | Bergtrolle, viel zu stark, an einer Engstelle von Weitem zu sehen | Fuhrfrau Hanne, deren Wagen zerbeult am Nordtor steht |
| B | **Westtor** | Das Tor ist zu. „Warum?“ – „Weil es zu ist.“ | Torwache |
| C | **Moor** | Moorwürger auf dem einzigen festen Steg | Torfstecher am Moortor |
| D | **Südbrücke** | Mitte fehlt, Wasser zu tief und zu schnell, auch für das Faltboot | Brückenmeister: Seine Arbeiter sind nicht mehr gekommen |

- **Starke Gegner:** Sie sind langsam, die Flucht gelingt also meistens. Sie stehen fest und verfolgen niemanden.
  Wer sie nach Velmor doch besiegt, findet eine Truhe; danach endet der Weg an einem Bergrutsch oder am offenen Moor.
- **Die Tore** im Norden, zum Moor und im Süden öffnen, sobald Hanne, Matthes bzw. Falk gewarnt hat.
- **Südbrücke** (`bridge_1`): Drüben ist zu sehen, aber nicht zu erreichen, auch nicht mit dem Faltboot. Keine Kämpfe.
- **Leute in der Stadt:** Falk am Südtor, Händler Lambert am Rübenstand, Witwe Agathe am Brunnen mit Gerüchten.
  Nach dem Turm zählt Nele auf dem Markt die Löcher im Himmel. Alle reagieren auf die erste Nacht.
- **Vier Wege und der Wald** ergeben fünf, so viele wie die Kreidestriche im Zimmer. Niemand spricht das aus.
  Hier kann die Welt später weiterwachsen.
- Bestehende Kämpfe ändern sich nicht. Nur Figuren warnen, Szenentexte beschreiben.

## Etappen

Jede Etappe ist für sich spielbar und wird mit Bildern aus dem Spiel gezeigt, bevor sie live geht.

| Etappe | Inhalt | Neue Bilder | Credits (geschätzt) |
|---|---|---|---|
| **1 Stadt und Auftrag** | `town_1`, Anselm, Waldtor, Rückweg aus dem Wald, Westtor, Schluss in der Stadt | Fachwerkwand, Pflaster, Stadttor; Torwache, Fuhrfrau, Torfstecher mit Porträts | rund 500 |
| **2 Nordpass und Moor** | zwei kleine Karten, zwei neue Gegner, Warnungen | Bergtroll, Moorwürger, Felswand | rund 200, mit Kampfposen rund 540 |
| **3 Südbrücke und Leben** | Brückenkarte, Brückenmeister, Händler, Gerüchte, Reaktionen auf die erste Nacht | Brücke, Brückenmeister mit Porträt | rund 200 |

Anselm, Händler, Himmel, Wasser, Bäume und Deko sind schon da und werden wiederverwendet.

## Technik

- `forest_1` behält Größe und alle IDs. Neu ist nur der Weg in die Stadt bei (1, 20).
- **Alte Spielstände** laden am alten Ort. Der Auftrag `main_names` behält ID und Stufen, nur die Texte
  ändern sich. Wer schon unterwegs ist, wird von Anselm als beauftragt erkannt, und das Waldtor ist offen.
- Aushang und Türschwelle im Wald bleiben. Wer den Aushang zuerst liest, hat den Auftrag ebenfalls.
- Der Zauber „nach Hause“ führt in die Stadt.
- Abstimmung mit der Integrationssession: `main_names`-Texte (Aufgabenliste), Stichwörter in neuen Dialogen.
