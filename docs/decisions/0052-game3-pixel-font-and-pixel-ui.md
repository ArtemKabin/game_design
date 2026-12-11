# 0052: Game 3: own pixel font and pixel-style UI instead of Nunito and Permanent Marker

* Date: 2026-12-10
* Status: accepted (replaces the fonts of 0046; the palette and theme structure of 0046 stay)
* Participants: Person A, Person B

## Context
The team wants letters drawn as pixel assets instead of normal typefaces, so the UI and the 3D labels feel like a game and match the 16 px pixel icons (0050). Smooth vector fonts next to pixel icons looked like two different games.

## Decision
* Own bitmap font "Fristlos Pixel" (CC0, own work): every glyph is drawn as text art in `tests/make_pixel_font.py` (8 px rows: capitals 6 px, lowercase 4 px, 2 px descenders; proportional widths). 120 glyphs: ASCII, German umlauts and ß, € and the special characters the game texts use. Four variants: regular, bold, and both with a dark 1 px outline baked into the pixels (bitmap fonts cannot draw `outline_size`).
* `tests/build_pixel_font.gd` turns atlas + JSON into Godot `FontFile` resources (`assets/fonts/pixel_*.res`), design size 8, integer scaling, no antialiasing, no system fallback. Godot rounds the scale, so sizes 12–19 draw at exactly 2x, 20–27 at 3x and so on: every pixel of every letter has the same size.
* `UiStyle.font()` / `marker()` return the pixel font (bold from weight 750), `UiStyle.outlined()` the outlined variant (HUD hint, FPS, minigame labels, fail stamp). `level.gd` gives every Label3D in a level the outlined font with nearest filtering (`UiStyle.pixel_label3d`), so scenes need no font settings.
* Pixel boxes: StyleBoxFlat with corners cut at 45° (`corner_detail = 1`, max 6 px), no antialiasing, hard shadows without blur. Project default canvas filter is Nearest.
* The menu title is no longer rotated (rotated pixels turn into stairs); it bobs up and down instead.
* Nunito and Permanent Marker are removed from the project (smaller download).

## Consequences
New characters in game texts must first be drawn in `make_pixel_font.py`; `tests/glyph_check.gd` now checks all four pixel variants and fails on missing glyphs. Changing the font: run the Python script, then the build script, then `tests/build_theme.gd`. Very long text needs more width than with Nunito (HUD panel widened from 272 to 330 px). Performance unchanged or slightly better (dorm 3.3 ms, outside 2.7 ms per frame on the dev machine).
