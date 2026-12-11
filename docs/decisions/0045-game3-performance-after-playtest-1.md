# 0045: Game 3: performance after playtest 1 – fewer triangles, baked campus, parked levels, loading screen

* Date: 2026-12-10
* Status: accepted
* Participants: Person A, Person B

## Context
Playtest 1 testers named long loading and lag as the main problem. Measured (`tests/perf_bench.tscn`, `tests/perf_flow.tscn`): 6.7 million triangles per frame outside (tree trunks and capsules with Godot's default 64 segments, drawn again for shadows), the campus rebuilt from JSON on every visit including after each minigame, shader compilation on the first visit outside (seconds in the single-threaded web build), and the HUD re-applying theme overrides every frame.

## Decision
Low segment counts for all primitive meshes; the campus is baked into `scenes/campus_baked.scn` (`tests/bake_campus.gd`); site data, walking graphs and parking spots are cached per session; minigames park the level (hidden, paused, 3D off) instead of freeing it; a loading screen after the intro loads and renders dorm and campus once in a hidden SubViewport; doors fade over. Shadows use one split; on the web MSAA is off, the shadow map 2048 and shadows hard. New settings: shadows, anti-aliasing, fullscreen, FPS counter.

## Consequences
Outside: 47 000 triangles per frame, back from a minigame in ~60 ms instead of ~380 ms, dorm to campus ~250 ms instead of ~670 ms (native). After changing the site data or `site.gd`, the campus must be baked again (README). Testers can report FPS from the in-game counter.
