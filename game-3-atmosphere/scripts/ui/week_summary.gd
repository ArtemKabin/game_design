extends Control
## Week summary at the end of the week (after the finale, or when its
## deadline passed). Explains the result in numbers (grade and difficulty,
## Prüfungssicherheit, to-dos, stress, events). A lost week (finale missed or
## failed, rent unpaid) first shows a full-screen stamp with the reason.

const C_TEXT := UiStyle.C_TEXT
const C_DIM := UiStyle.C_DIM
const C_GOOD := UiStyle.C_GREEN
const C_BAD := UiStyle.C_RED
const C_HOT := UiStyle.C_MARKER

var _menu_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiStyle.paper_background())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(820, 0)
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)

	var gs := GameState
	var sub: Dictionary = gs.submission
	Audio.music("campus")
	Audio.play("finish" if sub.get("done", false) else "fail", 0.0)
	var grade: String = sub.get("grade", "5,0")
	var f := gs.submission_info()
	var outcome: String = sub.get("outcome", "passed" if sub.get("done", false) else "missed")
	_label(box, "Die Woche ist vorbei", 38, C_TEXT).add_theme_font_override("font", UiStyle.marker())
	var head := "Note %s" % grade
	var head_color := grade_color(grade)
	if f.has("debt"):
		head = {"passed": "Geschafft!", "debt": "Wohnheimplatz gekündigt"}.get(outcome, "Aus dem Kurs geflogen")
		head_color = C_GOOD if outcome == "passed" else C_BAD
	var g := _label(box, head, 64 if head.length() < 12 else 46, head_color)
	g.add_theme_font_override("font", UiStyle.marker())
	_label(box, _outcome_line(sub, outcome), 18, C_DIM if outcome == "passed" else C_BAD)
	box.add_child(HSeparator.new())

	var todos: Array = gs.todo_list()
	var lines := [
		["Prüfungssicherheit am Ende", "%d %%  (ab 60 %% leicht, unter 25 %% schwer)" % int(gs.readiness)],
		["Lernpunkte diese Woche", str(gs.study_points)],
		["Wieder vergessen (Zeit ohne Lernen)", "%d  (höchstens die Hälfte des Gelernten)" % -int(gs.readiness_forgotten)],
		["Termine pünktlich besucht", str(gs.lectures_on_time)],
		["To-dos erledigt", "%d / %d" % [gs.todos_done(), todos.size()]],
		["Gefundene Notizen", str(gs.notes_found)],
		["Ereignisse der Woche", _events_text()],
		["Stress am Ende", "%d %%" % int(gs.stress)],
		["Geld am Ende", "%.2f €" % gs.money],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for l in lines:
		var k := _label(grid, l[0], 17, C_DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var v := _label(grid, l[1], 17, C_TEXT)
		v.add_theme_font_override("font", UiStyle.font(800))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(HSeparator.new())

	_label(box, _comment(sub), 18, C_TEXT)
	_label(box, "Nächstes Mal wartet vielleicht ein anderes Finale: Abgabe, Klausur oder Miete + Testat.", 15, C_DIM)
	_label(box, "Das Wochenende verbringst du mit Schlaf nachholen und Wäsche.", 15, C_DIM)
	box.add_child(HSeparator.new())
	_label(box, "Danke fürs Testen! Das war die Demo – bitte füll jetzt den Feedbackbogen aus.", 16, C_HOT)
	var b := UiStyle.button(box, "Hauptmenü", func() -> void: get_tree().change_scene_to_file(GameState.MENU_SCENE), true)
	b.grab_focus.call_deferred()
	_menu_button = b
	if outcome != "passed":
		_show_fail_stamp(sub, outcome)


## Full-screen "5,0" for a missed submission; Space/E/click goes on to the summary.
func _show_fail_stamp(sub: Dictionary, outcome: String) -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0.16, 0.03, 0.04)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var f := GameState.submission_info()
	var kind: String = f.get("kind", "Abgabe")
	var top := "%s VERPASST" % kind.to_upper()
	var big := "5,0"
	if outcome == "failed":
		top = "%s NICHT BESTANDEN" % kind.to_upper()
		big = sub.get("grade", "5,0")
	elif outcome == "debt":
		top = "MIETE NICHT BEZAHLT"
		big = "Gekündigt"
	_label(box, top, 26, C_BAD.lightened(0.3)).add_theme_font_override("font", UiStyle.font(900))
	Audio.play("stamp", 0.0)
	var stamp := _label(box, big, 190 if big.length() <= 3 else 110, C_BAD)
	stamp.add_theme_font_override("font", UiStyle.outlined(true))
	_label(box, "nicht bestanden" if outcome != "debt" else "Wohnheimplatz verloren", 30, C_TEXT)
	_label(box, _outcome_line(sub, outcome), 18, C_DIM)
	var go := UiStyle.button(box, "Zur Wochenbilanz  [Leertaste]", Callable(), true, Vector2(340, 54))
	go.pressed.connect(func() -> void:
		var t := overlay.create_tween()
		t.tween_property(overlay, "modulate:a", 0.0, 0.4)
		t.tween_callback(overlay.queue_free)
		_menu_button.grab_focus())
	go.grab_focus.call_deferred()
	# Stamp slams down.
	stamp.pivot_offset = Vector2(stamp.get_combined_minimum_size().x * 0.5, 100)
	stamp.scale = Vector2(2.4, 2.4)
	stamp.modulate.a = 0.0
	var tw := stamp.create_tween().set_parallel()
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.35).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "modulate:a", 1.0, 0.2).set_delay(0.3)
	tw.tween_property(stamp, "rotation", -0.12, 0.35).set_delay(0.3)


