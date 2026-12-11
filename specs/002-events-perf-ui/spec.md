# Feature Specification: Zufallsereignisse, Performance und UI („Fristlos“)

**Feature Branch**: `002-events-perf-ui`
**Created**: 2026-12-10
**Status**: Teil B und C umgesetzt, Teil A (Zufallsereignisse) geplant
**Input**: „Wir planen das Spiel etwas um. Das Game ist faktisch vorbei nach einer Ingame-Woche, aber es sollten je Woche und Tag immer Random Events kommen, z. B. Random Storylines, random Dinge, die man abschließen muss usw. Nach dem ersten Gametest wurde die Performance angeprangert: lange Ladezeit und Lag. Außerdem einen Namen fürs Game und die Schrift-UI mit Assets richtig ersetzen (Schrift, Buttons usw.).“

## Neuausrichtung

Ein Durchlauf von *Fristlos* ist **genau eine Spielwoche** (Montag bis Freitag, Abgabe Freitag 18:00).
Danach ist das Spiel vorbei: Wochenbilanz, Note, zurück ins Menü. Wiederspielwert kommt nicht mehr
aus weiteren Wochen, sondern daraus, dass **jede Woche und jeder Tag anders verläuft**:
zufällige Tagesereignisse, Nebenaufgaben mit Frist und mehrtägige Storylines, aus Pools gezogen.

## User Scenarios & Testing *(mandatory)*

### User Story 1 – Jeder Tag bringt etwas Neues (Priority: P1)

Jeden Morgen um 08:00 (und ab und zu tagsüber) passiert etwas, das der Spieler nicht vorhersehen
kann: Die Mensa hat Aktionstag, in Gebäude B ist Feueralarm, der Mitbewohner feiert bis 3 Uhr,
der Bus fällt aus. Das Ereignis kommt als Nachricht aufs Handy und verändert den Tag
(Preise, Öffnungszeiten, Stats, Termine).

**Why this priority**: Ohne Abwechslung ist die Woche nach einem Durchlauf auswendig gelernt;
das Ereignis ist der kleinste Baustein, auf dem Aufgaben und Storylines aufsetzen.

**Independent Test**: Zwei neue Spiele mit verschiedenem Seed starten → am Montag 08:00 kommt je
eine Handy-Nachricht, die Ereignisse unterscheiden sich, ihre Wirkung steht in der Nachricht.

**Acceptance Scenarios**:

1. **Given** ein neuer Tag beginnt, **When** 08:00 erreicht ist, **Then** werden 1–2 Tagesereignisse
   aus dem Pool gezogen (gewichtet, Bedingungen erfüllt, nicht zweimal in derselben Woche) und als
   Nachricht mit Vibration/Toast gezeigt.
2. **Given** ein Ereignis mit Wirkung (z. B. „Mensa –50 % bis 14:00“), **Then** nennt die Nachricht
   Wirkung und Dauer in Zahlen (Every Option Has a Price) und die Wirkung endet zur genannten Zeit.
3. **Given** derselbe Spielstand-Seed, **When** der Tag neu geladen wird, **Then** kommt dasselbe
   Ereignis (kein Neuwürfeln durch Neuladen).
4. **Given** ein Zufallsereignis tagsüber (Chance pro Spielstunde), **Then** kommt es nie während
   Minispiel, Dialog oder Handy, sondern danach.

---

### User Story 2 – Dinge, die man abschließen muss (Priority: P1)

Neben den festen Wochenzielen tauchen Nebenaufgaben mit Frist auf: „Paket bei der Packstation
abholen bis Do 18:00“, „Lena ihre Zusammenfassung zurückgeben bis Mi“, „Wäsche waschen, bevor
nichts Sauberes mehr da ist“, „Hiwi-Bewerbung bis Fr 12:00 in Gebäude A einwerfen“.
Sie stehen im Handy unter To-dos mit Frist, Ort und Belohnung/Strafe.

**Why this priority**: Aufgaben mit Frist erzeugen den Zeitdruck, um den es im Spiel geht
(Atmosphäre: Uni-Stress), und zwingen zu Entscheidungen gegen das Lernen.

**Independent Test**: Spiel starten, eine Nebenaufgabe annehmen, am Ort mit E erledigen → To-do
abgehakt, Belohnung gebucht; eine zweite verstreichen lassen → Strafe gebucht, in der Bilanz
mit Grund genannt.

**Acceptance Scenarios**:

1. **Given** eine neue Nebenaufgabe, **Then** erscheint sie in To-dos mit Frist, Ort, Kosten
   (Spielzeit/Geld) und Folge bei Erfolg und Versäumnis; der Ort ist auf der Karte markiert.
2. **Given** höchstens 3 offene Nebenaufgaben, **When** eine vierte käme, **Then** wartet sie.
3. **Given** eine Aufgabe ist erledigt, **Then** wird sie abgehakt und die Belohnung gebucht.
4. **Given** die Frist ist vorbei, **Then** gilt sie als verpasst, die Strafe wird gebucht und
   eine Nachricht erklärt warum (Explainable Failure).
5. **Given** die Woche endet, **Then** listet die Wochenbilanz alle Nebenaufgaben: erledigt,
   verpasst, mit Wirkung in Zahlen.

