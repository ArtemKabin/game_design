extends Control
## Main menu (first scene): title "Fristlos", Neues Spiel, Steuerung,
## Einstellungen. No Beenden: the demo runs in the browser.
## "Neues Spiel" plays the story intro (pages from data/week.json,
## typewriter text, Space/E/click = next, Esc = skip), then resets the week
## (GameState.reset_week) and shows the loading screen: it loads the dorm and
## the campus, renders both once in a hidden SubViewport (compiles their
## shaders, fills the site caches) and then opens the dorm. Without that, the
## web build froze for seconds when the player first stepped outside.
## Built in code; look and fonts from UiStyle (scripts/ui/ui_style.gd).

const GAME_SCENE := "res://scenes/main.tscn"
const WARM_SCENES := ["res://scenes/main.tscn", "res://scenes/outside.tscn"]
const CHARS_PER_SECOND := 45.0
const CONTROLS := [
	["W A S D", "Laufen (auch Pfeiltasten)"],
	["Shift", "Rennen"],
	["E", "Interagieren, reden, weiter (auch Leertaste)"],
	["Tab", "Handy: Karte, Kontakte, To-dos, Stundenplan"],
	["M", "Karte von oben (Maus ziehen = verschieben)"],
	["Mausrad", "Zoom"],
	["Maus", "Minispiele: ziehen, klicken"],
	["Esc", "Zurück, Minispiel beenden"],
]
const SETTINGS := [
	["shadows", "Schatten", "Schatten von Gebäuden, Bäumen und Leuten. Aus = deutlich flüssiger auf Laptops."],
	["antialias", "Kantenglättung", "Glatte Kanten (MSAA 2×). Kostet im Browser spürbar Leistung."],
	["auto_quality", "Grafik automatisch", "Ruckelt es, stellt das Spiel die Grafik selbst eine Stufe herunter."],
	["music", "Musik", "Ruhiger Loop auf dem Campus, schnellerer in den Minispielen."],
	["sounds", "Sounds", "Klicks, Nachrichten, Punkte in den Minispielen."],
	["fullscreen", "Vollbild", "Spiel im ganzen Bildschirm."],
	["show_fps", "FPS anzeigen", "Bilder pro Sekunde oben rechts – hilft uns bei Feedback zu Rucklern."],
]
const OSM_NOTE := "Kartendaten © OpenStreetMap-Mitwirkende (ODbL)"

var _menu: Control
var _controls: Control
var _settings: Control
var _quality_button: Button
var _intro: Control
var _loading: Control
var _loading_bar: ProgressBar
var _loading_label: Label
var _page_label: Label
var _page_hint: Label
var _vignette: ColorRect
var _pages: Array = []
var _page := -1
var _typing: Tween
var _starting := false
var _screens: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiStyle.paper_background())
	Audio.music("campus")
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/stress_vignette.gdshader")
	_vignette.material = mat
	add_child(_vignette)
	_pages = GameState.intro_pages()
	_build_menu()
	_build_controls()
	_build_settings()
	_build_intro()
	_build_loading()
	_show(_menu)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var s := 0.22 + 0.08 * sin(t * 1.3)
	if _loading.visible:
		s = 0.35 + 0.1 * sin(t * 3.0)
	(_vignette.material as ShaderMaterial).set_shader_parameter("stress", s)


func _unhandled_input(event: InputEvent) -> void:
	if _loading.visible:
		return
	if _intro.visible:
		if event.is_action_pressed("ui_cancel"):
			_start_game()
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
				or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			_next_page()
		else:
			return
		get_viewport().set_input_as_handled()
	elif not _menu.visible and event.is_action_pressed("ui_cancel"):
		_show(_menu)
		get_viewport().set_input_as_handled()


