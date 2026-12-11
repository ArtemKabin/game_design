# 0049: Game 3: graphics levels for weak devices, own synthesised music and sounds, pixel-art icon

* Date: 2026-12-10
* Status: accepted
* Participants: Person A, Person B

## Context
The web build must run without lag and long loading even on laptops without a dedicated GPU (integrated graphics, or the browser falling back to software rendering). Playtest 1 also said fullscreen halved the FPS and that the game had no atmosphere (no sound at all). Text must only use characters the embedded fonts can draw, because the browser has no system fonts to fall back on.

## Decision
* Graphics level Hoch / Mittel / Niedrig (`GameState.settings.quality`): Mittel = no shadows, no MSAA, 3D at 80 %; Niedrig = 3D at 60 %, half the crowd. UI always renders at full resolution.
* 3D is never rendered taller than 900 px (fullscreen, big screens); `allow_hidpi` off on the web.
* "Grafik automatisch" (default on): a software renderer (SwiftShader, llvmpipe, Basic Render) starts on Niedrig; three seconds in a row below 40 FPS step the level down once and tell the player. Shadows default off on the web.
* Music and sounds are synthesised by `tests/make_audio.py` (standard library only, own work, CC0): calm 78 bpm loop on campus, 112 bpm loop in minigames, 13 short effects. Imported as QOA; all audio adds about 0.45 MB to the download. Played by an `Audio` node under GameState (no new autoload); "Musik" and "Sounds" settings.
* Game icon: 32 px alarm clock at five to twelve, drawn in Aseprite, also on the menu title.
* `tests/glyph_check.gd` fails when any game text uses a character missing from Nunito, Permanent Marker or the fallback font.

## Consequences
Weak devices get a blurrier 3D image instead of lag. The engine download (10 MB gzip) stays the largest part of loading; only a custom export template with unused modules removed would shrink it, which we do not do now (build toolchain effort). Audio is simple chiptune/lo-fi, but legally clean and tiny.
