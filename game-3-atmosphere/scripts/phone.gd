class_name Phone
extends Control
## The player's smartphone (Tab), part of the HUD. Home screen with four apps:
## Karte (opens the map view of the CameraRig), Kontakte (all characters from
## data/encounters.json), To-dos and Stundenplan (both from data/week.json).
## While it is open the clock and the player stand still (GameState.in_phone).
## Built in code like the HUD.

const W := 360.0
const H := 620.0
const C_FRAME := Color(0.05, 0.05, 0.07)
const C_SCREEN := Color(0.11, 0.12, 0.15)
const C_TEXT := Color(0.93, 0.93, 0.95)
const C_DIM := Color(0.6, 0.62, 0.68)
const C_DONE := Color(0.45, 0.8, 0.4)
const C_HOT := Color(0.98, 0.8, 0.25)
const C_ALERT := Color(0.95, 0.3, 0.3)
## [id, name, colour, icon]
const APPS := [
	["messages", "Nachrichten", Color(0.3, 0.62, 0.45), "messages"],
	["todos", "To-dos", Color(0.45, 0.6, 0.3), "todos"],
	["schedule", "Stundenplan", Color(0.85, 0.5, 0.25), "calendar"],
	["map", "Karte", Color(0.3, 0.5, 0.8), "map"],
	["contacts", "Kontakte", Color(0.72, 0.42, 0.58), "contacts"],
	["mail", "Mail", Color(0.42, 0.45, 0.62), "mail"],
]
const MAIL_SCENE := "res://scenes/minigames/mail.tscn"

var _status: Label
var _title: Label
var _home: GridContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _back: Button
var _app := ""
var _app_buttons := {}   ## id -> Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func is_open() -> bool:
	return visible


func open() -> void:
	if visible or not GameState.is_free() or GameState.in_minigame:
		return
	var rig := _camera_rig()
	if rig and rig.overview:
		rig.set_overview(false)
	visible = true
	GameState.in_phone = true
	Audio.play("open", 0.0)
	_show_home()


func close() -> void:
	if not visible:
		return
	visible = false
	GameState.in_phone = false
	Audio.play("close", 0.0)


func _process(_delta: float) -> void:
	if visible:
		_status.text = "%s  %s" % [GameState.day_name().substr(0, 2), GameState.clock_text()]


