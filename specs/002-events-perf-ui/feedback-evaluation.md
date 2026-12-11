# Auswertung Spieltest 1 (Zwischenstand 1)

* Quelle: `game-3-atmosphere/Spiel_105_Spieltest_Game3_Zwischenstand1.pdf` (4 Rückmeldungen)
* Datum der Auswertung: 2026-12-10
* Entscheidung dazu: `docs/decisions/0048-game3-playtest-1-feedback.md`

## Zahlen

| Frage | Fristlos | Schnitt aller Spiele | Lesart |
|---|---|---|---|
| Gefallen (1–5) | 3,0 | 3,4 | unter Schnitt, Streuung groß (2 / 1 / 5 / 4) |
| Thema (1–5) | 3,5 | 3,7 | Thema kommt an |
| Länge (1 = zu kurz, 5 = zu lang, 2,5 ideal) | **3,8** | 2,7 | **klar zu lang**, wichtigster Befund |

Die Ausreißer erklären sich gegenseitig: Wer das Ziel nicht verstanden hat (R1, R2), fand das Spiel zu lang und schlecht. Wer sich zurechtfand (R3, R4), mochte offene Welt, HKA-Karte und Minispiele. Der größte Hebel ist also **Orientierung + Kürze**, nicht neue Inhalte.

## Punkt für Punkt

Legende: **Ja** = umgesetzt in diesem Stand · **Teilweise** = Kern umgesetzt, Rest geplant · **Nein** = bewusst nicht (Begründung) · **Später** = sinnvoll, aber nicht jetzt.

### Ziel und Orientierung

| # | Rückmeldung (wer) | Entscheidung | Begründung / Umsetzung |
|---|---|---|---|
| 1 | Ziel unklar, Aufgabenliste / Tagesziele gewünscht (R1, R2) | **Ja** | HUD zeigt dauerhaft **„Nächstes Ziel“** (`GameState.current_objective`): offene Abgabe → nächster Stundenplan-Termin heute → erstes offenes To-do. Eine Zeile statt einer weiteren Liste: Keep It Simple, die volle Liste bleibt im Handy. |
| 2 | Abgabeort nicht gefunden, „Gebäude A“ sollte im Spiel stehen (R2) | **Ja** | Ein **Pfeil am Bildschirmrand** zeigt mit Metern zur Station des Ziels; in Räumen ohne die Station zur Tür. Deadline-Chip nennt „Geb. A“. |
| 3 | Standort auf der Karte fehlt (R3) | **Ja** | Pulsierender Ring + „Du“ auf der Karte (`Player._build_map_marker`), skaliert mit dem Zoom. |
| 4 | Einfluss der Aktivitäten auf den Fortschritt unklar (R1) | **Ja** | Prompt an jeder Station nennt jetzt die Wirkung („Prüfungssicherheit +, Stress -“), Minispiel-Ergebniskarte zeigte sie schon. |
| 5 | Stress, weil man nicht weiß, wohin (R4) | **Ja** | Folgt aus 1–3. |
| 6 | Zu viele Quests (R2) | **Ja** | To-dos von 9 auf **6 Durchgänge** gekürzt (Vorlesung 3→2, Lerngruppe 2→1, Lernjournal 2→1). |

### Tempo und Länge

| # | Rückmeldung (wer) | Entscheidung | Begründung / Umsetzung |
|---|---|---|---|
| 7 | Spiel viel zu lang, 16 min für Woche 1 (R2), Länge 3,8 | **Ja** | Weniger To-dos (6), alle Minispiele 5–15 s kürzer (Lernjournal 60→45, Vorlesung 45→35, Zimmer 40→35, Küche 45→40, Lerngruppe 55→50, Abgabe 45→40), schneller Laufen, „Routine“-Option (Punkt 10). Ziel: Woche in ~8–10 min. Mit 0047 ist ein Durchlauf ohnehin nur noch eine Woche. |
| 8 | Zeit vergeht zu schnell, solange man die Mechaniken lernt (R4) | **Ja** | Die Uhr startet erst mit dem **ersten Schritt**; HUD sagt das an. Wer zuerst liest, verliert nichts. |
| 9 | Tempo zu langsam, keine Dringlichkeit innerhalb eines Tages, Prüfungsdruck nicht spürbar (R1) | **Teilweise** | Widerspricht 8 nur scheinbar: Dringlichkeit kommt jetzt aus Zielen mit Uhrzeit („10:00 Analysis …“) und einem **Countdown** im Deadline-Chip („noch 4 Tage“ → „noch 3:20 h“). Mehr Druck im Tagesverlauf bringen seit 0050 die Zufallsereignisse und Nebenaufgaben mit Fristen (z. B. „Mail an den Prof bis 20:00“). Uhr nicht beschleunigt, weil R4 das Gegenteil wollte. |
| 10 | Gleiche Minispiele mehrmals (3× Memory, Kleidung) nerven (R2), Minispiele repetitiv (R3) | **Ja** | **Routine [R]**: Ein schon gespieltes Minispiel lässt sich ohne Spielen erledigen, für 70 % des eigenen Rekords. Wer Spaß hat, spielt; wer nicht, verliert nur etwas Punkte. Kostet so viel Spielzeit wie ein Durchgang (Preis für die Option). Nicht für die Abgabe, die ist der Höhepunkt der Woche. |
| 11 | Spieltests und Minispiele kürzen (R2) | **Ja** | Siehe 7. Für Spieltest 2 empfehlen wir außerdem einen Hinweis „spielt bis Mittwoch“, falls die Zeit knapp ist. |
| 12 | Figur läuft zu langsam (R3) | **Ja** | Gehen 3,5 → 4,3 m/s, Sprint 6 → 7 m/s. Nicht mehr, sonst wird der 1:1-Campus zu klein und Wege verlieren ihren Preis. |

