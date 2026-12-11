# Game 3: Fristlos – Entscheidungsprotokoll

Stand: 10.12.2026 · Spieltest Zwischenstand 1 (4 Rückmeldungen) und alle Änderungen danach

Das Team ist alle Rückmeldungen aus dem ersten Spieltest durchgegangen und hat zu jedem Punkt entschieden, ob und wie er umgesetzt wird. Teil A ordnet jedem Feedback die daraus folgenden Änderungen zu. Teil B listet getrennt davon die Änderungen, die nicht aus dem Feedback kommen. Teil C sammelt alles, was geplant, aber noch nicht oder anders als geplant umgesetzt ist. Die technischen Einzelentscheidungen stehen in den englischen Decision Records 0045 bis 0053 im selben Ordner.

**Status:** Umgesetzt · Teilweise (Kern umgesetzt, Rest geplant) · Anders umgesetzt (Ziel erreicht, aber auf anderem Weg als zuerst geplant) · Geplant (noch nicht gebaut) · Verworfen (bewusst nicht, mit Begründung)

## Bewertungen

| Frage | Fristlos | Schnitt aller Spiele |
|---|---|---|
| Gefallen (1 = gar nicht, 5 = sehr gut) | 3,0 | 3,4 |
| Thema getroffen (1–5) | 3,5 | 3,7 |
| Länge (1 = zu kurz, 5 = zu lang, 2,5 ideal) | **3,8** | 2,7 |

Die Werte streuen stark (Gefallen 2 / 1 / 5 / 4). Wer das Ziel nicht verstanden hat (Rückmeldung 1 und 2), fand das Spiel zu lang und schlecht. Wer sich zurechtfand (Rückmeldung 3 und 4), mochte die offene Welt, die HKA-Karte und die Minispiele. Der größte Hebel ist deshalb **Orientierung und Kürze**, nicht mehr Inhalt.

# Teil A: Feedback und resultierende Änderungen

## Positives Feedback

> „Mir hat die Grundidee des Spiels gut gefallen. Das Thema Prüfungsphase und der Alltag als Student sind sehr relatable […]. Außerdem waren die Steuerung und die grundlegenden Spielmechaniken intuitiv.“ (R1)

**Beibehalten.** Steuerung und Grundmechanik (Werte Energie, Sättigung, Prüfungssicherheit, Stress; Aktionen kosten Zeit) bleiben unverändert. Neue Funktionen nutzen dieselben Tasten (E, Tab, M, R).

> „Ich finde die Idee sehr interessant, das ganze HKA Gelände in ein game umzuwandeln.“ (R2) · „Sehr cool, dass es die HKA als Map benutzt, nette kleine Minigames für die unterschiedlichen Aktionen“ (R4) · „Das es Open-World ist hat mir gut gefallen, Die Tasks und Interaktionen fand ich auch gut.“ (R3)

**Beibehalten.** Der Campus aus OpenStreetMap-Daten bleibt die Grundlage. Neue Orte (Mensa-Station, Packstation, Briefkasten an Gebäude A) wurden an echte Stellen der Karte gesetzt.

> „Es war stressig, aber ich glaube das war das Ziel, also gut gemacht.“ (R3) · „Guter name btw“ (R4)

**Beibehalten.** Der Stress soll aus Zeitdruck und Abwägung kommen, nicht aus Orientierungslosigkeit (siehe A.1). Der Name „Fristlos“ hat damit eine erste positive Rückmeldung; die Bestätigung im Team steht noch aus (Teil C).

## A.1 Ziel und Orientierung

> „Teilweise war mir nicht ganz klar, was genau mein Ziel im Spiel ist und welche Aufgaben ich erledigen sollte. Ich hätte mir beispielsweise eine Aufgabenliste oder konkretere Tagesziele gewünscht […]. Zwar gibt es verschiedene Aktivitäten und Interaktionen, allerdings war nicht immer ersichtlich, welchen Einfluss diese auf den Spielfortschritt haben.“ (R1)

> „Dazu habe ich auch teilweise die Mission nicht verstanden, ich konnte auch nicht herausfinden, wie man die Mathe abgabe abgeben kann (im nachhinein lese ich gerade in der Beschreibung auf der Website, dass die Abgabe anscheinend irgendwo beim Gebäude A ist, jedoch hätte das meiner Meinung nach ins game gehört als Hinweis).“ (R2)

