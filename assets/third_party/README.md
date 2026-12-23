# Drittanbieter-Quellen (Bereich Grafik & Audio)

Rohdateien liegen **nicht** im Repo; `tools/assets/fetch_packs.py` lädt sie nach
`build/asset_src/` und `tools/assets/pipeline.py build` erzeugt daraus die Projekt-
Assets (zugeschnitten, skaliert, auf Resurrect 64 reduziert). Hier liegen nur Lizenz-/
Herkunftsangaben je Paket. Vollständige Liste: `CREDITS.md`.

| Ordner | Paket | Autor | Quelle | Lizenz |
|---|---|---|---|---|
| `dcss/` | Dungeon Crawl 32x32 tiles (Stone Soup) | Dungeon-Crawl-Stone-Soup-Tile-Künstler, gesammelt von MedicineStorm | https://opengameart.org/content/dungeon-crawl-32x32-tiles | CC0 |
| `kyrise/` | Kyrise's Free 16x16 RPG Icon Pack v1.2 | Kyrise | https://opengameart.org/content/kyrises-free-16x16-rpg-icon-pack | CC-BY 4.0 |
| `shade_icons/` | 16x16 Assorted RPG Icons, 16x16 Weapon RPG Icons | Shade | https://opengameart.org/content/16x16-assorted-rpg-icons, https://opengameart.org/content/16x16-weapon-rpg-icons | CC0 |
| `owlish/` | RPG UI Icons | OwlishMedia | https://opengameart.org/content/rpg-ui-icons | CC0 |
| `alegreya/` | Alegreya (Schrift) | Huerta Tipográfica | https://github.com/huertatipografica/Alegreya | SIL OFL 1.1 |
| `ggbotnet_fonts/` | GGBotNet Fonts CC0 (Public Pixel) | GGBotNet | https://opengameart.org/content/ggbotnet-fonts-cc0-all-in-1 | CC0 |

Audio-Pakete (alle CC0, Details und Zuordnung in `CREDITS.md`): Kenney „50 RPG sound
effects“ und „Interface Sounds“, artisticdude „RPG Sound Pack“, rubberduck „80 CC0 RPG
SFX“, „100 CC0 metal and wood SFX“, „80 CC0 creature SFX“, JaggedStone „Magic Spell SFX“
und „Loopable Dungeon Ambience“, wobbleboxx „Level up, power up, Coin get“, TinyWorlds
„Forest Ambience“, qubodup „Dripping water loop“, Musik von cynicmusic, yd,
You're Perfect Studio, Juhani Junkala. Die Schriften wurden einmalig aus dem
GGBotNet-Paket übernommen (nicht Teil von `fetch_packs.py`, 22 MB).
