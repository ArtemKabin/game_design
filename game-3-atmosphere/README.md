# Fristlos (Game 3 – Atmosphere)

Uni-Stress-Simulation in unserer Hochschule. Top-down, echtes 3D, Godot 4.7 (GL Compatibility).
Ein Durchlauf ist eine Spielwoche mit zufälligen Ereignissen, Nebenaufgaben, Storylines mit Entscheidungen und einem zufälligen Wochenfinale (`specs/002-events-perf-ui/`). Entscheidungsprotokoll für die Abgabe: `docs/decisions/game3-entscheidungsprotokoll.md` / `.pdf`.

## Steuerung
| Taste | Aktion |
| :--- | :--- |
| WASD / Pfeiltasten | Laufen |
| Shift | Rennen |
| E / Leertaste | Interagieren, mit Leuten reden, Dialog weiter |
| Mausrad | Zoom (draußen bis 400 m) |
| M | Kartenansicht von oben an/aus, Esc schließt sie (Mausrad zoomt, Maustaste gedrückt halten verschiebt die Karte) |
| Tab | Handy: Nachrichten, To-dos, Stundenplan, Karte, Kontakte, Mail (Uhr steht, solange es offen ist) |
| Maus (Minispiele) | Ziehen, Klicken, Schrubben |
| Esc (Minispiele) | Intro: zurück · im Spiel: aufgeben und werten |
| R (Minispiel-Intro) | Routine: ohne Spielen erledigen, 70 % des Rekords (nur wenn schon gespielt, nicht bei der Abgabe) |
| Esc (Handy / Story-Intro) | zurück zum Homescreen bzw. schließen / Intro überspringen |

## Spielablauf (Demo)
Hauptmenü → Story-Intro (nennt das Finale) → Montag 08:00 im Zimmer → Woche Mo–Fr → Wochenfinale (Abgabe in Gebäude B, Klausur in M, Testat in F) → Wochenbilanz → Hauptmenü.

Das **Wochenfinale** wird bei „Neues Spiel“ gezogen (`data/week.json` „finales“, `GameState.roll_finale`, Entscheidung 0051):

| Finale | Wann | Bestanden, wenn |
| :--- | :--- | :--- |
| Abgabe Übungsblatt | Fr 08:00–18:00 | abgegeben (Note zählt) |
| Zwischenklausur | Fr nur 10:00–12:00, schwerer | geschrieben (Note zählt) |
| Miete + Testat | Fr 08:00–18:00 | 140 € überwiesen (Handy > To-dos) **und** Testat mindestens 4,0 |

Alle drei spielen dasselbe Minispiel, jedes in seinem Gebäude (`week.json` finales[].station); je höher die Prüfungssicherheit, desto leichter. Verpasst man die Frist (oder schläft am Freitag), endet die Woche mit einem Stempel und dem Grund. Geld für die Miete gibt es beim Nebenjob in der Mensa (11–15 Uhr). Spec, Plan und Tasks: `specs/001-demo-gameloop/` (GitHub Spec Kit), Entscheidungen `docs/decisions/0037`–`0044`.

Nach Spieltest 1 (`specs/002-events-perf-ui/feedback-evaluation.md`, Entscheidung 0048): Das HUD zeigt immer das **nächste Ziel**, ein Pfeil am Bildschirmrand zeigt mit Entfernung dorthin, die Karte markiert „Du“. Die Uhr startet erst mit dem ersten Schritt, der Deadline-Chip zählt herunter. Die Woche ist kürzer (6 To-do-Durchgänge, kürzere Minispiele), und dieselbe Entspannungsaktion hilft bei Wiederholung innerhalb von 3 Spielstunden immer weniger.

