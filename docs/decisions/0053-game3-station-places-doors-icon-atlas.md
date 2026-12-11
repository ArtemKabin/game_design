# 0053: Game 3: stations in the right buildings, reachable doors, icon atlas with spacing

* Date: 2026-12-11
* Status: accepted (changes the places of 0041/0051)
* Participants: Person A, Person B

## Context
Team review of the campus: Gebäude A belongs to the Fachschaft (leisure, study groups); Gebäude B, E, F and M are where lectures, submissions and exams happen. The small building right of A and below LB is a residential building, but its door said "inside not built yet". Six door markers could not be reached (four behind the border of the play area, two in a courtyard closed by a fence). Pixel icons looked cut off on the left or right.

## Decision
* **Places**: Lerngruppe moves from LB to Gebäude A (Fachschaft). Vorlesung stays in B. The finale station moves to the building of the drawn finale: Abgabe in B (second door), Zwischenklausur in M, Testat (rent finale) in F. `data/week.json` finales[].station holds the position; `minigame_trigger.gd` moves the station there, `site.gd` leaves out the door placeholder at every finale station (also at bake time).
* **Doors**: doors of residential buildings (apartments, dormitory, hotel) say "Wohnhaus" / "Privat: Hier wohnen andere Leute." Doors outside the play area get no action. The courtyard fence (two small buildings right of A) has a 5 m gate. A flood-fill check from the dorm with the player capsule found every remaining door and station reachable.
* **Icons**: the automatic outline was clipped at the 16 px cell border. Icons are now 18 x 18 (1 px border for the outline) with 4 px empty space between icons in the atlas, so no neighbour can bleed in. `Icons.rect` sizes stay whole multiples (16 -> 18 px). The baked campus must be rebaked after the atlas changes (old baked regions showed parts of neighbouring icons).

## Consequences
The walk to the Klausur (M) is about 230 m (~16 game minutes), well inside 10:00-12:00. After changing the icon atlas or door logic run `tests/bake_campus.gd`. The smoke test checks that the finale station stands at its building and that no placeholder door sits at any station.
