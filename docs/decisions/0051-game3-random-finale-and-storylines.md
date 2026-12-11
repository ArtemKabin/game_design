# 0051: Game 3: the week ends with a random finale (Abgabe, Klausur or rent + Testat); no exam after three weeks; storylines with decisions

* Date: 2026-12-10
* Status: accepted (replaces the exam points of 0041 and the open exam question of 0047)
* Participants: Person A, Person B

## Context
Since 0047 a run is one week, so "the exam after three weeks" and exam points no longer had a place. The team decided: no exam after three weeks; what ends the week should be random, e.g. a submission, an exam, or something else entirely such as debts you have to pay while not getting thrown out of university. Storylines over several days with decisions (0047, planned in T032–T034) were confirmed.

## Decision
* **Finale**: `data/week.json` "finales", one is drawn (weighted) when "Neues Spiel" starts (`GameState.roll_finale`), and the intro, HUD chip, timetable, to-dos, phone and "Nächstes Ziel" name it. All finales are played at the station at building A with the submission minigame, so no new place is needed:
  * **Abgabe** Übungsblatt, Friday 08:00–18:00 (as before).
  * **Zwischenklausur**, Friday 10:00–12:00 only, harder (`hard` 0.2 off the difficulty, 50 s).
  * **Miete + Testat**: 140 € rent debt must be paid by Friday 18:00 (phone > To-dos, 5 min) *and* the Testat must be at least 4,0. Testat failed = thrown out of the course, rent unpaid = dorm place lost.
* **Money source**: "Nebenjob: Mensa-Ausgabe" next to the Mensa (11:00–15:00, 2 h, 15–30 € by result, energy -12), same belt minigame as the Mensa. Mensa and job are only open 11:00–15:00.
* **Outcome** (`submission.outcome`): passed, missed, failed, debt. The week summary shows the grade or "Geschafft!" / "Wohnheimplatz gekündigt" / "Aus dem Kurs geflogen", with a stamp and one line with the numbers behind it.
* Exam points, `EXAM_LOOPS` and the exam line in menu, phone and summary are removed.
* **Storylines** (`data/events.json` "storylines", `scripts/events.gd`): 2 of 5 per week (Jonas' party, Tim's old solutions, Lena's study group, Oma, Fachschaft evening). Each beat has a day and time; a decision box (`Encounters.ask`, keys 1/2 or click, clock stops) offers 2 choices whose effects are written on the buttons. Later beats depend on earlier choices. Choices with too little money are disabled.

## Consequences
Three different weeks with one minigame and no new building. The rent finale makes money and the Mensa job matter and turns the week into a time-versus-money trade-off. Balancing (rent 140 €, pay 15–30 €, Klausur difficulty, weights) is a first guess for playtest 2. More finales can be added in `week.json` if they fit the building-A minigame; a finale with its own minigame would need code.