## Ereignisse und Nebenaufgaben
* `data/events.json` (Schlüssel unter `_info`): `morning` (08:00, 1 pro Tag, manchmal 2), `daytime` (10–18 Uhr, 15 % pro Spielstunde, höchstens 1 pro Tag), `tasks` (Nebenaufgaben mit Ort und Frist, höchstens 3 offen). Jede Wirkung steht in Zahlen im Text.
* `scripts/events.gd` (`EventDirector`, Knoten `GameState/Events`, keine eigene Autoload): Ziehung gewichtet und geseedet aus `encounter_seed` + Tag, jede id einmal pro Woche. Modifikatoren `food_price`, `lecture_closed`, `energy_drain`, `points_<minispiel>` gelten bis zu ihrer Uhrzeit. Frist verpasst → Strafe + Nachricht. Nachrichten erscheinen als Toast, sobald man frei ist, und stehen im Handy unter „Nachrichten“.
* `scripts/task_spot.gd` (`TaskSpot`, erbt `Interactable`): Ort einer Nebenaufgabe (Packstation vor 17F, Waschmaschine im Bad 4. OG, Briefkasten an Gebäude A), nur sichtbar und aktiv, solange die Aufgabe offen ist. Aufgaben erscheinen auch als „Nächstes Ziel“ mit Pfeil.
* Storylines (`storylines` in `data/events.json`): 2 von 5 pro Woche, Abschnitte mit Tag und Uhrzeit, Entscheidung in der Dialogbox (`Encounters.ask`, Tasten 1/2), spätere Abschnitte hängen von der Wahl ab (`requires.choice`).
* Entscheidungen: `docs/decisions/0050`, `0051`.

