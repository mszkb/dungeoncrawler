# Entwurf: Die Gruft der Totenwache (Paket A)

Optionales Verlies im Düsterwald, Karte `crypt_1`. Für Gruppen der Stufe 2–4, etwa
10–15 Minuten. Für die Hauptgeschichte ist es nicht nötig.

## Idee

Die Mönche der Abtei begruben hier ihre **Totenwache**. Jemand hat die Namen von den
Särgen gekratzt – ein leiser Vorgriff auf Velmor. Erzählt wird nur über Inschriften;
Figuren, Quests und Notizen gehören Paket B.

## Weg dorthin (`forest_1`)

- Am Westpfad (1, 9) zieht Moderhauch durch das Dickicht im Osten (Trigger-Text).
- Wer dort sucht, findet den **Geheimgang** (Kante zwischen (1, 9) und (2, 9)). Er sieht aus
  wie Dickicht, nicht wie eine Wandkachel.
- Dahinter liegt ein verwilderter **Friedhof** (3–6, 7–10) mit einem offenen Sarkophag, der
  Treppe in die Gruft. Er liegt im Kartinneren, der Kartenrand bleibt unberührt.

## Aufbau (`crypt_1`, 16×17, Biom `vault`)

```
      Schatz (Kolben)        Geheimkammer (Ring)
          |                        |
       Gruftwächter             Geheimtür
          |                        |
 Schlüssel   Grabkammer        Beinhaus (7 Nischen)
    |            |                 |
 3 Gitter   Tür (Schlüssel)     Leichname
    |            |                 |
 Hebelraum ---- Halle --------------
                 |
              Treppe
```

| Element | Umsetzung |
|---|---|
| **Rätsel** | Drei Hebel, drei Gitter hintereinander. Jeder Hebel *wechselt* Gitter: 1 = vorn + Mitte, 2 = nur Mitte, 3 = Mitte + hinten. Vorn und hinten sind anfangs zu, die Mitte ist offen. Lösung: 1 und 3, der mittlere stört. Hinweis-Inschrift im Raum. Man kann sich nicht aussperren. |
| **Schlüssel** | `crypt_key` in der Truhe hinter den Gittern, bewacht von Skeletten (durch die Gitter zu sehen) |
| **Geheimtür** | Im Beinhaus hängen sieben **Knochennischen** (`deco/vault/niche.png`). In einer blickt ein Schädel nach Norden, zur einzigen leeren Wand. Dreht man ihn, öffnet sie sich. Hinweis-Inschrift in der Halle. |
| **Mini-Boss** | Gruftwächter (Grabschatten, zwei Skelette, ein Schütze) sperrt den Zugang zum Schatz |
| **Eigene Beute** | Kolben der Totenwache (`crypt_mace`), Ring der Totenwache (`crypt_ring`) |
| **Zufallskämpfe** | keine, nur sichtbare Gegner (wie im Wald, #83) |

## Grafik

| Bedarf | Quelle |
|---|---|
| Nische, Sarkophag, Statue, Knochen, Wände, Gegner | vorhanden, unverändert |
| 3 Item-Icons, 24×24, harter Alpha | Umfärbungen vorhandener Icons (Rezepte mit `ramp` in `tools/assets/recipes.py`), in `CREDITS.md` |
| Licht | `meta.ambience`: etwas dunkler und grünlicher als das Gewölbe |

## Annahmen

1. Die Gruft bleibt optional und liegt früh (Stufe 2–4), also mit schwachen Gruppen.
2. Der Eingang ist versteckt, aber ein Text weist jeden Vorbeikommenden darauf hin.
3. Kein eigener Rastplatz: Das Lager ist nah, und Rasten ist Paket D.
4. Keine neue KI-Grafik, damit keine Kosten entstehen.
5. Zwei Flags für Paket B: `forest_crypt_found` (Friedhof betreten) und
   `forest_crypt_cleared` (Schatzkammer betreten).
