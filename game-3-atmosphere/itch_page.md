# itch.io-Seite: Game 3 Demo (Playtest 1)

Text und Einstellungen für die Projektseite auf itch.io. Build: `build/atmosphere-web.zip`
(gleiche Datei geht an den Dozenten). Entscheidung: `docs/decisions/0043`.

## Einstellungen auf itch.io

| Feld | Wert |
| :--- | :--- |
| Title | Fristlos – Demo |
| Kind of project | HTML |
| Upload | `atmosphere-web.zip`, Haken bei „This file will be played in the browser“ |
| Viewport dimensions | 1280 × 720 |
| Embed options | „Fullscreen button“ an, „Automatically start on page load“ aus (Klick zum Starten), „Mobile friendly“ aus |
| SharedArrayBuffer support | aus (der Build ist single-threaded und braucht es nicht) |
| Classification | Games · Genre: Simulation · Tags: university, student, stress, top-down, 3D, singleplayer |
| Visibility | Restricted oder Draft bis zum Playtest, dann Public bzw. per Link |

## Beschreibung (zum Einfügen)

**Fristlos** – eine Woche Uni. Eine Abgabe. Und irgendwo dazwischen: du.

Erstes Semester, Wohnheim 17F. Am Freitag wartet das Finale der Woche, und welches, entscheidet der Zufall: ein Übungsblatt, eine Zwischenklausur oder Mietschulden plus ein Testat, das du nicht vergeigen darfst. Geh in Vorlesungen, triff deine Lerngruppe, führ dein Lernjournal, räum auf, iss in der Mensa, schlaf. Und dann kommt alles anders: Party im 3. OG, Pizza-Tag, der Prof hat eine Rückfrage, dein Paket liegt an der Packstation. Jonas plant eine Party, Tim bietet dir alte Lösungen an – deine Entscheidungen haben Folgen. Jede Woche läuft anders. Jede Aktion kostet Zeit, und was du nicht wiederholst, vergisst du langsam wieder. Je sicherer du dich fühlst, desto leichter wird das Finale.

Unser Hochschul-Campus und das Wohnheim sind 1:1 nach OpenStreetMap nachgebaut (© OpenStreetMap-Mitwirkende, ODbL).

Dies ist die **Demo für den zweiten Playtest** (Greybox-Figuren, eigene Musik und Sounds). Eine Woche dauert etwa 8–12 Minuten. Oben links steht immer dein **nächstes Ziel**, ein gelber Pfeil zeigt den Weg.

### Steuerung

| Taste | Aktion |
| :--- | :--- |
| WASD / Pfeiltasten | Laufen |
| Shift | Rennen |
| E / Leertaste | Interagieren, reden, weiter |
| Tab | Handy: Nachrichten, To-dos, Stundenplan, Karte, Kontakte, Mail |
| M | Karte an/aus (Maus ziehen = verschieben) |
| Mausrad | Zoom |
| Maus | Minispiele |
| Esc | Zurück / Intro überspringen / Karte schließen |
| R | Minispiel-Intro: „Routine“ (ohne Spielen erledigen, 70 % deines Rekords) |

Tipp: Wenn die Tasten nicht reagieren, einmal ins Spielfenster klicken.

### Bekannte Mängel

* Greybox-Optik für Figuren und Gebäude.
* Kein Speicherstand: Neu laden im Browser setzt alles zurück.
* Gespielt wird nur Montag bis Freitag, das Wochenende fehlt noch.
* Uni-Gebäude kann man nicht betreten; Vorlesung, Lerngruppe und Abgabe sind Vollbild-Minispiele an den Eingängen. Die meisten anderen Türen sagen „Hier wird noch gearbeitet“.
* Balancing ist ein erster Wurf: Uhrtempo, Schwierigkeit der Minispiele und das Vergessen werden mit euren Daten angepasst.
* Nur Tastatur und Maus, keine Touch- oder Controller-Steuerung.
* Erster Ladevorgang ca. 11 MB (entpackt 41 MB). Das Spiel stellt die Grafik selbst herunter, wenn es ruckelt (Einstellungen: „Grafik automatisch“, „Grafikstufe“ Hoch/Mittel/Niedrig). Mit „FPS anzeigen“ siehst du die Bildrate - schreib sie gern in den Feedbackbogen.
* Einige Beschriftungen können sich bei bestimmten Zoomstufen noch überlappen.
* Wenig Story-Inhalt (7 Story-Begegnungen, einige Zufallsbegegnungen, 19 Zufallsereignisse, 5 Nebenaufgaben, 5 Storylines, 3 Wochenfinale).

### Was wir bis zu den nächsten Tests angehen

* Speichern im Browser, damit die Woche einen Reload überlebt.
* Wochenende und weitere Wochenfinale.
* Einstellungen: Lautstärke, Spieltempo, Tastenbelegung.
* Erste Assets für Figur, Zimmer und Campus.
* Ereignisketten, Jobs, Fahrrad.
* Balancing anhand eures Feedbacks und Performance im Außenbereich.
* Balancing von Miete, Lohn und Klausur anhand eurer Daten.

### Technische Hinweise

* Empfohlen: aktueller Chrome, Edge oder Firefox am Laptop/PC mit **aktivierter Hardwarebeschleunigung** (Browser-Einstellungen > System). Ohne sie startet das Spiel automatisch auf der Grafikstufe „Niedrig“.
* Nach „Neues Spiel“ bereitet ein Ladeschirm Wohnheim und Campus vor (ein paar Sekunden). Bitte warten, nicht neu laden. Meldet der Browser „Seite reagiert nicht“, auf **Warten** klicken.

**Danke fürs Testen! Bitte füllt danach den Feedbackbogen aus.**

Kartendaten (Gebäude, Wege, Bäume) abgeleitet aus © OpenStreetMap-Mitwirkende, verfügbar unter der Open Database License (ODbL): https://www.openstreetmap.org/copyright – die abgeleiteten Kartendaten im Spiel stehen ebenfalls unter der ODbL.