## Aufbau
* `scripts/game_state.gd` (Autoload `GameState`): Uhr (08:00–22:00 in ~4,7 min Echtzeit, `GAME_MINUTES_PER_SECOND` = 3), Woche Mo–Fr (Demo), Stats Energie, Sättigung, Prüfungssicherheit, Stress (abgeleitet), Geld. Jede Aktion kostet Zeit. Dazu der Lernfortschritt aus den Minispielen: Lernpunkte, gefundene Notizen, Rekorde.
* `scripts/player.gd`, `scenes/player.tscn`: Bean (Kapsel 0,6 × 1,75 m), Füße bei y = 0.
* `scenes/dorm_room.tscn`: Wohnheimzimmer 16,5 m² (3,0 × 5,5 m) mit Schrank-/Waschbeckenteil.
* `scenes/dorm_floor.tscn`: Etage mit T-Flur, 6 Zimmern (4 am Hauptflur, 2 am Seitengang) Gemeinschaftsküche (rechts am Flurende), 2 WCs und 2 Duschkabinen mit Mini-Gang (unterhalb des Hauptflurs). Fremde Zimmer haben `locked = true` (Dach + geschlossene Tür), zum Öffnen Haken entfernen.
* `scripts/camera_rig.gd`: Top-down-Kamera, folgt dem Spieler.
* `scripts/block.gd`: Greybox-Baustein (Maße in Metern, Ursprung unten mittig). `cutaway = true` für Wände zur Kamera.
* `scripts/room_view.gd` (Autoload `RoomView`) + `scripts/zone.gd`: Jeder begehbare Raum hat eine `Zone`. Der Raum mit der Figur ist hell, andere abgedunkelt; Wände/Räume davor werden automatisch abgesenkt.
* `scripts/interactable.gd`: Station mit E-Aktion (Zeit + Stat-Änderungen als Exports).
* `scenes/outside.tscn`: draußen. Der Bewohner kommt bei 17F raus, alle Eingänge liegen am Fußweg zwischen den Häusern.
* `scripts/site.gd` + `scripts/site_building.gd` + `data/hka_site.json`: Wohnheim und Hochschulgelände 1:1 nach OpenStreetMap (Norden oben): Gebäude mit echten Umrissen und Stockwerken, verbundene Straßen und Wege, Parkplätze mit Autos, Hecken/Zäune, Wiesen, Wald. Nur von außen. **Vorgebacken** in `scenes/campus_baked.scn` (von `outside.tscn` instanziert). Nach Änderungen an JSON, `site.gd` oder `site_building.gd` neu backen: `Godot_console.exe --headless --path game-3-atmosphere -s res://tests/bake_campus.gd`.
* Campus-Leben in `outside.tscn` (alles aus `data/hka_site.json`, gepoolt, nichts wird im Spiel erzeugt/gelöscht). Gemeinsame Helfer: `scripts/poly_path.gd` (`PolyPath`, Linie mit Längenabfrage) und `scripts/site_paths.gd` (`SitePaths`: Daten laden, Wege verketten, Fußweg-Graph, Positionen aller Fußgänger, für die Autos und Räder bremsen).
* `scripts/bikes.gd` (Knoten `Bikes`): Radfahrer auf dem langen Radweg quer über die Karte (rote Linie, `route_roads` = 133 + 5), rechts in beide Richtungen, verschwinden am Kartenrand. Modell `scenes/props/bike.tscn` ohne Kollision plus Fahrer; Räder drehen sich. Halten Abstand und bremsen für Fußgänger.
* `scripts/crowd.gd` (Knoten `Crowd`): `count` (90) anonyme Studis auf allen Fußwegen. Jeder läuft von einem Wegende (Haustür, Kartenrand) auf dem kürzesten Weg (AStar2D) zu einem anderen, „geht rein“ und taucht woanders wieder auf. Zwei MultiMeshes für alle, nicht fest, nicht ansprechbar (das sind die NPCs mit Namen). Bleiben kurz stehen, wenn die Figur im Weg steht.
* `scripts/traffic.gd` (Knoten `Traffic` in `outside.tscn`): Verkehr auf der vorderen Straße nördlich des Wohnheims (`route_roads` = Straßen-Indizes aus der JSON). Autos fahren rechts in beide Richtungen und verschwinden am Kartenrand (Pool, `pool_size`). Ein Teil (`park_chance`) parkt vorwärts in eine freie Bucht an der Straße, ein Teil (`lot_chance`) biegt in den großen Parkplatz links ab (Gassen `lot_aisles`), parkt in einer freien Lücke, setzt zurück, fährt zur Straße zurück und biegt ein, sobald frei ist. Freie Plätze werden aus den Daten bestimmt (Parkfläche, kein geparktes Auto, kein Baum, keine andere Straße), `debug_spots` zeigt sie an. Autos halten für Figur und NPCs und halten Abstand.
* `scripts/portal.gd` + `scripts/level.gd`: Türen zwischen Szenen (kosten Zeit), Spawnpunkte unter `Spawns`. Nach einem Minispiel steht die Figur wieder dort, wo sie losging.
* Wochen-Loop in `GameState` mit `data/week.json` (Intro-Texte, Stundenplan, To-dos, Finale): `roll_finale()`, `reset_week()` (Neues Spiel, behält das gezogene Finale), `todo_list()`, `pay_debt()`, `slot_now()` (Termin läuft → Bonus ×1,3), `submission_open()`, `difficulty()`, `sleep_now()`, `finish_week()`.
* `scenes/ui/main_menu.tscn` + `scripts/ui/main_menu.gd`: Startszene. Menü mit Titel „Fristlos“ und OSM-Zeile, Steuerung, Einstellungen (Schatten, Kantenglättung, Vollbild, FPS; gespeichert in `user://settings.cfg`, `GameState.settings`), Story-Intro (Schreibmaschinentext), Ladeschirm: lädt Wohnheim und Campus und rendert beide einmal in einem versteckten SubViewport (Shader vorwärmen). `scripts/ui/maintenance_panel.gd` (Wartungs-Screen) bleibt für Unfertiges.
* `scripts/ui/ui_style.gd` (`UiStyle`): Palette, eigene Pixel-Schrift „Fristlos Pixel“ (`assets/fonts/pixel_*.res`, CC0; normal, fett, mit Umriss) und Theme mit Pixel-Boxen. Label3D bekommen die Umriss-Variante automatisch über `level.gd`. `tests/build_theme.gd` speichert es als `assets/ui/theme.tres` (Projekt-Theme `gui/theme/custom`). Typvarianten: `PrimaryButton`, `TitleLabel`, `HeadingLabel`, `DimLabel`, `CardPanel`, `HudPanel`. `scenes/ui/week_summary.tscn` + `scripts/ui/week_summary.gd`: Wochenbilanz mit Note bzw. Ausgang (Geschafft / Gekündigt / Aus dem Kurs geflogen) und Ursachen in Zahlen.
* `scripts/phone.gd` (`Phone`, im HUD): Handy mit Karte (schaltet die Kartenansicht der `CameraRig` an), Kontakte (`encounters.json`), To-dos, Stundenplan.
* Vergessen: Zeit ohne Lernen (andere Aktionen, Herumlaufen, Schlafen, 10 h pro Nacht) zieht 1 Prüfungssicherheit pro Spielstunde ab, höchstens die Hälfte von allem, was diese Woche gelernt wurde (`FORGET_PER_HOUR`, `FORGET_MAX_SHARE`). Lern-Aktionen und Minispiele vergessen nichts. HUD zeigt „vergessen -X“.
* Verpasste Abgabe (Frist oder am Freitag geschlafen): Vollbild-Stempel „5,0 – nicht bestanden“ mit Grund, dann die Wochenbilanz.
* `scripts/sleep_spot.gd`: Station „Schlafen“ am eigenen Bett, beendet den Tag sofort.
* `tests/capture_screens.tscn`: rendert Menü, Einstellungen, Zimmer, Karte, Minispiele und Bilanz als PNG (mit Fenster, nicht headless): `Godot_console.exe --path game-3-atmosphere res://tests/capture_screens.tscn -- <Ordner>`.
* `tests/perf_bench.tscn` (Ladezeit, Dreiecke, Draw Calls je Level) und `tests/perf_flow.tscn` (Menü → Ladeschirm → Wohnheim → Campus → Minispiel → zurück, längstes Bild): mit Fenster starten, Werte stehen in der Konsole.
* Minispiele parken das Level (`GameState._set_parked`: versteckt, pausiert, 3D aus) und kehren ohne Neuladen zurück. Türen blenden kurz über (`GameState.travel`).
* `tests/loop_smoke_test.tscn`: Headless-Test des ganzen Loops: `Godot_console.exe --headless --path game-3-atmosphere res://tests/loop_smoke_test.tscn`.
* `scripts/hud.gd`: Uhr, Abgabe-Frist, Balken (mit Wert für Prüfungssicherheit und Stress), Lernpunkte, Notizen, Story-Fortschritt, Prompt, Stress-Vignette, Nacht-Überblendung.

