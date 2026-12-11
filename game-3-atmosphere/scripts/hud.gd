extends CanvasLayer
## HUD: day and clock, deadline, stat bars with values, money, study progress
## (points and found notes from the minigames and NPCs, story progress),
## interaction prompt, short messages, stress vignette, the night fade
## between days and (setting) an FPS counter. "Nächstes Ziel" names the one
## thing to do now (GameState.current_objective) and an arrow on screen
## points to its station, or to the door that leads there (playtest 1:
## "not clear what my goal is", "could not find where to submit"). Built in code; look from
## UiStyle (scripts/ui/ui_style.gd).
##
## GameState emits stats_changed every frame while the clock runs, so
## _refresh() only touches what changed (texts, rounded bar values, colours):
## re-setting theme overrides every frame made the whole panel re-layout.

@export var player: Player

var _clock: Label
var _day: Label
var _money: Label
var _story: Label
var _points: Label
var _notes: Label
var _prompt: Label
var _prompt_pill: PanelContainer
var _message: Label
var _message_pill: PanelContainer
var _fps: Label
var _bars := {}
var _values := {}
var _vignette: ColorRect
var _night: ColorRect
var _night_label: Label
var _deadline: Label
var _deadline_box: StyleBoxFlat
var _phone: Phone
var _colors := {}   ## Label -> last colour set
var _last_stress := -1.0
var _goal: Label
var _prompt_icon: TextureRect
var _hint: Label
var _message_tween: Tween
const HINT := "Tab  Handy   ·   M  Karte   ·   Mausrad  Zoom"
var _goal_hint: Label
var _arrow: Control
var _target: Node3D
var _target_key := ""
var _goal_timer := 0.0
var _arrow_on_screen := false
var _arrow_pos := Vector2.ZERO
var _arrow_dir := Vector2.DOWN
var _arrow_dist := 0.0

const BARS := [
	["energy", "Energie", UiStyle.C_MARKER],
	["satiety", "Sättigung", UiStyle.C_GREEN],
	["readiness", "Prüfungssicherheit", UiStyle.C_BLUE],
	["stress", "Stress", UiStyle.C_RED],
]


func _ready() -> void:
	_build()
	GameState.stats_changed.connect(_refresh)
	GameState.message.connect(_show_message)
	GameState.day_ended.connect(_on_day_ended)
	GameState.day_started.connect(_on_day_started)
	GameState.progress_changed.connect(_on_progress)
	if player:
		player.interactable_changed.connect(_on_focus)
	_refresh()