## Screens are built one after another, so buttons call _show through a
## lambda: `_show.bind(_settings)` would bind null while the menu is built
## before the settings screen (the menu buttons did nothing in playtest 1).
func _show(screen: Control) -> void:
	if screen == null:
		return
	for c in _screens:
		c.visible = c == screen
	if _quality_button:   # auto quality may have changed it
		_quality_button.text = GameState.QUALITY_NAMES[int(GameState.settings["quality"])]
	var first := screen.find_child("Focus", true, false) as Control
	if first:
		first.grab_focus.call_deferred()
	if screen != _intro and screen != _loading:
		screen.modulate.a = 0.0
		create_tween().tween_property(screen, "modulate:a", 1.0, 0.18)


# --- Intro ----------------------------------------------------------------------

func _begin_intro() -> void:
	# Every new game draws its finale first, so the intro can announce it.
	GameState.roll_finale()
	_pages = GameState.intro_pages()
	_show(_intro)
	_page = -1
	_next_page()


func _next_page() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_page_label.visible_ratio = 1.0
		return
	_page += 1
	if _page >= _pages.size():
		_start_game()
		return
	_page_label.text = _pages[_page]
	_page_label.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_page_label, "visible_ratio", 1.0, _page_label.text.length() / CHARS_PER_SECOND)
	_page_hint.text = "%d / %d    ·    Leertaste / Klick: weiter    ·    Esc: überspringen" % [_page + 1, _pages.size()]


func _start_game() -> void:
	if _starting:
		return
	_starting = true
	if _typing:
		_typing.kill()
	GameState.reset_week()
	GameState.running = false   # the clock starts in the dorm, not on the loading screen
	_load_and_start()


# --- Loading screen -------------------------------------------------------------

## Loads and warms up both levels step by step; the bar moves between the
## steps (each step blocks the single web thread for a moment).
func _load_and_start() -> void:
	_show(_loading)
	var steps := WARM_SCENES.size() * 2 + 1
	var done := 0
	var game: PackedScene = null
	for path in WARM_SCENES:
		_set_loading(done, steps, "Campus wird geladen …" if "outside" in path else "Wohnheim wird geladen …")
		await _two_frames()
		var ps := load(path) as PackedScene
		if ps:
			GameState.preloaded.append(ps)
			if path == GAME_SCENE:
				game = ps
		done += 1
		_set_loading(done, steps, "Shader werden vorbereitet …")
		await _two_frames()
		if ps:
			await _warm_up(ps)
		done += 1
	_set_loading(steps, steps, "Montag, 08:00.")
	await get_tree().create_timer(0.5).timeout
	GameState.running = true
	if game:
		get_tree().change_scene_to_packed(game)
	else:
		get_tree().change_scene_to_file(GAME_SCENE)


## Renders the scene once from the player and once from above in a hidden
## viewport, so its materials are compiled before the player gets there.
func _warm_up(ps: PackedScene) -> void:
	if DisplayServer.get_name() == "headless":   # nothing is drawn (tests)
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var level := ps.instantiate()
	vp.add_child(level)
	await RenderingServer.frame_post_draw
	var rig := level.get_node_or_null("CameraRig")
	if rig and rig.has_method("set_overview"):
		rig.set("overview_distance", 300.0)
		rig.call("set_overview", true)
		for i in 3:
			await RenderingServer.frame_post_draw
	vp.queue_free()
	await get_tree().process_frame


func _set_loading(done: int, total: int, text: String) -> void:
	_loading_label.text = text
	create_tween().tween_property(_loading_bar, "value", float(done) / total * 100.0, 0.25)


func _two_frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


# --- Screens --------------------------------------------------------------------

