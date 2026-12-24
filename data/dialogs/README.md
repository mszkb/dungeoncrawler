# Dialog-Format (Issue #45)

Dialoge sind JSON-Dateien `data/dialogs/<dialog_id>.json`, Händler-Sortimente
`data/dialogs/shops/<shop_id>.json`, Quests `data/quests/<quest_id>.json`
(siehe `data/quests/README.md`). Engine: Autoload `Dialog` (`scripts/dialog/dialog.gd`),
Validierung: `DialogData.validate_dialog()` und der Test
`tests/dialog/test_dialog_content.gd` (prüft alle ausgelieferten Dateien).

## Entscheidung: eigenes JSON-System

Wir haben Dialogic 2, Yarn Spinner for Godot und Dialogue Manager (Nathan Hoad)
geprüft und uns für ein **eigenes, schlankes JSON-Format** entschieden:

- **Dialogic 2** bringt einen eigenen Editor, eigene Szenen und einen eigenen
  Zustandsspeicher mit. Das ist zu schwer für 480×270-Pixel-UI und kollidiert mit
  `Game.flags`/`SaveSystem`.
- **Yarn Spinner** braucht die .NET/C#-Variante von Godot. Wir nutzen reines GDScript
  und brauchen den Web-Export.
- **Dialogue Manager** ist gut, hat aber ein eigenes Skriptformat und eigene
  Zustandshaltung. Das Anbinden an Quests, Party und Kampf wäre ähnlich aufwendig
  wie die eigene Engine.
- **Eigenes JSON** ist datengetrieben wie Karten, Klassen und Zauber: Es ist per
  Test validierbar, diff-freundlich und braucht keine Abhängigkeit. Die Engine hat
  rund 600 Zeilen.

## Aufbau

