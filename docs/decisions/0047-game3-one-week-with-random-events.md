# 0047: Game 3: one run is one week; variety from random daily events, side tasks and storylines

* Date: 2026-12-10
* Status: accepted (implementation planned in specs/002-events-perf-ui)
* Participants: Person A, Person B

## Context
The game is effectively over after one in-game week. Replaying the same week is predictable.

## Decision
Each day draws 1–2 events from pools, side tasks with deadlines appear (at most 3 open), and 2 of several multi-day storylines with choices run per week. All content in `data/events.json`, drawing seeded per playthrough, logic as an extension of `Encounters`, state in `GameState`. The phone gets a "Nachrichten" app; the week summary lists tasks done and missed.

## Consequences
The exam "after three weeks" and the exam points no longer fit a one-week game; open question (see `specs/002-events-perf-ui/spec.md`).
