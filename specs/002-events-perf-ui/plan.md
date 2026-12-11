# Implementation Plan: Zufallsereignisse, Performance und UI

**Branch**: `002-events-perf-ui` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

## Summary

Drei Teile. **B (Performance)** und **C (Name + UI)** sind umgesetzt (siehe tasks.md, Messwerte unten).
**A (Zufallsereignisse)** ist geplant: ein Ereignis-Director als Erweiterung von `Encounters`, Inhalte in
`data/events.json`, Zustand in `GameState`, Anzeige über Handy (neue App „Nachrichten“, To-dos mit Frist),
HUD-Toast und Wochenbilanz.

## Technical Context

**Language/Version**: GDScript, Godot 4.7.2 (GL Compatibility), Web-Export single-threaded
**Storage**: Settings in `user://settings.cfg`; Spielstand weiterhin nur im Speicher
**Testing**: `tests/loop_smoke_test.tscn` (headless), `tests/perf_flow.tscn` und `tests/perf_bench.tscn` (mit Fenster), `tests/capture_screens.tscn`
**Performance Goals**: Campus < 100 000 Dreiecke/Bild, Rückkehr aus Minispiel < 100 ms (nativ), kein Shader-Hänger beim ersten Rausgehen

## Teil A – Zufallsereignisse (geplant)

### Datenmodell `data/events.json`

```json
{
  "_info": "...",
  "daily": [
    {"id": "mensa_pizza", "weight": 3, "days": [0,1,2,3], "text": "Mensa: Pizza-Tag! Essen kostet bis 14:00 nur die Hälfte.",
     "modifiers": {"food_price": 0.5}, "until": "14:00"},
    {"id": "feueralarm_b", "weight": 1, "days": [1,2,3], "requires": {"slot": "lecture"},
     "text": "Feueralarm in Gebäude B. Die Vorlesung heute fällt aus – Aufzeichnung kommt online.",
     "modifiers": {"lecture_closed": true}}
  ],
  "tasks": [
    {"id": "paket", "weight": 2, "text": "Paket an der Packstation abholen", "place": "packstation",
     "due": {"day_offset": 2, "time": "18:00"}, "minutes": 20,
     "reward": {"money": 0, "stress": -5}, "penalty": {"money": -15, "stress": 8, "text": "Paket geht zurück – 15 € Rücksendegebühr."}}
  ],
  "storylines": [
    {"id": "mitschrift", "title": "Die verlorene Mitschrift", "start_days": [0,1],
     "beats": [
       {"id": "fund", "speaker": "tim", "lines": ["..."], "choices": [
         {"text": "Behalten und lesen", "set": {"mitschrift": "behalten"}, "effects": {"notes": 1}},
         {"text": "Am Aushang abgeben", "set": {"mitschrift": "abgegeben"}, "effects": {"stress": -3}}]},
       {"id": "besitzerin", "speaker": "lena", "day_min": 2, "requires": {"choice": {"mitschrift": "abgegeben"}}, "lines": ["..."], "effects": {"points": 60}}
     ],
     "ending": {"text": "..."}}
  ]
}
```

### Ablauf

1. `GameState.reset_week()`: `events_rng.seed = encounter_seed`; zieht 2 Storylines (`week_storylines`).
2. `GameState.day_started` (08:00): `Encounters.roll_day(day)` zieht 1–2 `daily` (gewichtet, `days`,
   `requires`, nicht doppelt in der Woche) und ggf. eine neue Nebenaufgabe (max. 3 offen).
3. `GameState._advance()`: pro Spielstunde kleine Chance auf ein Tagsüber-Ereignis; Fristen von
   Aufgaben prüfen (verpasst → Strafe + Nachricht); `until`-Modifikatoren ablaufen lassen.
4. Storyline-Beats laufen über den bestehenden Story-Mechanismus der Figuren (gelbes „!“), aber mit
   `storyline`/`day_min`/`choice`; Entscheidungen als zweiter Button in der Dialogbox.
5. Orte für Aufgaben: neue `Interactable`-Stationen mit `task_id` (wie `MinigameTrigger`), nur aktiv
   bzw. markiert, solange die Aufgabe offen ist.
6. Anzeige: Handy-App „Nachrichten“ (Verlauf der Woche), To-dos mit Frist-Spalte, HUD-Toast
   „Neue Nachricht“ mit Vibration des Handy-Hinweises, Wochenbilanz-Abschnitt „Ereignisse“.

