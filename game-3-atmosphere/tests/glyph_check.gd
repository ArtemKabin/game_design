extends SceneTree
## Fails when game text uses a character the embedded fonts cannot draw.
## In the browser (itch.io) there are no system fonts to fall back on, so a
## missing glyph shows as an empty box. Checks every non-ASCII character in
## scripts, data and scenes (comment lines skipped) against all four variants
## of our pixel font (assets/fonts/pixel_*.res, tests/make_pixel_font.py).
## Run: godot --headless --path . -s res://tests/glyph_check.gd

const ROOTS := ["res://scripts", "res://data", "res://scenes"]
const EXT := ["gd", "json", "tscn"]


func _init() -> void:
	var fonts := {}
	for v in ["regular", "bold", "regular_outline", "bold_outline"]:
		fonts["pixel_" + v] = load("res://assets/fonts/pixel_%s.res" % v)
	var seen := {}   # char code -> first file
	for root in ROOTS:
		_scan(root, seen)
	var bad := 0
	for c in seen:
		for name in fonts:
			if not fonts[name].has_char(c):
				print("MISSING U+%04X '%s' in %s (first used in %s)" % [c, String.chr(c), name, seen[c]])
				bad += 1
	print("GLYPH CHECK: %s (%d characters checked, %d missing)" % ["PASS" if bad == 0 else "FAIL", seen.size(), bad])
	quit(1 if bad > 0 else 0)


func _scan(dir: String, seen: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(sub), seen)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() not in EXT:
			continue
		var path := dir.path_join(f)
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for i in line.length():
				var c := line.unicode_at(i)
				if c > 127 and not seen.has(c):
					seen[c] = path