func _process(delta: float) -> void:
	_goal_timer -= delta
	if _goal_timer <= 0.0:
		_goal_timer = 0.5
		_update_goal()
	_update_arrow()
	_prompt_pill.visible = _prompt.text != "" and not GameState.in_dialogue and not GameState.in_phone
	_fps.visible = GameState.settings["show_fps"]
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _build() -> void:
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/stress_vignette.gdshader")
	_vignette.material = mat
	add_child(_vignette)

	var panel := PanelContainer.new()
	panel.theme_type_variation = "HudPanel"
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(330, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	_clock = UiStyle.label(top, "", "", 34)
	_clock.add_theme_font_override("font", UiStyle.font(900))
	_day = UiStyle.label(top, "", "DimLabel", 15)
	_day.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var chip := PanelContainer.new()
	_deadline_box = UiStyle.box(Color(UiStyle.C_MARKER, 0.16), 8, 0, UiStyle.C_LINE, 6)
	_deadline_box.content_margin_left = 10
	_deadline_box.content_margin_right = 10
	chip.add_theme_stylebox_override("panel", _deadline_box)
	box.add_child(chip)
	_deadline = UiStyle.label(chip, "", "", 13)
	_deadline.add_theme_font_override("font", UiStyle.font(800))
	_deadline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deadline.custom_minimum_size = Vector2(280, 0)
	var goal_head := HBoxContainer.new()
	goal_head.add_theme_constant_override("separation", 6)
	box.add_child(goal_head)
	Icons.rect(goal_head, "goal", 16)
	UiStyle.label(goal_head, "NÄCHSTES ZIEL", "DimLabel", 12).add_theme_font_override("font", UiStyle.font(900))
	_goal = UiStyle.label(box, "", "", 15)
	_goal.add_theme_font_override("font", UiStyle.font(800))
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.custom_minimum_size = Vector2(300, 0)
	_goal_hint = UiStyle.label(box, "Die Uhr startet, sobald du losläufst.", "", 13, UiStyle.C_GREEN)
	box.add_child(_gap(2))

	for b in BARS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		Icons.rect(row, b[0], 16)
		var l := UiStyle.label(row, b[1], "", 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override("font_color", Color(UiStyle.C_TEXT, 0.85))
		var v := UiStyle.label(row, "", "", 13, b[2])
		v.add_theme_font_override("font", UiStyle.font(900))
		_values[b[0]] = v
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", UiStyle.box(Color(1, 1, 1, 0.08), 4, 0, UiStyle.C_LINE, 0))
		bar.add_theme_stylebox_override("fill", UiStyle.box(b[2], 4, 0, UiStyle.C_LINE, 0))
		box.add_child(bar)
		_bars[b[0]] = bar

	box.add_child(HSeparator.new())
	_money = _stat_row(box, "Geld", UiStyle.C_TEXT, "money")
	_points = _stat_row(box, "Lernpunkte", UiStyle.C_BLUE.lightened(0.25), "readiness")
	_notes = _stat_row(box, "Notizen", UiStyle.C_PAPER, "note")
	_story = _stat_row(box, "Story", UiStyle.C_MARKER, "story")

	_prompt_pill = _pill()
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 10)
	_prompt_pill.add_child(prompt_row)
	_prompt_icon = Icons.rect(prompt_row, "door", 32)
	_prompt = UiStyle.label(prompt_row, "", "", 19)
	_prompt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_prompt.add_theme_font_override("font", UiStyle.font(800))
	_prompt_pill.visible = false

	_message_pill = _pill()
	_message = UiStyle.label(_message_pill, "", "", 20, UiStyle.C_MARKER)
	_message.add_theme_font_override("font", UiStyle.font(800))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_pill.modulate.a = 0.0

	var hint := UiStyle.label(self, HINT, "DimLabel", 14)
	_hint = hint
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.position += Vector2(-18, -14)
	hint.add_theme_font_override("font", UiStyle.outlined(false))

	_fps = UiStyle.label(self, "", "", 14, UiStyle.C_GREEN)
	_fps.text = "000 FPS"
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.position += Vector2(-18, 12)
	_fps.add_theme_font_override("font", UiStyle.outlined(false))

	_arrow = Control.new()
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)
	move_child(_arrow, 1)

	_phone = Phone.new()
	add_child(_phone)

	_night = ColorRect.new()
	_night.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night.color = Color(0.03, 0.035, 0.06)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.modulate.a = 0.0
	add_child(_night)
	_night_label = Label.new()
	_night_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_night_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_night_label.theme_type_variation = "HeadingLabel"
	_night_label.add_theme_font_size_override("font_size", 52)
	_night_label.add_theme_color_override("font_color", UiStyle.C_MARKER)
	_night.add_child(_night_label)


