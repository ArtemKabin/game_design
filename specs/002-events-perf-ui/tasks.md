# Tasks: Zufallsereignisse, Performance und UI

Pfade relativ zu `game-3-atmosphere/`.

## Teil B: Performance (Playtest-1-Feedback „Ladezeit und Lag“)

- [x] T001 Benchmarks `tests/perf_bench.tscn` (Ladezeit, Dreiecke, Draw Calls) und `tests/perf_flow.tscn` (Menü → Wohnheim → Campus → Minispiel → zurück)
- [x] T002 Segmentzahlen von Bäumen, Crowd, Fahrrad, Fahrer, NPC und Spieler senken (6,7 Mio. → 47 000 Dreiecke)
- [x] T003 Campus vorbacken: `tests/bake_campus.gd` → `scenes/campus_baked.scn`; `site.gd` baut nur noch, wenn nichts gebacken ist; `site_building.gd` findet Stub und Teile selbst
- [x] T004 `SitePaths`: JSON und Fußweg-Graphen einmal pro Sitzung; Fußgängerliste einmal pro Physik-Frame
- [x] T005 `traffic.gd`: freie Parkplätze einmal pro Sitzung suchen
- [x] T006 `crowd.gd`: ferne Leute nur jedes 4. Bild neu setzen, versteckte nur einmal
- [x] T007 `room_view.gd`: Sichtrechteck einmal pro Refresh
- [x] T008 `GameState`: Level während Minispielen parken (versteckt, pausiert, `disable_3d`) statt neu laden; Smoke-Test-Check
- [x] T009 HUD: nur Geändertes setzen; FPS-Anzeige (Einstellung)
- [x] T010 Ladeschirm mit Shader-Vorwärmen im SubViewport (ersetzt 001/T025, T026)
- [x] T011 Schatten 1 Split, 60 m; Web-Overrides: MSAA aus, Schattenkarte 2048, harte Schatten
- [x] T012 Einstellungen Schatten, Kantenglättung, Vollbild, FPS (`user://settings.cfg`)
- [x] T013 Überblendung bei Türen (`GameState.travel`)
- [ ] T014 Web-Build im Browser auf einem schwachen Laptop messen (FPS-Anzeige an), Werte in `itch_page.md`

## Teil C: Name und UI

- [x] T015 Name „Fristlos“ in `project.godot`, Menü, Boot-Farbe
- [x] T016 Schriften Nunito + Permanent Marker mit Lizenzen in `assets/fonts/`
- [x] T017 `scripts/ui/ui_style.gd` + `tests/build_theme.gd` → `assets/ui/theme.tres` als Projekt-Theme
- [x] T018 Hauptmenü, Steuerung, Einstellungen, Ladeschirm neu; OSM-Zeile im Menü (001/T024)
- [x] T019 HUD, Minispiel-Rahmen, Dialogbox, Handy, Wochenbilanz im neuen Stil
- [ ] T020 Name im Team bestätigen; itch.io-Titel und Seite umstellen, neuen Build hochladen

## Teil A: Zufallsereignisse (geplant)

### Grundlagen
- [x] T021 `data/events.json` mit Schema (`daily`, `tasks`, `storylines`) und `_info`
- [x] T022 `GameState`: `events_today`, `modifiers`, `tasks`, `week_storylines`, `story_choices`, `inbox`; Reset in `reset_week()`; geseedeter RNG
- [x] T023 `Encounters`: Laden von events.json, gewichtete geseedete Ziehung mit `requires`/`days`/ohne Doppelte

### US1 – Tagesereignisse (P1)
- [x] T024 `roll_day()` an `day_started` (08:00), 1–2 Ereignisse; Tagsüber-Chance in `_advance()` (nicht in Minispiel/Dialog/Handy)
- [x] T025 Modifikatoren anwenden und ablaufen lassen (`food_price`, `lecture_closed`, Energie nachts, …) an den Stellen, die sie lesen (Interactable-Preise, MinigameTrigger-Sperre)
- [x] T026 Handy-App „Nachrichten“ + HUD-Toast „Neue Nachricht“
- [x] T027 10 Tagesereignisse schreiben

### US2 – Nebenaufgaben (P1)
- [x] T028 Aufgaben ziehen (max. 3 offen), Frist prüfen in `_advance()`, Strafe + Nachricht bei Versäumnis
- [x] T029 `TaskSpot` (erbt `Interactable`): Ort einer Aufgabe, nur aktiv/markiert solange offen; Kartenlabel
- [x] T030 To-dos im Handy: Nebenaufgaben mit Frist, Ort, Folgen
- [x] T031 6 Nebenaufgaben + Orte (Packstation, Waschraum, …)

### US3 – Storylines (P2)
- [x] T032 2 Storylines pro Woche ziehen; Beats mit `day_min`, `requires.choice`
- [x] T033 Dialogbox: Entscheidungen (2 Buttons), Wahl in `story_choices`
- [x] T034 4 Storylines à 3 Beats schreiben

### Abschluss
- [x] T035 Wochenbilanz: Abschnitt „Ereignisse dieser Woche“ (Aufgaben erledigt/verpasst, Storyline-Ausgänge)
- [x] T036 Smoke-Test: Ziehung geseedet und wiederholbar, Frist verpasst → Strafe, Storyline-Wahl wirkt
- [x] T037 Entscheidung in `docs/decisions/`, README, Intro-Text an „eine Woche“ anpassen (offene Frage Klausur klären)