## Minispiele
Drei Stationen im Wohnheim, vier an Uni-Eingängen und die Mail-App im Handy öffnen je ein eigenes Vollbild-Minispiel. Farbe von Bodenmarkierung und Schild = Stat-Farbe aus dem HUD.

| Station | Ort | Minispiel | Farbe | Kostet |
| :--- | :--- | :--- | :--- | :--- |
| Lernjournal | Schreibtisch (eigenes Zimmer) | `study_journal.tscn`: Lernkarten links ins Journal rechts ziehen, aktuelles Kapitel gibt Kombo, rote Ablenkungen nicht ins Journal. 45 s | blau (Prüfungssicherheit) | 60 min |
| Zimmer aufräumen | vor dem Bett | `room_cleanup.tscn`: Kleidung → Wäschekorb, Müll → Mülleimer, Kram → Regal. 35 s | gelb (Energie) | 30 min |
| Küche aufräumen | Gemeinschaftsküche, Spüle | `kitchen_cleanup.tscn`: Geschirr → Spüle, Reste → Müll, Flecken schrubben, versteckte Notizen finden. 40 s | grün (Sättigung) | 30 min |
| Vorlesung | Gebäude B, Eingang Ost | `lecture.tscn`: Fachbegriffe an der Tafel anklicken, bevor sie verschwinden (Kombo), rote Handy-Nachrichten nicht, verpasste Begriffe kosten Punkte. 35 s. Im Stundenplan-Termin ×1,3 | blau | 90 min |
| Lerngruppe | Gebäude A (Fachschaft) | `study_group.tscn`: Memory mit Alltagspaaren (Mensa ↔ Mittagessen, kein Fachwissen nötig), 8 Paare, Fehlversuche kosten Punkte, Zeitbonus. 50 s. Im Termin ×1,3, senkt Stress | türkis | 90 min |
| Mensa | Mensa Moltke | `mensa.tscn`: Gerichte vom Fließband anklicken, die auf dem Bestellzettel stehen; volles Tablett = Bonus, falsches Gericht kostet Punkte. 35 s. Sättigung +, Stress -, keine Lernpunkte; Pizza-Tag = halber Preis | orange | 30 min, 4,50 € |
| Mail an den Prof | Handy > Mail (nur mit offener Aufgabe) | `mail.tscn`: Antwort Wort für Wort tippen, Satzzeichen kommen von selbst, Umlaute auch als a/o/u. 40 s | lila | 20 min |
| Wochenfinale (Abgabe / Klausur / Testat) | Gebäude B / M / F (Fenster je Finale) | `submission.tscn` (erbt `LectureGame`): rote Fehler im Blatt anklicken (übersehene kosten Punkte), grüne (richtige) nicht. Note 1,0 nur bei fast fehlerfreier Runde. Schwierigkeit aus Prüfungssicherheit minus `hard` des Finales, Titel und Texte aus `week.json`, danach Wochenbilanz | orange | 30 min |
| Nebenjob: Mensa-Ausgabe | neben der Mensa (11–15 Uhr) | `mensa_job.tscn` (erbt `MensaGame`): gleiches Band, Lohn 15–30 € nach Ergebnis, Energie -12 | gelb | 120 min |

