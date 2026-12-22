# Story-Entwurf Paket B: „Das Graue Jahr“

Vertieft `docs/story.md`, ersetzt nichts. Ton: düster und lakonisch, das Augenzwinkern
bleibt, aber es tut öfter weh. Alles eigene Figuren und Texte.

## Was hinter den gestohlenen Namen steckt

Vor hundert Jahren kam das Fieber in die Hagenmark. Abt Korvin glaubte, der Tod lese
die Namen aus dem Namensbuch vor, bevor er jemanden holt. Also ließ er die Kranken
**streichen**, die Kinder zuerst. Es wirkte: Keiner starb. Sie hörten nur auf, jemand zu
sein. So entstanden die ersten Schemen, **aus Mitleid**.

- **Velmor** führte die Feder und strich auch sich selbst. Was als Rettung begann, hält
  er heute für sein Werk. Seit dem letzten Neumond streicht er die Gesunden.
- **Selene** las ihm die Namen vor. Das hat sie bisher verschwiegen.
- **Bruder Moos** und **Hauptmann Rigo** stehen ebenfalls nicht mehr im Buch. Deshalb
  leben sie noch und wundern sich nicht, wie lange schon. (Erklärt, warum ein Mönch einer
  seit hundert Jahren verlassenen Abtei im Wald sitzt.)
- **Die Kultisten** in den Kanälen geben ihre Namen freiwillig ab: Wer nichts mehr
  heißt, dem fehlt auch niemand.
- Velmors Diebesgut kehrt nach dem Finale zurück. Die Namen aus dem Grauen Jahr nicht,
  die wurden ausgeschabt. Dafür gibt es die Nebenquests.

## Der Fährmann (`npc_ferryman`, Wald, Westufer der Spinnenwiese)

Er setzt die Toten über, darf aber nur rufen, wessen Namen er kennt. An seinem Ufer
stehen seit hundert Jahren drei Gestrichene. Er ist weder böse noch der Tod, nur müde.

- **Pfand:** Für einen Namen aus der Party trägt das Wasser sie sofort
  (`traverse_water`). Der Preis kommt später: Velmor kennt den Namen dann auch, und das
  Outro bekommt einen Riss. Nur Text, kein Nachteil im Kampf.
- **Oder** man findet die drei Namen. Dann gibt er ein Pfand auch zurück und fährt ab.

## Nebenquests

| Quest | Von | Worum es geht | Entscheidung |
|---|---|---|---|
| `forest_ferryman` „Drei am Ufer“ | Fährmann | Namen von Jorun (Wald), Hemmo (Keller) und Oda (Kanäle) finden und rufen, per Antwort oder Stichwort | Pfand geben oder nicht |
| `hermit_name` „Wer Moos war“ | Bruder Moos | Novizenliste im Gewölbe finden | Wahrheit: Moos erinnert sich und geht zum Fluss, die kostenlose Heilung ist weg. Lüge: er bleibt |
| `cellar_empty_bed` „Das kleine Bett“ | Berta | Sie bezieht jeden Sonntag ein Kinderbett und weiß nicht, für wen. Im Weinkeller der Kultisten liegt ein Holzschild: „LINE“ | gleich sagen oder bis nach dem Finale schweigen |

Kein Weg ist falsch, keiner sperrt die Hauptquest.

## Notizen und Inschriften

**Sechs Notizen** liegen auf dem Boden. Betreten zeigt den Text, danach stecken sie im
Inventar: `note_jorun`, `note_hemmo`, `note_oda`, `note_line`, `note_novices`, `note_abbot`.

**Neun Inschriften** (Typ `sign`): drei Steine im Wald, drei Wände im Keller, eine in den
Kanälen, zwei im Gewölbe. Die letzte vor Velmor ist sein eigener, zerkratzter Name.

## Grafik

`npc/ferryman.png` + Porträt, `deco/common/note.png` und `notebook.png` (Notizen, 32×32),
`deco/forest/{border_stone,flood_stone,well_slab}.png` (Steine), `deco/common/inscription.png`,
`deco/vault/{tablet,memorial}.png` (Wände), `deco/forest/barge.png` (Kahn, `deco_barge`). Der Kahn
verschwindet mit dem Fährmann (`hidden_flag`, gilt seitdem auch für `deco`).
Die Dialog-UI (#86) bleibt unverändert.