> „Und ein Standort-Indikator an der Karte wäre auch super.“ (R3) · „Bisschen stressig […], aber eher dadurch, dass ich hier noch nicht wusste, was genau ich zu tun habe und wo ich hin muss.“ (R4)

Das war die häufigste Kritik (drei von vier Rückmeldungen) und zugleich dieselbe wie bei Game 1 und 2: Informationen gehören ins Spiel, nicht auf die Webseite oder in Menüs.

| Änderung | Status |
|---|---|
| HUD zeigt dauerhaft „Nächstes Ziel“: offenes Wochenfinale → Miete (falls fällig) → dringende Nebenaufgabe → nächster Termin laut Stundenplan → erstes offenes To-do. Eine Zeile statt einer weiteren Liste; die volle Liste bleibt im Handy. | Umgesetzt |
| Pfeil am Bildschirmrand mit Entfernung in Metern zur Station des Ziels, in Räumen ohne Station zur Tür. Der Deadline-Chip nennt den Ort („Geb. A“). | Umgesetzt |
| Kartenmarker „Du“ mit pulsierendem Ring, wächst mit dem Zoom. | Umgesetzt |
| Jede Station nennt im Hinweis ihre Wirkung („Prüfungssicherheit +, Stress -“), Ereignisse nennen ihre Wirkung in Zahlen. | Umgesetzt |
| Pixel-Icons an allen Stationen in der Welt, damit man Orte ohne Lesen erkennt. | Umgesetzt (über das Feedback hinaus) |

## A.2 Länge und Tempo

> „Das game ist für das was es ist meiner Meinung nach VIEL zu lang. […] ich habe jetzt für woche 1 16 min gebraucht. […] Bitte die nächsten playtests etwas kürzer gestalten […]. Ich würde die games kürzen und die Wochen kürzer gestalten.“ (R2)

> „Der Charakter läuft bisschen zu langsam.“ (R3)

> „Zeit geht ein bisschen sehr schnell um, gerade wenn man sich noch erst umschauen will oder Mechanics verstehen möchte.“ (R4)

> „Außerdem empfand ich das Spieltempo teilweise als etwas langsam. Obwohl die Zeit im Spiel läuft und die Prüfung näher rückt, hatte ich nicht wirklich das Gefühl, innerhalb eines Tages bestimmte Dinge erreichen zu müssen.“ (R1)

R1 und R4 widersprechen sich nur scheinbar: R4 möchte am Anfang Zeit zum Verstehen, R1 vermisst später Druck im Tagesverlauf. Wir lösen beides getrennt, statt einfach die Uhr schneller oder langsamer zu stellen.

| Änderung | Status |
|---|---|
| Ein Durchlauf ist nur noch **eine Woche** statt drei (Entscheidung 0047). | Umgesetzt |
| To-dos von 9 auf 6 Durchgänge gekürzt, alle Minispiele 5–15 s kürzer. Ziel: eine Woche in 8–10 Minuten. | Umgesetzt |
| Laufen 3,5 → 4,3 m/s, Sprint 6 → 7 m/s. Nicht schneller, sonst verlieren Wege auf dem echten Campus ihren Preis. | Umgesetzt |
| Die Uhr startet erst mit dem ersten Schritt, das HUD sagt es an. Lesen kostet keine Zeit. | Umgesetzt |
| Druck im Tag: Ziele mit Uhrzeit, Countdown zum Wochenfinale, Zufallsereignisse und Nebenaufgaben mit Fristen (z. B. „Mail an den Prof bis 20:00“), Entscheidungen in Storylines, die Zeit kosten. | Umgesetzt |
| Die Uhr beschleunigen | Verworfen (R4 wollte das Gegenteil) |

## A.3 Wiederholung und Minispiele

> „Ich finde es auch sehr lästig, dass man die selben mini games mehrmals erledigen muss. Wozu muss ich 3x innerhalb der Woche Memory spielen? oder Kleidung aufräumen […]“ und „ein paar mini games ähneln sich auch (küche aufräumen und zimmer aufräumen z.B.)“ (R2)

> „Die Minigames sind sehr repetativ und machmal sehr leicht und manchmal sehr schwer.“ (R3)