---

### User Story 3 – Zufällige Storylines über mehrere Tage (Priority: P2)

Jede Woche starten 2 von mehreren Storylines (z. B. „Die verlorene Mitschrift“, „Küchenkrieg im
Wohnheim“, „Erkältung im Anmarsch“, „Nebenjob im Café“, „Lerngruppen-Drama“). Eine Storyline hat
3–4 Beats an verschiedenen Tagen, mit Entscheidungen (2 Antworten), die spätere Beats ändern.
Sie endet spätestens Freitag.

**Why this priority**: Gibt der Woche einen erzählten Bogen, der bei jedem Durchlauf anders ist.
Baut auf US1 (Auslöser) und US2 (Aufgaben aus Beats) auf.

**Independent Test**: Neues Spiel → bis Mittwoch spielen → im Handy „Nachrichten“ stehen Beats
aus genau 2 Storylines; eine Entscheidung am Dienstag ändert den Beat am Donnerstag.

**Acceptance Scenarios**:

1. **Given** ein neues Spiel, **Then** werden 2 Storylines gezogen (geseedet); eine startet Mo/Di,
   die zweite Di/Mi.
2. **Given** ein Beat mit Entscheidung, **When** der Spieler wählt, **Then** wird die Wahl gespeichert
   und spätere Beats lesen sie (`requires: {"choice": ...}`).
3. **Given** ein Beat verlangt eine Figur oder einen Ort, **Then** zeigt die Figur das gelbe „!“
   bzw. der Ort eine Markierung, bis der Beat gespielt ist.
4. **Given** Freitag 18:00, **Then** sind alle Storylines abgeschlossen oder werden mit einem
   Abschluss-Satz in der Bilanz beendet.

---

### User Story 4 – Kein Lag, kurze Ladezeit (Priority: P1) ✅

Playtest 1: lange Ladezeit, Hänger beim ersten Betreten des Campus und Ruckeln draußen.

**Acceptance Scenarios**:

1. **Given** „Neues Spiel“, **Then** zeigt ein Ladeschirm Fortschritt, lädt Wohnheim und Campus
   und kompiliert ihre Shader vor (kein Hänger beim ersten Rausgehen).
2. **Given** ein Minispiel endet, **Then** ist man sofort zurück (Level bleibt geparkt, kein Neuaufbau).
3. **Given** der Campus, **Then** werden pro Bild unter 100 000 Dreiecke gezeichnet (vorher 6,7 Mio.).
4. **Given** die Einstellungen, **Then** lassen sich Schatten, Kantenglättung, Vollbild und eine
   FPS-Anzeige umschalten; die Wahl wird im Browser gespeichert.

---

### User Story 5 – Name und echte UI (Priority: P1) ✅

1. **Given** das Spiel startet, **Then** heißt es „Fristlos“ (Menü, Fenstertitel, itch.io).
2. **Given** jede UI, **Then** nutzt sie die Schriften Nunito (Text) und Permanent Marker (Titel,
   Noten) und gestaltete Buttons (Primär-Button in Textmarker-Gelb, Hover, Druck, Fokus).
3. **Given** das Hauptmenü, **Then** steht unten die OSM-Namensnennung.

## Requirements *(mandatory)*

- **FR-001**: Ereignisse, Nebenaufgaben und Storylines liegen in `data/events.json` (Constitution V).
- **FR-002**: Ziehung geseedet aus `GameState.encounter_seed` + Tag; nichts wird durch Neuladen neu gewürfelt.
- **FR-003**: Jedes Ereignis nennt seine Wirkung in Zahlen, bevor oder während sie greift.
- **FR-004**: Höchstens 2 Tagesereignisse pro Tag, 3 offene Nebenaufgaben, 2 Storylines pro Woche.
- **FR-005**: Uhr und Ereignisse stehen in Minispiel, Dialog und Handy.
- **FR-006**: Wochenbilanz listet Ereignisse, Aufgaben (erledigt/verpasst) und Storyline-Ausgänge.
- **FR-007**: Keine neuen Autoloads: Logik als Erweiterung von `Encounters`, Zustand in `GameState`.

## Success Criteria

- **SC-001**: Zwei Durchläufe hintereinander haben mindestens 60 % unterschiedliche Ereignisse.
- **SC-002**: Playtester nennen im Feedbackbogen „Zufall/Abwechslung“ als positiv; „Lag“ wird
  nicht mehr als Hauptproblem genannt.
- **SC-003**: Web-Build: Campus betreten ohne „Seite reagiert nicht“, Rückkehr aus Minispielen
  ohne sichtbaren Ladehänger.

## Offene Fragen

- Klausur „nach 3 Wochen“ und Klausurpunkte passen nicht mehr zu „ein Durchlauf = eine Woche“.
  Vorschlag: Klausurpunkte werden zum Highscore über Durchläufe, Intro-Text „in drei Wochen“ bleibt
  als Druck im Hintergrund. Teamentscheidung nötig.
- Wochenende (Sa/So) spielbar oder nur als Abschluss-Text?
- Name „Fristlos“ ist ein Vorschlag (Wortspiel Frist/fristlos); im Team bestätigen.