## _input, not _unhandled_input: a focused phone button would otherwise eat
## Tab as "focus next" and Esc, so the phone did not close (playtest 1).
func _input(event: InputEvent) -> void:
	if GameState.in_minigame or not (get_parent() as CanvasLayer).visible:
		return
	if event.is_action_pressed("phone"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		if _app != "":
			_show_home()
		else:
			close()
		get_viewport().set_input_as_handled()


# --- Screens ------------------------------------------------------------------

func _show_home() -> void:
	_app = ""
	_title.text = "Handy"
	_home.visible = true
	_scroll.visible = false
	_back.text = "Schließen  [Tab]"
	var unread: int = GameState.events.unread
	_app_buttons["messages"].text = "Nachrichten" + (" (%d)" % unread if unread > 0 else "")
	var mail_open := not GameState.events.open_task_at("mail").is_empty()
	_app_buttons["mail"].text = "Mail (1)" if mail_open else "Mail"
	(_home.get_child(0) as Button).grab_focus.call_deferred()


func _open_app(id: String) -> void:
	if id == "map":
		close()
		var rig := _camera_rig()
		if rig:
			rig.set_overview(true)
			GameState.message.emit("Karte  ·  M oder Tab: zurück  ·  Maus ziehen: verschieben")
		return
	_app = id
	_home.visible = false
	_scroll.visible = true
	_back.text = "Zurück  [Esc]"
	for c in _list.get_children():
		c.queue_free()
	match id:
		"messages":
			_title.text = "Nachrichten"
			_fill_messages()
		"mail":
			_title.text = "Uni-Mail"
			_fill_mail()
		"contacts":
			_title.text = "Kontakte"
			_fill_contacts()
		"todos":
			_title.text = "To-dos  ·  Woche %d" % GameState.week
			_fill_todos()
		"schedule":
			_title.text = "Stundenplan"
			_fill_schedule()
	_scroll.scroll_vertical = 0


func _fill_messages() -> void:
	var ev := GameState.events
	if ev.inbox.is_empty():
		_row("Noch keine Nachrichten.", 15, C_DIM)
	for k in range(ev.inbox.size() - 1, -1, -1):
		var m: Dictionary = ev.inbox[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_list.add_child(row)
		var ic := Icons.rect(row, m.get("icon", "messages"), 32)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var head := Label.new()
		head.text = "%s %s" % [GameState.DAY_NAMES[int(m["day"])].substr(0, 2), m["time"]]
		head.add_theme_font_size_override("font_size", 12)
		head.add_theme_color_override("font_color", C_HOT if k >= ev.inbox.size() - ev.unread else C_DIM)
		col.add_child(head)
		var body := Label.new()
		body.text = m["text"]
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(W - 112, 0)
		body.add_theme_font_size_override("font_size", 14)
		body.add_theme_color_override("font_color", C_TEXT)
		col.add_child(body)
		_list.add_child(HSeparator.new())
	ev.unread = 0


## The professor's question: answering it is the typing minigame.
func _fill_mail() -> void:
	var t := GameState.events.open_task_at("mail")
	if t.is_empty():
		_row("Posteingang leer. Keine offenen Mails.", 15, C_DIM)
		return
	_row("Von: Prof. Weber\nBetreff: Rückfrage zu Ihrem Übungsblatt", 14, C_DIM)
	_row("Hallo, bei Aufgabe 3 ist mir Ihr Lösungsweg nicht ganz klar. Können Sie mir kurz schreiben, wie Sie vorgegangen sind?", 15, C_TEXT)
	_row("Antworten bis %s  ·  %d min" % [GameState.events.due_text(t), int(t["def"].get("minutes", 20))], 14, C_HOT)
	var b := UiStyle.button(_list, "Antworten (Minispiel)", func() -> void:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var pos: Vector3 = player.global_position if player else Vector3.ZERO
		close()
		GameState.start_minigame(MAIL_SCENE, pos, int(t["def"].get("minutes", 20))), true, Vector2(260, 48))
	b.grab_focus.call_deferred()


func _fill_contacts() -> void:
	for n in Encounters.all_npcs():
		var id: String = n["id"]
		var row := _row(n["name"], 18, Encounters.npc_color(id).lightened(0.25))
		if Encounters.story_waiting_for(id):
			row.text += "   (!) hat Neuigkeiten"
			row.add_theme_color_override("font_color", C_HOT)
		var where := "im Wohnheim" if n.get("place", "outside") == "dorm" else "unterwegs auf dem Campus"
		var last := int(GameState.npc_last_met.get(id, -1))
		var met := "noch nicht getroffen"
		if last == GameState.absolute_day():
			met = "heute getroffen"
		elif last >= 0:
			met = "zuletzt: " + GameState.DAY_NAMES[last % GameState.DAY_NAMES.size()]
		_row("%s  ·  %s\n%s" % [n.get("role", ""), where, met], 14, C_DIM)
		_list.add_child(HSeparator.new())


func _fill_todos() -> void:
	var s := GameState.submission_info()
	_row("Finale der Woche: %s, %s %s–%s, %s" % [s.get("title", "Abgabe"), GameState.DAY_NAMES[int(s["day"])], s["start"], s["end"], s["place"]], 14, C_HOT)
	_row("Prüfungssicherheit jetzt: %d %%  »  %s wäre %s%s" % [int(GameState.readiness), s.get("kind", "Abgabe"),
		GameState.difficulty_name(), "  ·  bestanden ab " + s["pass_grade"] if s.has("pass_grade") else ""], 14, C_DIM)
	if GameState.has_debt():
		var debt := float(s["debt"])
		_row("Kontostand %.2f €  ·  Miete %d €  ·  %s" % [GameState.money, int(debt),
			"reicht!" if GameState.can_afford(debt) else "fehlen %.2f € (Nebenjob Mensa %s–%s)" % [debt - GameState.money, GameState.MENSA_FROM, GameState.MENSA_TO]],
			14, C_DONE if GameState.can_afford(debt) else C_ALERT)
		var pay := UiStyle.button(_list, "Miete überweisen (%d €, 5 min)" % int(debt), func() -> void:
			close()
			GameState.pay_debt(), false, Vector2(300, 44))
		pay.disabled = not GameState.can_afford(debt)
	_list.add_child(HSeparator.new())
	var tasks := GameState.events.tasks
	if not tasks.is_empty():
		_row("Nebenaufgaben", 17, C_TEXT)
		for t in tasks:
			var def: Dictionary = t["def"]
			match t["state"]:
				"open":
					_row("[  ] %s\n      bis %s" % [def["text"], GameState.events.due_text(t)], 15, C_HOT)
				"done":
					_row("[x] " + def["text"], 15, C_DONE)
				_:
					_row("[–] %s (verpasst)" % def["text"], 15, C_ALERT)
		_list.add_child(HSeparator.new())
		_row("Woche", 17, C_TEXT)
	for t in GameState.todo_list():
		var target := int(t.get("target", 1))
		var have := mini(GameState.todo_progress(t), target)
		var done := have >= target
		var text := "%s  %s" % ["[x]" if done else "[  ]", t["text"]]
		if target > 1:
			text += "  %d/%d" % [have, target]
		var urgent: bool = t.get("station", "") in ["submission", "debt"] and not done
		_row(text, 16, C_DONE if done else (C_ALERT if urgent else C_TEXT))


func _fill_schedule() -> void:
	for d in 5:
		var head := _row(GameState.DAY_NAMES[d] + ("  ·  heute" if d == GameState.day else ""), 17,
				C_HOT if d == GameState.day else C_TEXT)
		head.add_theme_constant_override("outline_size", 0)
		var entries := GameState.schedule_for(d)
		if entries.is_empty():
			_row("   frei", 14, C_DIM)
		for e in entries:
			var start := GameState.parse_time(e["start"])
			var end := GameState.parse_time(e["end"])
			var color := C_TEXT
			var tag := ""
			var past: bool = d < GameState.day or (d == GameState.day and GameState.minutes >= end)
			if past:
				color = C_DIM
				tag = "  (vorbei)"
			elif d == GameState.day and GameState.minutes >= start - GameState.SLOT_EARLY_MINUTES:
				color = C_DONE
				tag = "  · JETZT"
			_row("   %s–%s  %s%s\n   %s" % [e["start"], e["end"], e["title"], tag, e["place"]], 14, color)
		_list.add_child(HSeparator.new())
	_row("Vorlesung zur Stundenplan-Zeit: Lernpunkte ×%.1f" % GameState.LECTURE_BONUS, 13, C_DIM)


# --- UI -------------------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	frame.size = Vector2(W, H)
	frame.position = Vector2(-W - 60.0, -H * 0.5)
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_FRAME
	sb.set_corner_radius_all(36)
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)

	var screen := Panel.new()
	screen.position = Vector2(12, 14)
	screen.size = Vector2(W - 24, H - 28)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = C_SCREEN
	ssb.set_corner_radius_all(26)
	screen.add_theme_stylebox_override("panel", ssb)
	frame.add_child(screen)

	var box := VBoxContainer.new()
	box.position = Vector2(18, 12)
	box.size = screen.size - Vector2(36, 24)
	box.add_theme_constant_override("separation", 10)
	screen.add_child(box)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", C_DIM)
	box.add_child(_status)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_font_override("font", UiStyle.marker())
	_title.add_theme_color_override("font_color", C_TEXT)
	box.add_child(_title)

	_home = GridContainer.new()
	_home.columns = 2
	_home.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_home.add_theme_constant_override("h_separation", 12)
	_home.add_theme_constant_override("v_separation", 12)
	box.add_child(_home)
	for a in APPS:
		var b := Button.new()
		b.text = a[1]
		b.custom_minimum_size = Vector2(140, 112)
		b.add_theme_font_size_override("font_size", 17)
		b.icon = Icons.get_icon(a[3])
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 48)
		_app_buttons[a[0]] = b
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var st := StyleBoxFlat.new()
			st.bg_color = a[2] if state == "normal" else a[2].lightened(0.15)
			st.set_corner_radius_all(22)
			st.border_color = a[2].darkened(0.4)
			st.border_width_bottom = 2 if "pressed" in state else 6
			if state == "focus":
				st.draw_center = false
				st.set_border_width_all(3)
				st.border_color = Color.WHITE
				st.set_expand_margin_all(2)
			b.add_theme_stylebox_override(state, st)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		b.pressed.connect(_open_app.bind(a[0]))
		_home.add_child(b)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)

	_back = Button.new()
	_back.custom_minimum_size = Vector2(0, 40)
	_back.pressed.connect(func() -> void:
		if _app != "":
			_show_home()
		else:
			close())
	box.add_child(_back)


func _row(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(W - 70, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_list.add_child(l)
	return l


func _camera_rig() -> Node:
	var scene := get_tree().current_scene
	return scene.get_node_or_null("CameraRig") if scene else null