## Spieltest-1-Feedback (Auswertung: feedback-evaluation.md, Entscheidung 0048)

- [x] F01 HUD „Nächstes Ziel“ (`GameState.current_objective`) + Pfeil mit Entfernung zur Station / Tür
- [x] F02 Kartenmarker „Du“ in der Kartenansicht
- [x] F03 Deadline-Countdown im HUD; Uhr startet mit dem ersten Schritt
- [x] F04 To-dos 9 → 6 Durchgänge, Minispiele 5–15 s kürzer, Laufen 4,3 m/s
- [x] F05 „Routine [R]“: Minispiel ohne Spielen für 70 % des Rekords (nicht Abgabe)
- [x] F06 Entspannung nutzt sich ab (100/50/20/0 % in 3 Spielstunden), Prompt zeigt es
- [x] F07 Handy: Tab/Esc in `_input` (Zurück-Bug), Esc schließt Karte
- [x] F08 Wirkung jeder Station im Prompt
- [x] F09 Smoke-Test: Uhr wartet, Abnutzung, Ziel Montag, Routine
- [x] F10 Sound/Musik: selbst synthetisiert (`tests/make_audio.py`, CC0), `Audio`-Node unter GameState, Einstellungen Musik/Sounds
- [x] F12 Grafikstufen + Auto-Absenkung + Software-Renderer-Erkennung + 3D-Höhendeckel (0049)
- [x] F13 Glyph-Check-Test (`tests/glyph_check.gd`), Wecker-Icon (Aseprite)
- [ ] F14 Web-Build im Browser auf einem Laptop ohne Grafikkarte prüfen (FPS, Ladezeit)
- [ ] F11 Spieltest 2: Wochendauer, Routine-Nutzung, Hängenbleiben messen; danach `par_score` angleichen

## Dependencies

- T021–T023 vor US1–US3. US2 nutzt die Nachrichten-App aus T026. US3 nutzt T024 (Auslöser) und T028 (Aufgaben aus Beats).

## Stand 2026-12-10 (Entscheidung 0050)

Anders umgesetzt als geplant:

* T021–T023: Schema `morning` / `daytime` / `tasks` statt `daily` / `tasks` / `storylines`. Logik und Zustand stecken in einem eigenen Node `EventDirector` (`scripts/events.gd`) unter GameState, nicht in `Encounters` und nicht als Felder in `GameState`. Grund: GameState ist schon über 800 Zeilen lang, und so lässt sich das System mit einem Aufruf zurücksetzen (keine neue Autoload).
* T027: 14 Morgen- und 5 Tagsüber-Ereignisse statt 10.
* T031: 5 Nebenaufgaben statt 6 (Paket, Mail an den Prof, Mensa mit Lena, Wäsche, Hiwi-Bewerbung). Zwei davon sind neue Minispiele (Mensa, Mail).
* T035: In der Wochenbilanz steht eine Zeile in der Tabelle statt eines eigenen Abschnitts, weil der Platz bei 720p sonst nicht reicht. Die Details stehen im Handy unter Nachrichten und To-dos.

Noch offen: T014/F14 (Browser-Messung), T020 (Name bestätigen).

- [x] T038 Minispiel „Mensa“ (Fließband, Bestellzettel; Sättigung, Geld, Pizza-Tag halber Preis) + Station an der Mensa Moltke
- [x] T039 Minispiel „Mail an den Prof“ (Tippen, Umlaute als a/o/u, aus dem Handy gestartet)
- [x] T040 Handy: 6 Apps mit Icons, ungelesene Nachrichten im Handy und im HUD-Hinweis
- [x] T041 Pixel-Icon-Atlas (88 Icons, `tests/make_icons.py`) für HUD, Prompts, Stationen in der Welt, Minispiel-Gegenstände
- [x] T042 Menü-Buttons „Steuerung“/„Einstellungen“ reparieren + `tests/menu_click_test.tscn`

## Stand 2026-12-10, zweite Runde (Entscheidung 0051)

* T032–T034 umgesetzt, aber anders: 5 Storylines mit 2–4 Abschnitten statt 4 mit genau 3; Entscheidungen in der bestehenden Dialogbox (`Encounters.ask`) statt einer neuen.
* T037 entschieden: keine Klausur nach drei Wochen, keine Klausurpunkte. Stattdessen ein zufälliges Wochenfinale.

- [x] T043 Wochenfinale aus `week.json` „finales“ ziehen (Abgabe, Zwischenklausur, Miete + Testat), Intro/HUD/Handy/Ziel/Stundenplan/To-dos daraus
- [x] T044 Miete im Handy überweisen, Ausgang passed/missed/failed/debt, Wochenbilanz und Stempel je Ausgang
- [x] T045 Nebenjob Mensa-Ausgabe (11–15 Uhr, 15–30 €), Öffnungszeiten für Mensa und Job
- [x] T046 Klausurpunkte und `EXAM_LOOPS` entfernen; Smoke-Test für Finale, Miete und Storylines

