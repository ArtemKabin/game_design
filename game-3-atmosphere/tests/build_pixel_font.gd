extends SceneTree
## Dev tool: builds the bitmap fonts assets/fonts/pixel_<variant>.res from
## pixel_font.png + pixel_font.json (made by tests/make_pixel_font.py).
## Run after changing the glyphs:
##   python tests/make_pixel_font.py
##   godot --headless --path . -s res://tests/build_pixel_font.gd
##
## Design size 8 with integer scaling (Godot rounds): font sizes 12-19 draw at
## exactly 2x, 20-27 at 3x, 28-35 at 4x ... so every pixel of every letter has the
## same size (no blurry or uneven pixels). Ascent 7, descent 3 = line height 10.

const DESIGN := 8
const ASCENT := 7.0
const DESCENT := 3.0
const VARIANTS := ["regular", "bold", "regular_outline", "bold_outline"]


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fonts/pixel_font.json"))
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/fonts/pixel_font.png"))
	var size := Vector2i(DESIGN, 0)
	for v in VARIANTS:
		var f := FontFile.new()
		f.fixed_size = DESIGN
		f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.multichannel_signed_distance_field = false
		f.allow_system_fallback = false
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		f.font_name = "Fristlos Pixel " + v
		f.set_texture_image(0, size, 0, img)
		f.set_cache_ascent(0, DESIGN, ASCENT)
		f.set_cache_descent(0, DESIGN, DESCENT)
		f.set_cache_underline_position(0, DESIGN, 1.0)
		f.set_cache_underline_thickness(0, DESIGN, 1.0)
		var glyphs: Dictionary = data["glyphs"][v]
		for ch in glyphs:
			var g: Array = glyphs[ch]
			var c := (ch as String).unicode_at(0)
			f.set_glyph_advance(0, DESIGN, c, Vector2(g[4], 0))
			f.set_glyph_offset(0, size, c, Vector2(g[5], g[6]))
			f.set_glyph_size(0, size, c, Vector2(g[2], g[3]))
			f.set_glyph_uv_rect(0, size, c, Rect2(g[0], g[1], g[2], g[3]))
			f.set_glyph_texture_idx(0, size, c, 0)
		var path := "res://assets/fonts/pixel_%s.res" % v
		var err := ResourceSaver.save(f, path)
		print("build_pixel_font: %s %s (%d glyphs)" % [path, error_string(err), glyphs.size()])
	quit()
