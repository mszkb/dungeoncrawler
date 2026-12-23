# Fragen (Forscherbuch)

Eine Datei je Frage, Dateiname = `id`.

| Feld | Bedeutung |
|---|---|
| `title` | die Frage |
| `appears` | `{"count": 2, "finds": [...]}`: erscheint, wenn so viele dieser Funde da sind |
| `readings` | 3–4 Deutungen `{"id", "text", "contradicted_by": [Funde]}` |
| `rethink_minutes` | optional; nach so viel Spielzeit fällt ein schon bekannter Widerspruch auf (Standard 240) |
| `open` | optional; `true` = Frage ohne Deutungen (`readings: []`), das Buch zeigt „Noch keine Deutung.“ |

Genau eine Deutung hat kein `contradicted_by`, und sie steht nicht an letzter Stelle. Jede
Deutung braucht eine Antwort der Welt: Dialog-Bedingung `{"reading": "<frage>", "is": "<deutung>"}`.