### Bugs

| # | Rückmeldung (wer) | Entscheidung | Begründung / Umsetzung |
|---|---|---|---|
| 13 | Zurück-Knopf im Handy geht oft nicht, Buttons verbuggt (R2) | **Ja** | Ursache gefunden: Der fokussierte Handy-Button hat Tab als „Fokus weiter“ verschluckt, bevor das Handy es sah (`_unhandled_input`). Jetzt `_input`. Esc schließt außerdem die Karte. |
| 14 | Toilette spammen bis 0 % Stress (R2) | **Ja** | Entspannende Aktionen wirken bei Wiederholung innerhalb von 3 Spielstunden nur noch 100 / 50 / 20 / 0 %; Prompt zeigt das vorher an („gerade erst gemacht“). Beide WCs zählen zusammen (gleicher Titel). |
| 15 | Treppen-Animation verbuggt / unnatürlich (R1) | **Teilweise** | Treppenhaus und Eingang sind Portale (Sprung 4. OG → draußen). Der harte Schnitt wirkte wie ein Bug; seit dem Performance-Stand blendet jeder Wechsel kurz über Schwarz. Eine echte Lauf-Animation durchs Treppenhaus: **Nein**, viel Aufwand für einen Moment, der 2 Spielminuten dauert. |
| 16 | Kollisionsphysik verbesserbar (R3) | **Später** | Ohne konkrete Stelle nicht reproduzierbar. Im Spieltest 2 gezielt fragen, wo man hängen blieb; dann gezielt Kollider anpassen statt pauschal. |

### Inhalt und Stil

| # | Rückmeldung (wer) | Entscheidung | Begründung / Umsetzung |
|---|---|---|---|
| 17 | Minispiele nicht spannend, Küche und Zimmer zu ähnlich (R2) | **Teilweise, anders umgesetzt** | Routine (10) nimmt den Zwang, beide oft zu spielen. Statt das Küchen-Minispiel umzubauen, gibt es seit 0050 **zwei neue, andersartige Minispiele**: Mensa (Reaktion, Fließband) und Mail an den Prof (Tippen). Beide sind an Zufallsereignisse gebunden, kommen also nicht jede Woche gleich vor. Zimmer und Küche bleiben vorerst ähnlich. Außerdem zeigen alle Gegenstände jetzt Pixel-Icons statt Textkarten. |
| 18 | Schwierigkeit der Minispiele uneinheitlich (R3) | **Später** | Ohne Messung riskant. Wir loggen Rekorde pro Minispiel im Spieltest 2 und gleichen `par_score` danach an. |
| 19 | Keine Atmosphäre, kein Stil (R2) | **Ja** | UI-Stil, Schriften und Name „Fristlos“ (0046). Neu: eigene Musik (ruhiger Lo-Fi-Loop auf dem Campus, schnellerer Loop in Minispielen) und 13 Sounds, selbst per Skript synthetisiert, also ohne Lizenzfragen (0049); Wecker-Icon in Aseprite gezeichnet. |
| 20 | Performance und Ladezeiten schlecht, Vollbild halbiert FPS (R4) | **Ja** | 0045: 6,7 Mio. auf 47 Tsd. Dreiecke, vorgebackener Campus, Ladebildschirm. 0049: Grafikstufen Hoch/Mittel/Niedrig, automatische Absenkung bei < 40 FPS, Software-Rendering startet auf Niedrig, 3D höchstens 900 px hoch (Vollbild-Problem), Schatten im Web standardmäßig aus. |
| 21 | Offene Welt, HKA-Karte, Minispiele, Aufgaben gefallen (R3, R4); „Guter Name“ (R4) | **Beibehalten** | Stärken bleiben unverändert. Der Name bekommt eine erste positive Rückmeldung (offene Frage in 0046). |

## Was wir im Spieltest 2 messen

* Zeit bis zur ersten Station (Ziel: < 1 min) und Dauer einer Woche (Ziel: 8–10 min).
* Länge-Wert näher an 2,5.
* Wie oft „Routine“ genutzt wird (wird sie immer genutzt, sind die Minispiele das Problem, nicht ihre Anzahl).
* Wo Spieler hängen bleiben (Kollision, Punkt 16).