### Zustand in `GameState`

`events_today: Array`, `modifiers: Dictionary` (Name → {value, until}), `tasks: Array` ({id, due, state}),
`week_storylines: Array`, `story_choices: Dictionary`, `inbox: Array` ({day, time, text}).

### Erste Inhalte (Mindestumfang für Playtest 2)

* 10 Tagesereignisse (Mensa, Feueralarm, Bus fällt aus, Party nebenan, Sonne → Wiese, Regen, Prof krank,
  Bibliothek voll, Kaffeeautomat kaputt, Fachschaftsfrühstück).
* 6 Nebenaufgaben (Paket, Wäsche, Zusammenfassung zurück, Hiwi-Bewerbung, Mitbewohner-Einkauf, Fahrrad reparieren).
* 4 Storylines à 3 Beats (Mitschrift, Küchenkrieg, Erkältung, Nebenjob).

### Constitution Check

| Prinzip | Prüfung | Ergebnis |
| :--- | :--- | :--- |
| I. Keep It Simple | Kein neues Autoload, Director in `Encounters`, neue App im bestehenden Handy | ✅ |
| II. Every Option Has a Price | Aufgaben zeigen Zeit/Geld/Folgen vorher, Ereignisse ihre Wirkung | ✅ |
| III. Explainable Failure | Verpasste Aufgaben: Nachricht mit Grund + Bilanz-Zeile | ✅ |
| IV. Onboarding First | Erstes Ereignis Montag 08:00 erklärt „Nachrichten“ selbst | ✅ |
| V. Data in JSON | Alles in `data/events.json` | ✅ |

## Teil B – Performance (umgesetzt)

Ursachen (gemessen mit `tests/perf_bench.tscn`, RTX 3050, nativ):

| Ursache | Vorher | Nachher |
| :--- | :--- | :--- |
| Baumstämme `CylinderMesh` mit 64 Segmenten × 1080 | 829 000 Dreiecke | 6 Segmente |
| Crowd-Kapseln (~3 500 Dreiecke) × 90 | 311 000 | 8 Segmente |
| Fahrräder/Fahrer, NPC- und Spieler-Kapseln | ~150 000 | 12–16 Segmente |
| **Dreiecke pro Bild draußen** (mit Schattenpass) | **6,7 Mio.** | **47 000** |
| Campus bei jedem Betreten aus JSON gebaut (Triangulieren, Clippen) | ~110 ms | vorgebacken `scenes/campus_baked.scn` |
| JSON 4× pro Betreten geparst, Fußweg-Graph 2× gebaut, Parkplatzsuche | jedes Mal | einmal pro Sitzung (Cache) |
| Rückkehr aus Minispiel = Campus komplett neu laden | 378 ms | 58 ms (Level geparkt) |
| Wohnheim → Campus | 670 ms | 250 ms + Überblendung |
| Shader-Kompilierung beim ersten Rausgehen (Web: Sekunden) | im Spiel | im Ladeschirm (SubViewport-Vorwärmen) |
| HUD setzte jedes Bild Theme-Overrides (Relayout) | jedes Bild | nur bei Änderung |
| Web: MSAA 2×, Schattenkarte 4096, weiche Schatten | an | aus/2048/hart (`.web`-Overrides), Schatten 1 Split |

## Teil C – Name und UI (umgesetzt)

* Name **Fristlos** (Frist + fristlos: „ohne Vorwarnung“), Untertitel „Eine Woche Uni. Eine Abgabe.
  Und irgendwo dazwischen: du.“
* `scripts/ui/ui_style.gd` (`UiStyle`): Palette „Notizblock bei Nacht“, Schriften, Theme;
  `tests/build_theme.gd` speichert `assets/ui/theme.tres` (Projekt-Theme, gilt auch für Label3D).
* Schriften in `assets/fonts/`: Nunito (SIL OFL 1.1), Permanent Marker (Apache 2.0), Lizenzen daneben.
* Neu gestaltet: Hauptmenü (Titel, Haftnotiz, Karopapier), Steuerung (Tastenkappen), Einstellungen
  (echte Schalter statt Wartungs-Screen), Ladeschirm, HUD, Minispiel-Karten und -Leiste, Dialogbox,
  Handy-Apps, Wochenbilanz und 5,0-Stempel.