func _build_menu() -> void:
	_menu = _screen()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	box.add_child(_title("Fristlos"))
	var tag := UiStyle.label(box, "Eine Woche Uni. Eine Frist. Und irgendwo dazwischen: du.", "", 16, UiStyle.C_DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_spacer(22))
	var start := UiStyle.button(box, "Neues Spiel", _begin_intro, true)
	start.name = "Focus"
	UiStyle.button(box, "Steuerung", func() -> void: _show(_controls))
	UiStyle.button(box, "Einstellungen", func() -> void: _show(_settings))

	_menu.add_child(_sticky_note())
	var ver := UiStyle.label(_menu, "Demo · Playtest 2", "DimLabel", 14)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position += Vector2(24, -16)
	var osm := UiStyle.label(_menu, OSM_NOTE, "DimLabel", 13)
	osm.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	osm.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	osm.grow_vertical = Control.GROW_DIRECTION_BEGIN
	osm.position += Vector2(-24, -16)


## The game title: big pixel lettering on a highlighter stroke. Not rotated
## (rotated pixels turn into stairs); it bobs up and down instead.
func _title(text: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(620, 150)
	var stroke := Control.new()
	stroke.position = Vector2(130, 100)
	stroke.size = Vector2(380, 30)
	stroke.draw.connect(func() -> void:
		var pts := PackedVector2Array([Vector2(0, 10), Vector2(stroke.size.x, 0),
			Vector2(stroke.size.x - 6, stroke.size.y), Vector2(8, stroke.size.y + 4)])
		stroke.draw_colored_polygon(pts, Color(UiStyle.C_RED, 0.55)))
	holder.add_child(stroke)
	var l := Label.new()
	l.text = text
	l.theme_type_variation = "TitleLabel"
	l.add_theme_font_size_override("font_size", 96)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = holder.custom_minimum_size
	holder.add_child(l)
	# The alarm clock (game icon, five to twelve) rings now and then.
	var clock := TextureRect.new()
	clock.texture = preload("res://assets/ui/icon.png")
	clock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clock.size = Vector2(96, 96)
	clock.position = Vector2(-44, 14)
	clock.pivot_offset = clock.size / 2.0
	clock.rotation = deg_to_rad(-12.0)
	holder.add_child(clock)
	var ring := clock.create_tween().set_loops()
	ring.tween_interval(2.6)
	for i in 6:
		ring.tween_property(clock, "rotation", deg_to_rad(-12.0 + (7.0 if i % 2 == 0 else -7.0)), 0.05)
	ring.tween_property(clock, "rotation", deg_to_rad(-12.0), 0.05)
	# Tiny wobble: the deadline is breathing down your neck.
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "position:y", -6.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	return holder


## Yellow sticky note with the deadline, stuck to the right of the menu.
func _sticky_note() -> Control:
	var note := PanelContainer.new()
	var sb := UiStyle.box(Color("ffe27a"), 2, 0, Color.BLACK, 20)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(4, 8)
	note.add_theme_stylebox_override("panel", sb)
	note.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	note.position = Vector2(-300, -170)
	note.custom_minimum_size = Vector2(210, 190)
	note.rotation = deg_to_rad(6.0)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	note.add_child(box)
	UiStyle.label(box, "ABGABE!", "HeadingLabel", 34, UiStyle.C_RED)
	UiStyle.label(box, "Übungsblatt 1", "", 20, UiStyle.C_INK).add_theme_font_override("font", UiStyle.marker())
	UiStyle.label(box, "Fr, 18:00", "", 30, UiStyle.C_INK).add_theme_font_override("font", UiStyle.marker())
	UiStyle.label(box, "Gebäude B", "", 20, UiStyle.C_INK).add_theme_font_override("font", UiStyle.marker())
	return note


func _build_controls() -> void:
	_controls = _screen()
	var card := _card(_controls, "Steuerung")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	card.add_child(grid)
	for c in CONTROLS:
		var key := PanelContainer.new()
		var sb := UiStyle.box(UiStyle.C_PANEL_HI, 8, 0, UiStyle.C_LINE, 6)
		sb.border_width_bottom = 3
		sb.border_color = Color("10121b")
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		key.add_theme_stylebox_override("panel", sb)
		key.size_flags_horizontal = Control.SIZE_SHRINK_END
		var k := UiStyle.label(key, c[0], "", 16, UiStyle.C_MARKER)
		k.add_theme_font_override("font", UiStyle.font(900))
		grid.add_child(key)
		var v := UiStyle.label(grid, c[1], "", 17)
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var hint := UiStyle.label(card, "Jede Aktion kostet Spielzeit. Die Uhr steht nur im Handy, in Gesprächen und in Minispielen.", "DimLabel", 15)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back := UiStyle.button(card, "Zurück  [Esc]", func() -> void: _show(_menu))
	back.name = "Focus"


func _build_settings() -> void:
	_settings = _screen()
	var card := _card(_settings, "Einstellungen")
	# Two columns, so all rows fit on a 720p screen.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 14)
	card.add_child(grid)
	for s in SETTINGS:
		var b := _setting_row(grid, s[1], s[2])
		b.toggle_mode = true
		b.button_pressed = GameState.settings[s[0]]
		_style_toggle(b)
		b.toggled.connect(func(on: bool) -> void:
			GameState.set_setting(s[0], on)
			_style_toggle(b))
		if s == SETTINGS[0]:
			b.name = "Focus"
	var qb := _setting_row(grid, "Grafikstufe",
			"Mittel/Niedrig: ohne Schatten, kleinere 3D-Auflösung. Niedrig: weniger Leute.")
	qb.text = GameState.QUALITY_NAMES[int(GameState.settings["quality"])]
	qb.pressed.connect(func() -> void:
		var q := (int(GameState.settings["quality"]) + 1) % GameState.QUALITY_NAMES.size()
		GameState.set_setting("quality", q)
		qb.text = GameState.QUALITY_NAMES[q])
	_quality_button = qb
	var note := UiStyle.label(card, "Wird im Browser gespeichert.", "DimLabel", 14)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.button(card, "Zurück  [Esc]", func() -> void: _show(_menu))


## One setting: name, short explanation and its button (returned).
func _setting_row(grid: Control, title: String, desc: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	grid.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	UiStyle.label(text, title, "", 19).add_theme_font_override("font", UiStyle.font(800))
	var d := UiStyle.label(text, desc, "DimLabel", 13)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(330, 0)
	var b := UiStyle.button(row, "", Callable(), false, Vector2(104, 44))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _style_toggle(b: Button) -> void:
	b.text = "An" if b.button_pressed else "Aus"
	b.theme_type_variation = "PrimaryButton" if b.button_pressed else ""


func _build_intro() -> void:
	_intro = _screen()
	_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page_label = Label.new()
	_page_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_label.offset_left = 160
	_page_label.offset_right = -160
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page_label.add_theme_font_size_override("font_size", 30)
	_page_label.add_theme_constant_override("line_spacing", 10)
	_intro.add_child(_page_label)
	_page_hint = UiStyle.label(_intro, "", "DimLabel", 15)
	_page_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_page_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_page_hint.position.y -= 50
	_page_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_loading() -> void:
	_loading = _screen()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var head := UiStyle.label(box, "Gleich geht's los", "HeadingLabel", 44, UiStyle.C_MARKER)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(460, 16)
	_loading_bar.show_percentage = false
	_loading_bar.add_theme_stylebox_override("fill", UiStyle.box(UiStyle.C_MARKER, 6, 0, UiStyle.C_LINE, 0))
	box.add_child(_loading_bar)
	_loading_label = UiStyle.label(box, "", "", 18)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := UiStyle.label(box, "Im Browser kann das ein paar Sekunden dauern – bitte nicht neu laden.", "DimLabel", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# --- Helpers --------------------------------------------------------------------

func _screen() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_screens.append(c)
	return c


## A centred card with a marker heading; returns the box for the content.
func _card(parent: Control, heading: String) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var card := PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	var h := UiStyle.label(box, heading, "HeadingLabel", 46, UiStyle.C_MARKER)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())
	return box


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
