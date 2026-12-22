# Stilstudie Monster: düster und gemalt (#80)

Wunsch des Projektinhabers (2026-12-21): „viel viel düsterer und weniger comic haft“, Stimmung
wie die Gegner in Wizardry 7. Nur die Machart dient als Vorbild. Keine Bilder, Figuren oder
Entwürfe daraus sind im Repo oder waren Vorlage für die Bilderzeugung; die Kreaturen sind eigene.

Quelle: Screenshots und Berichte im Blog „The CRPG Addict“ (August bis Dezember 2018, neun
Kampfansichten ausgewertet). Gegnerarten dort: Rieseninsekten und Käfer, Spinnenwesen,
Rattenkrieger, gehörnte Skelette, Geister, Drachen, zweiköpfige Raubkatzen, Kultisten, Soldaten.

## Was den Eindruck macht

| Merkmal | Vorbild | Unsere erste Serie |
|---|---|---|
| Umriss | keiner, Form nur durch Licht | dunkle Linie um alles |
| Schattierung | lange weiche Verläufe, wie Airbrush | 3 Stufen je Material |
| Schwarz (Helligkeit < 30 von 255) | 28 bis 86 % der Ansicht | 0 % |
| Mittlere Helligkeit | 11 bis 61 | 78 |
| Farben je Ansicht | 76 bis 161 | höchstens 64 |
| Farbe | je Wesen ein kräftiger, schmutziger Ton | viele helle Pastelltöne |
| Anatomie | ernst, schwer, fremdartig, eklige Details | rundlich, ulkig |
| Bildaufbau | groß, überlappt, vom Rand angeschnitten | klein, nebeneinander |

## Palette

Resurrect 64 hat kein Schwarz: Der dunkelste Ton ist `#2e222f` (Helligkeit 40). Alle Schatten
werden zu einer violetten Fläche. Eine eigene dunkle Palette mit 128 Farben, aus den Vorlagen
gewonnen und mit fast schwarzem Grundton, erhält das Bild praktisch vollständig.

## Prompt-Rahmen (Testbild)

*„… hand-painted VGA fantasy art: airbrushed, semi-realistic, serious horror mood … NOT cartoon,
NOT comic: absolutely no black outlines … Form is modeled only by light and shadow: long smooth
tonal ramps … down to pure black, more than half of every body sinks into black shadow … One
weak cold light from above left, a faint dull red rim light from below right. Believable heavy
anatomy … unsettling and wrong in details … muted dirty colors: umber, ochre, dried blood, moldy
green, cold bone … original creature designs, not from any film or existing game.“*

![Vergleich im Kampf](images/monster_dark_test.png)

## Entscheidung (2026-12-21)

Der Projektinhaber hat Bild 4 gewählt: dunkle Palette und abgedunkelter Hintergrund im Kampf.

- Alle Monster sind in diesem Stil neu gezeichnet, Palette `assets/palettes/monster-dark.hex`,
  `test_palette` prüft sie getrennt.
- Der Kampf legt eine fast schwarze, halb deckende Fläche hinter die Gegner.
- NPC-Figuren und Deko sind im selben Stil gezeichnet, Palette `deco-dark.hex`. Porträts und Icons sind im früheren Stil und wirken
  daneben heller; ob sie überarbeitet werden, ist offen.

![Die Serie](images/assets_monsters.png)

Am 2026-12-22 kamen Ruhe- und Angriffsbilder dazu, dazu Keller und Gewölbe im selben Stil:

![Grundbild, Ruhe, Angriff](images/assets_monster_poses.png)