* `scripts/minigame_trigger.gd` (`MinigameTrigger`, erbt von `Interactable`): öffnet das Minispiel, `minutes` = Spielzeit. `clutter` (optional) wird ausgeblendet, wenn das Minispiel heute schon gespielt wurde.
* `scripts/minigames/minigame.gd` (`Minigame`): gemeinsamer Rahmen in Code (Leiste mit Timer/Punkten/Notizen, Intro, Ergebnis mit Note 1,0–5,0, Stress-Vignette). Während eines Minispiels steht die Uhr; Zeit und Belohnung werden beim Zurückkommen gebucht (`GameState.apply_minigame_result`).
* `scripts/minigames/drag_item.gd` (`DragItem`): Ding, das man mit der Maus ziehen kann.
* Wertung: Punkte × Faktor = Lernpunkte (Journal ×Lernbonus, Zimmer ×0,5, Küche ×0,6). 40 Lernpunkte = 1 Prüfungssicherheit (× `learn_factor`, also weniger bei hohem Stress). Aufräumen senkt Stress.
* Notizen: liegen unter dem Kram (Zimmer 3, Küche 4) und geben je +15 Punkte. In der Küche steigt pro Notiz der Multiplikator der Runde um 0,25. Jede gefundene Notiz erhöht dauerhaft den Lernbonus im Journal um 10 % (max. ×2).