| Änderung | Status |
|---|---|
| **Routine [R]**: Ein schon gespieltes Minispiel lässt sich ohne Spielen erledigen, für 70 % des eigenen Rekords und dieselbe Spielzeit. Wer Spaß hat, spielt; wer nicht, verliert nur etwas. Nicht für die Abgabe. | Umgesetzt |
| Weniger Pflicht-Durchgänge (siehe A.2). | Umgesetzt |
| Zwei neue, andersartige Minispiele: **Mensa** (Reaktion: Gerichte vom Fließband nach Bestellzettel) und **Mail an den Prof** (Tippen). Beide hängen an Zufallsereignissen, kommen also nicht jede Woche gleich vor. | Anders umgesetzt: zuerst war „kein neues Minispiel“ entschieden, dann kamen zwei neue statt eines umgebauten Küchenspiels |
| Gegenstände in Zimmer, Küche, Memory und Mensa zeigen Pixel-Icons statt Textkarten. | Umgesetzt |
| Küchen- und Zimmerspiel stärker unterscheiden | Geplant (falls Spieltest 2 es wiederholt) |
| Schwierigkeit angleichen | Geplant: Rekorde im Spieltest 2 sammeln und danach `par_score` je Minispiel anpassen. Ohne Messung würden wir raten. |

## A.4 Bugs

> „Des Weiteren waren teilweise die buttons leicht verbuggt, der back button hat oftmals (z.b. beim handy) nicht funktioniert.“ (R2)

**Umgesetzt.** Ursache: Der ausgewählte Handy-Button hat die Tab-Taste als „Fokus weiter“ verbraucht, bevor das Handy sie gesehen hat. Das Handy liest Tastatureingaben jetzt zuerst. Esc schließt zusätzlich die Karte. Beim Nachtesten hat das Team einen zweiten Button-Bug im Hauptmenü gefunden (Teil B).

> „Was ich auch komisch fand, ist, dass ich den Toilettengang einfach spammen konnte und dadurch irgendwie weniger Stress hatte… Was tut man da so oft auf der Toilette, dass ichs irgendwie 40x drücken kann um 0% Stress zu haben?“ (R2)

**Umgesetzt.** Entspannende Aktionen nutzen sich ab: innerhalb von 3 Spielstunden wirken sie nur noch 100 / 50 / 20 / 0 %. Der Hinweis zeigt das vorher („gerade erst gemacht“). Damit hat jede Option wieder einen Preis.

> „Beispielsweise funktionierte die Animation beim Treppensteigen nicht richtig, wodurch die Bewegungen teilweise etwas unnatürlich wirkten.“ (R1)

**Teilweise.** Das Treppenhaus ist ein Übergang (4. OG → draußen), keine Animation. Der harte Schnitt wirkte wie ein Fehler; jetzt blendet jeder Wechsel kurz über Schwarz. Eine echte Laufanimation durchs Treppenhaus ist **verworfen**: viel Aufwand für einen Moment von zwei Spielminuten.

> „Die Colision-Physics könnte verbessert werden.“ (R3)

**Geplant.** Ohne konkrete Stelle nicht nachstellbar. Im Spieltest 2 fragen wir gezielt, wo man hängen geblieben ist, und passen dann die betroffenen Kollider an.

## A.5 Atmosphäre und Stil

> „Ich sehe beim besten Willen nicht, wo hier die Atmosphäre war. […] Es fehlt das gewisse etwas, was das Spiel dazu führt, dass es aus der Masse heraussticht. Irgendein krasser Stil, vielleicht krasse Visualisierungen oder ähnliches.“ (R2)

> „Allerdings hätte ich mir gewünscht, dass die bevorstehende Prüfung und der damit verbundene Zeitdruck auch im Gameplay etwas stärker spürbar wären.“ (R1)

| Änderung | Status |
|---|---|
| Ein einheitlicher UI-Stil („Notizbuch bei Nacht“) mit eigenen Schriften für Menü, HUD, Handy, Minispiele und Wochenbilanz (0046), inzwischen mit eigener Pixel-Schrift (0052, Teil B). | Umgesetzt |
| Eigene Musik (ruhiger Loop auf dem Campus, schnellerer in Minispielen) und 13 Soundeffekte, per Skript selbst erzeugt und damit frei von Lizenzfragen (0049). | Umgesetzt |
| 88 eigene Pixel-Icons und ein Spiel-Icon (Wecker „fünf vor zwölf“, in Aseprite gezeichnet). | Umgesetzt |
| Stress-Vignette am Bildschirmrand und tickende Uhr in den letzten Sekunden eines Minispiels. | Umgesetzt |
| Zufallsereignisse geben jedem Tag eine eigene Situation (Party, Pizza-Tag, Prof krank, BAföG …), Storylines erzählen über mehrere Tage. | Umgesetzt |
| Prüfungsdruck (R1): Die Woche endet mit einem zufälligen Finale; die Zwischenklausur hat nur ein Fenster von 2 Stunden, beim Testat droht der Rauswurf aus dem Kurs. | Umgesetzt |
| 3D-Modelle für Spielfigur und Personen statt Kapseln | Geplant (Performance zuerst, siehe A.6) |