```json
{
  "id": "forest_hermit",
  "start": "root",
  "speaker": "hermit",
  "speakers": {
    "hermit": {"name": "Bruder Moos", "portrait": "res://assets/gfx/portraits/forest_hermit.png"}
  },
  "keywords": {"name|wer": "who", "abtei": "abbey"},
  "keyword_unknown": "dunno",
  "nodes": {
    "root": {"branch": [
      {"if": {"quest": "forest_herbs", "state": "done"}, "node": "after"},
      {"node": "hello"}
    ]},
    "hello": {
      "text": "Ah, Besuch! Die Pilze haben es angekündigt.",
      "effects": [{"set_flag": "met_hermit"}],
      "choices": [
        {"text": "Brauchst du Hilfe?", "next": "quest", "effects": [{"quest_start": "forest_herbs"}]},
        {"text": "Nur Magier: Was ist das für ein Zauber?", "if": {"class": "mage"}, "next": "magic"},
        {"text": "Lebwohl.", "next": "end"}
      ]
    }
  }
}
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | ja | = Dateiname |
| `start` | ja | ID des Startknotens |
| `speaker` | nein | Standard-Sprecher (Schlüssel in `speakers`) |
| `speakers` | nein | Schlüssel → `{"name", "portrait"}` (Portrait 48×48 oder 32×32) |
| `keywords` | nein | Stichwort-Fragen für den ganzen Dialog: `"stichwort|alternative": "<knoten>"` |
| | | Dieselben Wörter sind im Forscherbuch unterstrichen; gebeugte Formen, die dort vorkommen, als Alternative ergänzen. Ausnahmen: `data/keywords.json` |
| `keyword_unknown` | nein | Knoten für unbekannte Stichworte (sonst ein Standardtext) |
| `nodes` | ja | Knoten-ID → Knoten |

Texte (`text`, Antworttexte, Sprechernamen) sind ein String **oder** ein Objekt
`{"de": "…", "en": "…"}`. Gewählt wird die Sprache aus `TranslationServer.get_locale()`,
Fallback ist Deutsch. Im Text ersetzt `{gold}` den Goldbestand der Party.

### Knoten

| Feld | Bedeutung |
|---|---|
| `text` | angezeigter Text (Pflicht, außer bei `branch`/`shop`) |
| `speaker` | Sprecher-Schlüssel (sonst Dialog-`speaker`) |
| `effects` | Effekte beim **Betreten** des Knotens |
| `choices` | Antworten (s. u.). Ohne sichtbare Antworten erzeugt die Engine **„Weiter“** (→ `next`) bzw. **„Ende“** |
| `next` | Folgeknoten ohne Antworten bzw. Standardziel der Antworten; `"end"` beendet den Dialog |
| `keywords` | Stichworte nur in diesem Knoten (ergänzt die Dialog-Stichworte) |
| `ask_prompt` | Der Knoten wartet auf ein Wort (z. B. „Losungswort …“): Text im leeren Eingabefeld, der Cursor steht sofort darin. Braucht `keywords` |
| `branch` | **Verzweigungsknoten** ohne Text: `[{"if": <bedingung>, "node": "<id>"}, …]`, der erste zutreffende Eintrag gewinnt (letzter Eintrag ohne `if` = sonst) |
| `shop` | Händler-Knoten: zeigt das Sortiment `shops/<id>.json` als Antworten (s. u.) |

### Antworten (`choices`)

| Feld | Bedeutung |
|---|---|
| `text` | Antworttext |
| `next` | Zielknoten oder `"end"` (sonst `next` des Knotens) |
| `if` | Bedingung; nicht erfüllt → ausgeblendet |
| `show_disabled` | `true`: bei nicht erfüllter Bedingung ausgegraut statt ausgeblendet |
| `once` | `true`: nach einmaliger Wahl nie wieder angeboten (wird gespeichert) |
| `effects` | Effekte bei Wahl (vor dem Sprung) |

### Bedingungen

Eine Bedingung ist ein Objekt oder eine Liste (Liste = alle müssen gelten).

| Bedingung | wahr, wenn |
|---|---|
| `{"flag": "x"}` | `Game.get_flag("x")` gesetzt (nicht `false`/`0`/leer) |
| `{"flag": "x", "eq": 3}` / `{"flag": "x", "min": 2}` | Wert gleich / mindestens |
| `{"not": <bed>}`, `{"all": [...]}`, `{"any": [...]}` | Logik |
| `{"quest": "id", "state": "active"}` | Quest-Zustand (`inactive`, `active`, `done`, `failed`; Standard `active`) |
| `{"quest": "id", "stage": 1}` / `"stage_min": 1` | zusätzlich Stufe gleich / mindestens |
| `{"item": "id", "count": 2}` | Party besitzt mind. `count` (Standard 1) |
| `{"gold": 50}` | Party hat mind. 50 Gold |
| `{"class": "mage"}` | ein lebender Charakter dieser Klasse ist in der Party |
| `{"seen": "knoten"}` / `{"seen": "dialog:knoten"}` | Knoten wurde schon einmal gezeigt (wird gespeichert) |
| `{"reading": "frage", "is": "deutung"}` | gewählte Deutung im Forscherbuch (ohne `is`: irgendeine) |
| `{"find": "fund"}` | Fund steht im Forscherbuch |

### Effekte

| Effekt | Wirkung |
|---|---|
| `{"set_flag": "x", "value": v}` | `Game.set_flag` (Standard `true`) |
| `{"clear_flag": "x"}` | Flag auf `false` |
| `{"quest_start": "id"}` | Quest beginnen |
| `{"quest_stage": "id", "stage": 2}` | Stufe setzen, **nur vorwärts** (startet bei Bedarf; eine höhere Stufe bleibt erhalten) |
| `{"quest_advance": "id"}` | nächste Stufe (nach der letzten → erledigt) |
| `{"quest_complete": "id"}` / `{"quest_fail": "id"}` | abschließen (mit Belohnung) / scheitern |
| `{"give_item": "id", "count": 1}` / `{"take_item": …}` | Inventar (`Party.inventory`) |
| `{"give_gold": 10}` / `{"take_gold": 10}` | `Party.gold` |
| `{"give_xp": 100}` | `Party.add_xp()`, sonst gleichmäßig auf lebende Mitglieder |
| `{"heal_party": true}` | Heiler/Tempel/Herberge: HP und MP voll |
| `{"log": "Text", "category": "dialog"}` | Nachricht ins Log |
| `{"encounter": "group_id", "on_victory": [...], "on_defeat": [...]}` | beendet den Dialog und startet den Kampf (`Events.encounter_triggered`, `source: "dialog"`, `entity_id` = Sprecher-Entity). Nach `Events.combat_ended` laufen die Folge-Effekte |
| `{"start_dialog": "id"}` | beendet den Dialog und startet einen anderen |
| `{"find": "fund"}` | trägt einen Fund ins Forscherbuch ein |
| `{"remove_entity": true}` / `{"remove_entity": "id"}` | entfernt die Sprecher-Entity bzw. eine Entity der aktuellen Karte |
| `{"end": true}` | Dialog nach diesem Schritt beenden |

Effekte beim Betreten eines Knotens, die den Dialog beenden (`encounter`,
`start_dialog`, `end`), zeigen den Knotentext noch an. Die einzige Antwort ist
dann „Ende“.

## Händler (`shops/<id>.json`)

```json
{
  "id": "innkeeper",
  "greeting": "Was darf's sein?",
  "leave": "Nichts, danke.",
  "discount_flag": "prisoner_freed", "discount": 0.2,
  "items": [
    {"item": "healing_potion", "price": 25, "name": "Heiltrank"},
    {"item": "torch", "price": 5, "count": 2, "if": {"flag": "x"}}
  ]
}
```

Ein Knoten mit `"shop": "innkeeper"` listet die Waren als Antworten
(„Heiltrank – 25 Gold“, ausgegraut bei zu wenig Gold). Nach einem Kauf bleibt der
Shop offen. „Nichts, danke.“ springt zu `next` des Knotens. `name` ist optional;
fehlt er, kommt der Name aus `data/items/<id>.json`, sonst wird die ID angezeigt.

## NPCs auf der Karte

Entity vom Typ `npc` (Kartenformat: `docs/map-format.md`):

| prop | Bedeutung |
|---|---|
| `dialog` | Dialog-ID |
| `text` (+ `name`, `portrait`) | alternativ: einfacher Ein-Text-Dialog ohne eigene Datei |
| `sprite` | Billboard (Renderer) |
| `blocks` | `true` empfohlen |
| `requires_flag` | NPC erscheint erst, wenn das Flag gesetzt ist |
| `hidden_flag` | NPC verschwindet, sobald das Flag gesetzt ist |

Angesprochen wird ein NPC, wenn die Party ihm gegenübersteht und interagiert
(`Events.interact_requested`). Durch Wände und geschlossene Türen hindurch geht
das nicht, durch Gitter schon.
