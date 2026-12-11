# 0048: Game 3: playtest 1 feedback: next objective with arrow, shorter week, routine instead of replaying, relief wears off

* Date: 2026-12-10
* Status: accepted
* Participants: Person A, Person B

## Context
Playtest 1 (4 responses): liked 3.0 (avg 3.4), length 3.8 on a scale where 2.5 is ideal, so clearly too long. Players who did not understand the goal also found the game too long; players who found their way liked the open campus and the minigames. Concrete bugs: phone back button, toilet spam to 0 % stress. Full evaluation of every point: `specs/002-events-perf-ui/feedback-evaluation.md`.

## Decision
* HUD shows one "Nächstes Ziel" (open submission, next timetable slot, first open to-do) and an on-screen arrow with distance to its station or to the door leading there. Map view marks the player ("Du").
* Deadline chip shows a countdown. The clock starts with the player's first step.
* Shorter week: 6 to-do runs instead of 9, every minigame 5–15 s shorter, walking 4.3 m/s.
* "Routine [R]": a minigame played before can be done without playing for 70 % of the best score (not the submission).
* Relaxing actions repeated within 3 game hours help 100 / 50 / 20 / 0 %.
* Phone keys handled in `_input` so a focused button no longer eats Tab.
* Not done: walking stair animation, new kitchen minigame, global collision rework, difficulty rebalance without data; sound/music as a later task.

## Consequences
Less content per week, more guidance. Routine lowers the score ceiling for players who skip, so playing stays worth it. Playtest 2 measures week duration, routine use and where players get stuck.
