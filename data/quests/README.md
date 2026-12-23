# Quest-Format (Issue #47)

Eine Datei pro Quest: `data/quests/<quest_id>.json`. Laufzeit: Autoload `Quests`
(`scripts/dialog/quests.gd`), Zustand im Savegame (Provider `quests`).

```json
{
  "id": "forest_herbs",
  "title": "Nebelkraut für Bruder Moos",
  "description": "Der Einsiedler braucht Nebelkraut gegen das Vergessen.",
  "main": false,
  "stages": [
    "Bruder Moos bittet um drei Büschel Nebelkraut. Es wächst an feuchten Stellen im Düsterforst.",
    {"text": "Ich habe genug Nebelkraut. Zurück zu Bruder Moos!"}
  ],
  "done_text": "Bruder Moos hat das Kraut. Er sprach von der Abtei unter dem Wirtshaus.",
  "fail_text": "…",
  "rewards": {"gold": 20, "xp": 50, "items": [{"id": "healing_potion", "count": 2}], "flags": {"hermit_trusts": true}}
}
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id`, `title` | ja | |
| `stages` | ja | Notiz im Forscherbuch je Stufe, sachlich (String oder `{"text": …}`, lokalisierbar wie Dialogtexte) |
| `description` | nein | Kurzbeschreibung im Forscherbuch |
| `main` | nein | Hauptquest (im Forscherbuch oben) |
| `done_text` / `fail_text` | nein | Notiz beim Abschluss/Scheitern |
| `rewards` | nein | `gold`, `xp`, `items` (`{"id", "count"}` oder ID), `flags` (Name → Wert) |

Zustände: `inactive` → `active` (Stufe 0 … n-1) → `done` | `failed`.
API: `Quests.start(id)`, `set_stage(id, n)`, `advance(id)`, `complete(id)`, `fail(id)`,
`get_state(id)`, `get_stage(id)`, `is_active(id)`, `is_done(id)`, `active_quests()`,
`journal_entries()` (für die Buch-Ansicht), Signal `Quests.journal_changed`,
global `Events.quest_updated(id)`.