## A.6 Performance und Ladezeiten

> „Performance und Loadtimes waren nicht gut (NOTE: Weil ich im Vollbild gespielt hatte, meinte mein PC, die Performance nochmal gefühlt zu halbieren, das lag nicht nur am game an sich. Tho auch ohne lief es verbesserungsdürftig).“ (R4)

| Änderung | Status |
|---|---|
| Draußen 6,7 Mio. → 47 000 Dreiecke pro Bild, Campus vorgebacken, Level werden während Minispielen geparkt statt neu geladen, Ladebildschirm wärmt Shader vor (0045). | Umgesetzt |
| Grafikstufen Hoch / Mittel / Niedrig; automatische Absenkung unter 40 FPS; Software-Rendering (Laptops ohne Grafikkarte) startet auf Niedrig; 3D höchstens 900 px hoch, damit Vollbild nicht die Leistung halbiert; Schatten im Web aus (0049). | Umgesetzt |
| Messung: 4,4 ms pro Bild draußen und im Wohnheim (nativ, ohne FPS-Grenze), 16,7 ms wären 60 FPS. | Umgesetzt |
| Messung im Browser auf einem Laptop ohne Grafikkarte | Geplant (vor Spieltest 2) |
| Kleinerer Engine-Download über eine eigene Export-Vorlage | Verworfen für jetzt (Aufwand für die Build-Toolchain zu hoch, 10 MB gzip sind akzeptabel) |

## A.7 Thema „einzigartige Atmosphäre“

> „Ich finde das Thema "einzigartige Athmosphäre" schwierig zu bewerten. Persönlich finde ich die Uni hier jetzt nicht so ganz passend, aber ich sehe den Ansatz.“ (R4) · „Es war einfach nur ein slice of life game wo man ein paar side quests erledigt.“ (R2)

**Teilweise.** Die Atmosphäre soll aus dem Gefühl „Frist im Nacken“ entstehen: Uhr, Countdown, Stress-Vignette, Musikwechsel im Minispiel, Nachrichten, die den Tag durcheinanderbringen. Mit Ton, Icons und Ereignissen ist das jetzt deutlich stärker als im Test. Ob das Thema damit besser ankommt, prüfen wir mit derselben Frage im Spieltest 2.

# Teil B: Änderungen unabhängig vom Feedback

Diese Änderungen kommen nicht aus den Rückmeldungen, sondern aus der eigenen Planung, aus internen Tests oder aus Anforderungen der Abgabe.