## One line that explains the outcome with the numbers behind it.
func _outcome_line(sub: Dictionary, outcome: String) -> String:
	var s := GameState.submission_info()
	var kind: String = s.get("kind", "Abgabe")
	var when := "%s %s Uhr, %s" % [GameState.DAY_NAMES[int(s["day"])], s["end"], s["place"]]
	match outcome:
		"missed":
			if sub.get("reason", "") == "slept":
				return "Du hast am %s geschlafen statt: %s (bis %s)." % [GameState.DAY_NAMES[int(s["day"])], kind, when]
			return "%s verpasst: Die Frist (%s) ist verstrichen." % [kind, when]
		"failed":
			return "%s mit %s – nötig war mindestens %s." % [kind, sub.get("grade", "5,0"), s.get("pass_grade", "4,0")]
		"debt":
			return "Die Miete (%d €) war bis %s %s Uhr nicht überwiesen. Du hattest %.2f €." % [
				int(s.get("debt", 0)), GameState.DAY_NAMES[int(s["day"])], s["end"], GameState.money]
	var text := "%s geschafft  ·  Note %s  ·  Schwierigkeit %s" % [kind, sub.get("grade", "?"), sub.get("level", "?")]
	if s.has("debt"):
		text += "  ·  Miete bezahlt"
	return text


static func grade_color(grade: String) -> Color:
	match grade.substr(0, 1):
		"1", "2":
			return C_GOOD
		"3", "4":
			return C_HOT
	return C_BAD


## One sentence that names the main reason for the result.
func _comment(sub: Dictionary) -> String:
	if not sub.get("done", false):
		return "Tipp: Oben links steht immer das nächste Ziel, das Handy (Tab) zeigt Frist und Ort."
	if GameState.has_debt():
		return "Der Nebenjob in der Mensa (11–15 Uhr) bringt 15–30 € pro Schicht. Früh in der Woche anfangen!"
	var ratio := float(sub.get("ratio", 0.0))
	if GameState.readiness < 25.0:
		return "Mit wenig Prüfungssicherheit war es schwer. Mehr Vorlesungen und Lerngruppen machen sie leichter."
	if ratio >= 0.8:
		return "Stark! Gut vorbereitet und konzentriert."
	if GameState.stress > 60.0:
		return "Viel Stress diese Woche. Essen, Schlaf und Aufräumen helfen beim Lernen."
	return "Solide Woche. Pünktliche Termine bringen mehr Lernpunkte."


## "5 Nachrichten  ·  Nebenaufgaben: 2 erledigt, 1 verpasst"
func _events_text() -> String:
	var ev := GameState.events
	var done := 0
	var missed := 0
	for t in ev.tasks:
		done += 1 if t["state"] == "done" else 0
		missed += 1 if t["state"] == "missed" else 0
	var text := "%d Nachrichten" % ev.inbox.size()
	if ev.decisions > 0:
		text += "  ·  %d Entscheidung%s" % [ev.decisions, "" if ev.decisions == 1 else "en"]
	if not ev.tasks.is_empty():
		text += "  ·  Nebenaufgaben: %d erledigt, %d verpasst" % [done, missed]
	return text


func _label(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Only full-width lines wrap; grid cells keep their text on one line.
	if parent is VBoxContainer:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(820, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l