## Leute (NPCs)
* `data/encounters.json`: alle Figuren, Story-Beats, Zufallsbegegnungen und Smalltalk (Erklärung der Schlüssel unter `_info` in der Datei). Neue Beats/Begegnungen nur dort eintragen.
* `scripts/encounters.gd` (Autoload `Encounters`): Beim Treffen einer Figur kommt zuerst der nächste Story-Beat, wenn sie dran ist und die Bedingungen erfüllt sind (gelbes „!“ über der Figur), sonst einmal pro Figur und Tag eine Zufallsbegegnung (gewichtet, geseedet aus Figur + Tag + Spielstand, also kein Neuwürfeln), sonst Smalltalk. Dialogbox unten, Uhr und Figur stehen solange. Effekte: Notizen, Lernpunkte, Prüfungssicherheit, Stress, Energie, Sättigung, Geld, Zeit.
* `scripts/npc.gd` (`Npc`, erbt von `Interactable`): Kapsel wie die Spielfigur in eigener Farbe. Reden mit E oder durch Anrempeln. Läuft draußen auf den Fußwegen, im Wohnheim entlang `patrol` (Mitbewohner Jonas zwischen Küche und Flur). Bleibt stehen, wenn man im Weg steht, und dreht nach 1,5 s um.
* `scripts/npc_spawner.gd` (Knoten `Pedestrians` in `outside.tscn`): Fußweg-Netz aus der JSON im Bereich `area` (Weg zwischen den Häusern), setzt alle Figuren mit `place = outside` darauf.
* Stress: Aktionen, Minispiele und Begegnungen verschieben zusätzlich eine Stimmung (`GameState.mood`), die mit 4 Punkten pro Spielstunde abklingt. So hält ein Effekt ein paar Stunden statt Sekunden.
* Spielstand in `GameState`: `story_index`, `story_seen`, `npc_last_met`, `encounter_seed`. Das HUD zeigt Stress, Lernpunkte, Notizen und Story-Fortschritt.

Maßstab: 1 Einheit = 1 Meter (siehe `docs/decisions/0029`).

## Grafik, Sound, Tests
* Grafikstufen Hoch/Mittel/Niedrig und „Grafik automatisch“ (Einstellungen): Software-Rendering startet auf Niedrig, unter 40 FPS stellt das Spiel eine Stufe herunter; 3D wird höchstens 900 px hoch gerendert (`docs/decisions/0049`).
* Musik und Sounds erzeugt `tests/make_audio.py` (nur Python-Standardbibliothek, eigene Arbeit, CC0, siehe `assets/audio/LICENSE.txt`): `python tests/make_audio.py`. Abgespielt über `scripts/audio.gd` (`Audio.play("click")`, `Audio.music("campus")`).
* Icon: `assets/ui/icon.aseprite` (32 px, Aseprite), als `icon.png` auf 256 px skaliert.
* Pixel-Icons (88 Stück, auf 16 px gezeichnet, im Sprite-Sheet 18 px mit Umrandung und 4 px Abstand, CC0): `python tests/make_icons.py` schreibt `assets/ui/icons.png` + `icons.json`, danach `tests/bake_campus.gd` neu laufen lassen; im Code `Icons.get_icon("mensa")`, `Icons.for_text(titel)`, `Icons.sprite3d(...)` (`scripts/ui/icons.gd`).
* Pixel-Schrift: Buchstaben als Text-Pixel in `tests/make_pixel_font.py`; nach Änderungen `python tests/make_pixel_font.py`, dann `--headless -s res://tests/build_pixel_font.gd` und `-s res://tests/build_theme.gd`. Schriftgrößen 12–19 = 2x, 20–27 = 3x usw. (immer ganze Pixel).
* Tests (headless): `res://tests/loop_smoke_test.tscn` (Spielablauf) und `-s res://tests/glyph_check.gd` (alle Zeichen im Spieltext sind in allen vier Varianten der Pixel-Schrift vorhanden; im Browser gibt es keine Ersatzschriften). Mit Fenster: `res://tests/menu_click_test.tscn` klickt jeden Menü-Button. Leistung: `res://tests/perf_bench.tscn` mit `--disable-vsync`.

## Build (Web)
Export-Preset „Web“ in `export_presets.cfg`: single-threaded, ohne PWA, `tests/*` und `addons/*` ausgeschlossen (Entscheidung `docs/decisions/0043`).

```
Godot_v4.7.2-stable_win64_console.exe --headless --path game-3-atmosphere --export-release "Web" build/web/index.html
```

Danach den Inhalt von `build/web/` (ohne Unterordner, `index.html` ganz oben) als `build/atmosphere-web.zip` packen. Diese Datei geht auf itch.io und an den Dozenten. Text und Einstellungen der itch.io-Seite inklusive bekannter Mängel: `itch_page.md`.

## Quellen
Gebäudeumrisse draußen abgeleitet aus Daten von © OpenStreetMap-Mitwirkende (ODbL), https://www.openstreetmap.org/copyright