## "Name ........ value" row; returns the value label.
func _stat_row(parent: Node, title: String, color: Color, icon := "") -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	if icon != "":
		Icons.rect(row, icon, 16)
	var l := UiStyle.label(row, title, "", 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", Color(UiStyle.C_TEXT, 0.85))
	var v := UiStyle.label(row, "", "", 15, color)
	v.add_theme_font_override("font", UiStyle.font(900))
	return v


func _pill() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiStyle.box(Color(UiStyle.C_BG, 0.88), 22, 1, Color(UiStyle.C_LINE, 0.9), 10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


## Shrinks a pill to its text and centres it at the top (y >= 0) or that
## far above the bottom (y < 0).
func _place_pill(p: Control, y: float) -> void:
	p.reset_size()
	var view := p.get_viewport_rect().size
	p.position = Vector2(roundf((view.x - p.size.x) / 2.0), y if y >= 0.0 else view.y + y - p.size.y)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _set_color(l: Label, c: Color) -> void:
	if _colors.get(l) != c:
		_colors[l] = c
		l.add_theme_color_override("font_color", c)


func _refresh() -> void:
	_clock.text = GameState.clock_text()
	_day.text = "Woche %d\n%s" % [GameState.week, GameState.day_name()]
	for key in _bars:
		var v := roundf(float(GameState.get(key)))
		_bars[key].value = v
		_values[key].text = "%d" % v
	if GameState.readiness_forgotten >= 1.0:
		_values["readiness"].text = "%d  (−%d vergessen)" % [roundf(GameState.readiness), int(GameState.readiness_forgotten)]
	var s := GameState.submission_info()
	if GameState.submission.get("done", false) and not GameState.has_debt():
		_deadline.text = "%s erledigt" % s.get("kind", "Abgabe")
		_set_color(_deadline, UiStyle.C_GREEN)
		_deadline_box.bg_color = Color(UiStyle.C_GREEN, 0.16)
	else:
		var what: String = s.get("kind", "Abgabe")
		if GameState.has_debt():
			what = "Miete %d €" % int(s["debt"]) if GameState.submission.get("done", false) else what + " + Miete"
		_deadline.text = "%s %s %s–%s · %s · %s" % [what, GameState.DAY_NAMES[int(s["day"])].substr(0, 2),
			s["start"], s["end"], s["place"].replace("Gebäude", "Geb."), GameState.deadline_countdown()]
		var urgent := GameState.day == int(s["day"])
		_set_color(_deadline, UiStyle.C_RED if urgent else UiStyle.C_MARKER)
		_deadline_box.bg_color = Color(UiStyle.C_RED if urgent else UiStyle.C_MARKER, 0.16)
	_money.text = "%.2f €" % GameState.money
	_points.text = "%d" % GameState.study_points
	_story.text = "%d / %d" % [GameState.story_index, Encounters.story_total()]
	_notes.text = "%d  ·  ×%.1f" % [GameState.notes_found, GameState.note_multiplier()]
	var stress := snappedf(GameState.stress / 100.0, 0.01)
	if stress != _last_stress:
		_last_stress = stress
		(_vignette.material as ShaderMaterial).set_shader_parameter("stress", stress)


func _update_goal() -> void:
	var unread: int = GameState.events.unread
	var hint := HINT.replace("Handy", "Handy (%d neu)" % unread) if unread > 0 else HINT
	if _hint.text != hint:
		_hint.text = hint
		_set_color(_hint, UiStyle.C_MARKER if unread > 0 else Color(UiStyle.C_TEXT, 0.6))
	var g := GameState.current_objective()
	_goal.text = g["text"]
	_goal_hint.visible = not GameState.clock_armed
	var scene := get_tree().current_scene
	var key := "%s|%s" % [scene.get_instance_id() if scene else 0, g["station"]]
	if key != _target_key or not is_instance_valid(_target):
		_target_key = key
		_target = _find_target(scene, g["station"])


## The station of the objective in this scene, else the door out of it.
func _find_target(scene: Node, station: String) -> Node3D:
	if scene == null or station == "":
		return null
	var door: Node3D = null
	for n in scene.find_children("*", "Area3D", true, false):
		if n is MinigameTrigger and n.minigame_id() == station:
			return n
		if n is TaskSpot and n.place == station:
			return n
		if n is Portal and door == null:
			door = n
	return door


func _update_arrow() -> void:
	var cam := get_viewport().get_camera_3d()
	var rig := cam.get_parent() if cam else null
	var show: bool = _target != null and is_instance_valid(_target) and player != null and GameState.is_free() \
		and not (rig != null and rig.get("overview") == true)
	if show:
		_arrow_dist = player.global_position.distance_to(_target.global_position)
		show = _arrow_dist > 2.5
	_arrow.visible = show
	if not show:
		return
	var view := _arrow.get_viewport_rect().size
	var world := _target.global_position + Vector3(0, 2.6, 0)
	var sp := cam.unproject_position(world)
	if cam.is_position_behind(world):
		sp = view - sp
	# Keep clear of the HUD panel (left) and the prompt pill / hints (bottom).
	var inner := Rect2(Vector2(380, 56), view - Vector2(380 + 56, 56 + 150))
	_arrow_on_screen = inner.has_point(sp) and not cam.is_position_behind(world)
	if _arrow_on_screen:
		_arrow_pos = sp + Vector2(0, -12.0 - 6.0 * sin(Time.get_ticks_msec() * 0.006))
		_arrow_dir = Vector2.DOWN
	else:
		var c := inner.get_center()
		var d := (sp - c).normalized()
		var t := INF
		if absf(d.x) > 0.001:
			t = minf(t, (inner.size.x / 2.0) / absf(d.x))
		if absf(d.y) > 0.001:
			t = minf(t, (inner.size.y / 2.0) / absf(d.y))
		_arrow_pos = c + d * t
		_arrow_dir = d
	_arrow.queue_redraw()


func _draw_arrow() -> void:
	var d := _arrow_dir
	var n := Vector2(-d.y, d.x)
	var tip := _arrow_pos + d * 16.0
	var pts := PackedVector2Array([tip, _arrow_pos - d * 10.0 + n * 14.0, _arrow_pos - d * 4.0, _arrow_pos - d * 10.0 - n * 14.0])
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	_arrow.draw_colored_polygon(pts, UiStyle.C_MARKER)
	_arrow.draw_polyline(outline, UiStyle.C_INK, 3.0, true)
	if not _arrow_on_screen:
		var text := "%d m" % int(_arrow_dist)
		var font := UiStyle.font(900)
		var at := _arrow_pos - d * 36.0 + Vector2(-18, 6)
		_arrow.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0, 0, 0.8))
		_arrow.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiStyle.C_MARKER)


