extends Node
## Globaler Signal-Bus (Autoload "Events").
##
## Regeln:
## - Nur bereichsübergreifende Signale gehören hierher. Bereichsinterne Signale
##   definiert der jeweilige Bereich in seinem eigenen Autoload/Node.
## - Neue Signale nur ANHÄNGEN, und zwar im Abschnitt des eigenen Bereichs.
## - Payloads: einfache Typen, Dictionaries oder Resource/RefCounted-Objekte.
## gdlint: disable=unused-signal

# --- Engine / Dungeon (M0) -------------------------------------------------
signal map_loaded(map: DungeonMap)
signal player_moved(pos: Vector2i, facing: int)
signal player_turned(facing: int)
## Bewegung blockiert (Wand, Tür, Gegner ...). `reason` z. B. "wall", "door", "blocker".
signal player_bumped(pos: Vector2i, dir: int, reason: String)
## Automap-Hook: Tile wurde zum ersten Mal betreten.
signal tile_visited(map_id: String, pos: Vector2i)
## Kante (Wand/Tür) hat sich zur Laufzeit geändert -> Renderer baut neu.
signal edge_changed(cell: Vector2i, dir: int, edge: int)
## Entity (Truhe, Hebel, Gegner ...) wurde verändert/entfernt.
signal entity_changed(entity_id: String)
## Spieler will mit dem Feld vor sich interagieren (Taste "interact" / Klick).
signal interact_requested(cell: Vector2i, dir: int)
## Spieler hat ein Feld mit Trigger betreten (Levels-Bereich wertet aus).
signal cell_entered(cell: Vector2i)
## Ebenen-/Kartenwechsel angefordert (Treppe, Teleporter).
signal map_change_requested(map_id: String, pos: Vector2i, facing: int)
## Licht-Bonus (Fackel, Licht-Zauber) in Tiles; 0 = Biom-Standard. Sicht bleibt max. 5.
signal light_bonus_changed(bonus: float)

# --- Spielzustand / UI ------------------------------------------------------
signal game_mode_changed(old_mode: int, new_mode: int)
signal game_paused(paused: bool)
## Nachricht fürs Log (category: "info", "combat", "loot", "dialog", "system", "warning").
signal message_logged(text: String, category: String)
signal game_saved(slot: int)
signal game_loaded(slot: int)

# --- Party / Klassen ---------------------------------------------------------
signal party_changed
signal character_changed(character: Object)
## Alle Party-Mitglieder sind tot (Game-Over; UI/Hauptablauf reagiert).
signal party_wiped

# --- Kampf -------------------------------------------------------------------
## Levels/Idle -> Kampf: Begegnung starten. encounter: {"monsters": [...], ...}
signal encounter_triggered(encounter: Dictionary)
signal combat_started(encounter: Dictionary)
signal combat_ended(result: Dictionary)

# --- Zauber ------------------------------------------------------------------
signal spell_cast(caster: Object, spell_id: String, targets: Array)

# --- Dialoge / Quests ----------------------------------------------------------
signal dialog_requested(dialog_id: String, speaker_id: String)
signal dialog_started(dialog_id: String)
signal dialog_ended(dialog_id: String)
signal quest_updated(quest_id: String)
signal flag_changed(flag: String, value: Variant)

# --- Items / Loot ----------------------------------------------------------------
signal item_picked_up(item_id: String, amount: int)

# --- Idle --------------------------------------------------------------------------
signal idle_report_ready(report: Dictionary)

# --- UI-Layout (#72) ---------------------------------------------------------------
## Text für den Text-Modus des unteren Rands (Schild, Truhe, Tür beim Benutzen …).
## Die UI zeigt ihn über Dialog.show_text an; im Log steht er ohnehin schon.
signal flavor_text(text: String, speaker: String)

# --- Welt: Zeit & Wetter (#74) ------------------------------------------------------
## Spielzeit geändert (Minuten seit Spielbeginn, Phase dawn/day/dusk/night).
signal world_time_changed(minutes: int, phase: String)
## Wetter gewechselt (#77): "clear" | "wind" | "rain" | "snow" | "fog".
signal weather_changed(old_weather: String, new_weather: String)

# --- Überleben (Paket D) --------------------------------------------------------------
## Sichtweite in Tiles geändert (5 = normal, weniger im Dunkeln ohne Licht).
signal sight_limit_changed(tiles: float)
## Lagerfeuer benutzt: Die UI öffnet das Rast-Fenster.
signal rest_requested

# --- Forscherbuch ---------------------------------------------------------------------
## Schild gelesen oder Orts-Trigger ausgelöst (Entity-ID auf der aktuellen Karte).
signal entity_examined(entity_id: String)

# --- Welt (Dauertag, docs/story.md) ----------------------------------------------------
## Der erste Turm ist offen, der Dauertag vorbei: Es ist zum ersten Mal Nacht.
signal first_night_began

# --- Beobachtungen ----------------------------------------------------------------------
## Beobachtung für das Fenster in der Ansicht (UiSceneWindow): Gegner erblickt, besonderer
## Ort, etwas am Weg. Steht auch im Log. `enemy`: Fenster so legen, dass man Gegner sieht.
signal scene_text(text: String, enemy: bool)


func log_message(text: String, category: String = "info") -> void:
	message_logged.emit(text, category)
