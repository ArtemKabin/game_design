# 0046: Game 3: name "Fristlos", fonts and one UI style for all screens

* Date: 2026-12-10
* Status: proposed (name to be confirmed by the team); fonts superseded by 0052 (own pixel font)
* Participants: Person A, Person B

## Context
The menu showed "[Name in Abstimmung]" and all UI used Godot's default font and grey default buttons.

## Decision
Name "Fristlos" (Frist = deadline, fristlos = without notice). One style, "notebook at night": `scripts/ui/ui_style.gd` holds palette, fonts and the theme, saved as `assets/ui/theme.tres` (project theme, also used by Label3D) by `tests/build_theme.gd`. Fonts: Nunito for text (SIL OFL 1.1) and Permanent Marker for titles and grades (Apache 2.0), licences next to the files in `assets/fonts/`. Primary buttons in highlighter yellow, key-cap buttons with hover, press and focus states. Menu, settings, loading screen, HUD, minigame frame, dialogue box, phone and week summary use it.

## Consequences
Changing the look means editing `UiStyle` and rebuilding the theme. Code-built UI keeps working; new UI uses the type variations instead of local overrides.