## Short flash so the growth after a minigame is noticed.
func _on_progress() -> void:
	_refresh()
	for l in [_points, _notes, _values["readiness"], _values["stress"], _story]:
		l.modulate = Color(2.2, 2.2, 2.2)
		create_tween().tween_property(l, "modulate", Color.WHITE, 1.2)


func _on_focus(target: Interactable) -> void:
	_prompt.text = target.prompt() if target else ""
	var tex := Icons.get_icon(target.icon_id()) if target else null
	_prompt_icon.texture = tex
	_prompt_icon.visible = tex != null
	_place_pill(_prompt_pill, -84.0)


func _show_message(text: String) -> void:
	Audio.play("message", 0.0)
	# Long texts (event messages) get line breaks and stay longer on screen.
	var long := text.length() > 60
	_message.text = _wrap(text, 52) if long else text
	_message.add_theme_font_size_override("font_size", 18 if long else 20)
	_place_pill(_message_pill, 22.0)
	if _message_tween:
		_message_tween.kill()
	var t := create_tween()
	_message_tween = t
	t.tween_property(_message_pill, "modulate:a", 1.0, 0.15)
	t.tween_interval(clampf(text.length() * 0.05, 1.8, 5.0))
	t.tween_property(_message_pill, "modulate:a", 0.0, 0.5)


## Breaks `text` into lines of at most `width` characters (at spaces).
func _wrap(text: String, width: int) -> String:
	var lines: PackedStringArray = []
	var line := ""
	for w in text.split(" ", false):
		if line != "" and line.length() + 1 + w.length() > width:
			lines.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	lines.append(line)
	return "\n".join(lines)


func _on_day_ended(_day_index: int) -> void:
	_night_label.text = "22:00 · Feierabend.\nAb nach Hause."
	create_tween().tween_property(_night, "modulate:a", 1.0, 0.8)


func _on_day_started(_day_index: int) -> void:
	_night_label.text = "%s, 08:00" % GameState.day_name()
	var t := create_tween()
	t.tween_interval(0.8)
	t.tween_property(_night, "modulate:a", 0.0, 0.8)
