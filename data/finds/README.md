# Funde (Forscherbuch)

Eine Datei je Karte, Dateiname = Karten-ID. `order` bestimmt die Reihenfolge im Buch.

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | ja | eindeutig über alle Dateien; steht in Spielständen, nicht umbenennen |
| `title` | ja | kurz (höchstens ca. 25 Zeichen); Aussagen als „Figur: Thema“ |
| `place` | ja | Fundort in Worten |
| `image` | ja | vorhandenes Bild (Deko, Portrait, Boden) |
| `text` | ja | wörtlich wie in Karte oder Dialog (ein Test vergleicht) |
| `note` | ja | Notiz der Gruppe: Material, Maß, Zustand; keine Deutung |
| `tags` | ja | Merkmale `art:wert`, Arten: `time`, `person`, `place`, `number`, `sign`. Gleiche Merkmale verbinden Funde |
| `entities` | eins von dreien | Entity-IDs (`sign`, `trigger`), die den Fund auslösen |
| `nodes` | eins von dreien | Dialogknoten `dialog:knoten`, die ihn auslösen |
| `items` | eins von dreien | Gegenstände, die ihn auslösen, sobald sie im Gepäck sind |
| `effects` | nein | Dialog-Effekte beim Eintragen, z. B. `quest_start` |