| Änderung | Grund | Status |
|---|---|---|
| **Name „Fristlos“** statt Platzhalter, eigenes Logo und Spiel-Icon (0046) | Das Menü zeigte „[Name in Abstimmung]“. | Umgesetzt, Bestätigung im Team offen |
| **Ein Durchlauf = eine Woche** mit Zufallsereignissen, Nebenaufgaben und Storylines (0047) | Nach einer Spielwoche war das Spiel inhaltlich vorbei; die gleiche Woche nochmal zu spielen ist vorhersehbar. | Umgesetzt |
| **Zufälliges Wochenfinale** statt fester Abgabe (0051): Abgabe Übungsblatt (Fr 08–18), Zwischenklausur (Fr nur 10–12, schwerer) oder Mietschulden + Testat (140 € bis Fr 18:00 überweisen *und* Testat mindestens 4,0). | Entscheidung im Team: Was die Woche abschließt, soll Zufall sein. Alle drei nutzen dasselbe Minispiel; seit 0053 je in einem eigenen Gebäude (Abgabe in B, Klausur in M, Testat in F). Jeder Ausgang wird mit Stempel und Zahlen erklärt („Wohnheimplatz gekündigt: Du hattest 25 €“). | Umgesetzt |
| **Klausur nach drei Wochen und Klausurpunkte entfernt** (0051) | Passt nicht zu „ein Durchlauf = eine Woche“. Ersetzt durch das Wochenfinale. | Umgesetzt |
| **Nebenjob Mensa-Ausgabe** (11–15 Uhr, 2 h, 15–30 €) und Öffnungszeiten für die Mensa (0051) | Beim Miete-Finale braucht man eine Geldquelle. So wird die Woche zur Abwägung Zeit gegen Geld gegen Lernen. | Umgesetzt |
| **Storylines mit Entscheidungen** (0051): 2 von 5 pro Woche (Jonas' Party, Tims alte Lösungen, Lenas Lerngruppe, Oma, Erstiabend der Fachschaft). Entscheidungsbox mit zwei Antworten, Wirkung steht auf dem Button; spätere Abschnitte hängen von der Wahl ab. | Geplant seit 0047, im Team bestätigt. Die Uhr steht, solange man entscheidet (Lesen kostet keine Zeit). | Umgesetzt |
| **Zufallsereignisse** (0050): 14 Morgenereignisse, 5 tagsüber, gewichtet und pro Spieldurchlauf reproduzierbar gezogen, jedes höchstens einmal pro Woche | Abwechslung innerhalb einer Woche. Jede Wirkung steht in Zahlen im Text („Energie -15“), damit kein Ereignis wie Willkür wirkt. | Umgesetzt |
| **Nebenaufgaben mit Frist** (0050): Paket an der Packstation, Wäsche im Waschraum, Mail an den Prof, Mensa mit Lena, Hiwi-Bewerbung; höchstens 3 gleichzeitig | Entscheidungen mit Preis: Wer die Aufgabe macht, verliert Zeit, wer sie verpasst, bekommt eine angekündigte Strafe. | Umgesetzt |
| **Handy mit 6 Apps und Icons**, neue Apps „Nachrichten“ und „Mail“, ungelesene Nachrichten auch im HUD | Ereignisse brauchen einen Ort, an dem man sie nachlesen kann. | Umgesetzt |
| **Menü-Buttons repariert**: „Steuerung“ und „Einstellungen“ reagierten nicht | Interner Test. Ursache: Die Buttons wurden mit Bildschirmen verknüpft, die zu dem Zeitpunkt noch nicht existierten. Ein neuer automatischer Test klickt jetzt jeden Menü-Button. | Umgesetzt |
| **Eigene Pixel-Schrift „Fristlos Pixel“** statt normaler Schriften (0052): jeder Buchstabe als Pixel-Asset (8 px hoch, normal, fett und mit Umriss), auch für die Beschriftungen in der 3D-Welt; Boxen und Buttons mit Pixel-Ecken und harten Schatten | Entscheidung im Team: Die UI soll mehr nach Spiel aussehen und zu den Pixel-Icons passen. Die Schrift ist eigene Arbeit (CC0), Nunito und Permanent Marker sind entfernt. Buchstaben werden nur in ganzen Vielfachen vergrößert, damit alle Pixel gleich groß bleiben. | Umgesetzt |
| **Stationen in den passenden Gebäuden** (0053): Lerngruppe in Gebäude A (Fachschaft), Vorlesung und Abgabe in B, Zwischenklausur in M, Testat in F | Rückmeldung im Team: A gehört der Fachschaft (Freizeit, Lerngruppen), B, E, F und M sind die Gebäude für Vorlesungen, Abgaben und Prüfungen. | Umgesetzt |
| **Türen erreichbar gemacht** (0053): Tor im Zaun zum Innenhof rechts von Gebäude A; Türen außerhalb der Spielfläche ohne Aktion; Wohnhäuser zeigen „Wohnhaus – Privat“ statt „Hier wird noch gearbeitet“ | Interner Test: zwei Türen waren eingezäunt, das kleine Haus rechts von A ist ein Wohnhaus. Ein automatischer Test prüft jetzt, ob jede Tür und Station vom Wohnheim aus erreichbar ist. | Umgesetzt |
| **Pixel-Icons nicht mehr abgeschnitten** (0053): mehr Abstand zwischen den Icons im Sprite-Sheet und 1 px Rand für die Umrandung | Interner Test: Viele Icons wirkten links oder rechts abgeschnitten. | Umgesetzt |
| **Sonderzeichen ersetzt** (Pfeile, Sterne, Haken) und automatischer Schrift-Test | Im Browser (itch.io) gibt es keine Systemschriften als Ersatz; fehlende Zeichen wurden als Kästchen angezeigt. | Umgesetzt |
| **Spezifikation mit GitHub Spec Kit** (0044) und automatischer Smoke-Test vor jedem Spieltest | Vorgabe aus der Projekt-Verfassung: Änderungen sind nachvollziehbar und getestet. | Umgesetzt |
| **Web-Build** single-threaded für itch.io und als ZIP für die Abgabe (0043) | Läuft ohne Sonderrechte in allen gängigen Browsern. | Umgesetzt |

# Teil C: Geplant, noch nicht oder anders umgesetzt

| Vorhaben | Stand | Begründung / nächster Schritt |
|---|---|---|
| Storylines über mehrere Tage mit Entscheidungen (Plan: 4 Storylines, je 3 Abschnitte, neue Dialogbox) | Anders umgesetzt | 5 Storylines mit 2–4 Abschnitten; die bestehende Dialogbox hat Antwort-Buttons bekommen statt einer zweiten Box. |
| Ereignis-Logik als Teil von `Encounters`, Zustand in `GameState` (Plan aus 0047) | Anders umgesetzt | Eigener Node `EventDirector` unter GameState: lässt sich mit einem Aufruf zurücksetzen und testen, GameState wird nicht noch länger. |
| 10 Tagesereignisse und 6 Nebenaufgaben (Plan) | Anders umgesetzt | 19 Ereignisse und 5 Aufgaben. Zwei Aufgaben sind dafür eigene Minispiele. |
| Eigener Abschnitt „Ereignisse der Woche“ in der Wochenbilanz | Anders umgesetzt | Eine Zeile in der Tabelle, weil der Platz bei 720p sonst nicht reicht; Details stehen im Handy. |
| Kein neues Minispiel (Entscheidung nach dem Feedback) | Anders umgesetzt | Doch zwei neue (Mensa, Mail), weil Ereignisse und Aufgaben einen spielbaren Ort brauchten. |
| Klausur nach drei Wochen und Klausurpunkte | Verworfen | Ersetzt durch ein zufälliges Wochenfinale (Abgabe, Zwischenklausur oder Miete + Testat). |
| Weitere Finale mit eigenem Minispiel (z. B. Referat, Umzug) | Geplant | Neue Finale, die das Finale-Minispiel nutzen, sind nur ein Eintrag in `week.json`; ein eigenes Minispiel braucht Code. Erst Spieltest 2 abwarten. |
| Balancing von Miete (140 €), Lohn (15–30 €) und Klausur-Schwierigkeit | Geplant | Erster Wurf, wird mit Daten aus Spieltest 2 angepasst. |
| Speichern, Wochenende | Geplant (finale Version) | Für die Demo nicht nötig. |
| 3D-Modelle für Figuren, Animationen | Geplant | Erst nach der Browser-Messung, damit das Spiel auf schwachen Geräten flüssig bleibt. |
| Kollision verbessern, Schwierigkeit angleichen | Geplant | Braucht konkrete Daten aus Spieltest 2. |
| Messung im Browser auf einem Laptop ohne Grafikkarte | Geplant | Vor dem Spieltest 2; Ergebnis kommt auf die itch.io-Seite. |
| Name „Fristlos“ im Team bestätigen, itch.io-Seite umstellen | Geplant | Nächstes Team-Treffen. |
| Laufanimation im Treppenhaus, schnellere Uhr, eigene Export-Vorlage | Verworfen | Siehe A.2, A.4 und A.6. |

# Erkenntnisse für den Spieltest 2

**Behalten**

* Offene Welt auf dem echten Campus, kurze Minispiele für Aktionen, Werte mit Abwägung.
* Jede Änderung nennt ihren Preis; jedes Ereignis nennt seine Wirkung in Zahlen.

**Ändern**

* Orientierung ist kein Feinschliff: Das Ziel muss in den ersten 30 Sekunden klar sein. Das war die dritte Testrunde in Folge mit dieser Kritik.
* Kürzer testen lassen: eine Woche in 8–10 Minuten, notfalls „spielt bis Mittwoch“.
* Messen statt raten: Zeit bis zur ersten Station (Ziel unter 1 Minute), Dauer einer Woche, wie oft „Routine“ genutzt wird, wo Spieler hängen bleiben, welche Ereignisse als unfair empfunden werden.

**Verweise:** Decision Records 0045–0051 (`docs/decisions/`), Auswertung Punkt für Punkt (`specs/002-events-perf-ui/feedback-evaluation.md`), Aufgabenliste (`specs/002-events-perf-ui/tasks.md`).
