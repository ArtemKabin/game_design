extends Node
## Headless smoke test of the demo loop (specs/001-demo-gameloop/quickstart.md):
##   Godot --headless --path game-3-atmosphere res://tests/loop_smoke_test.tscn
## (run as main scene so the autoloads exist).
## Loads every new scene, opens all phone apps, plays each minigame for a few
## seconds, submits on Friday and checks the week summary and the reset.

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("OK   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scene(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	await _frames(5)
	return get_tree().current_scene


## current_scene is null for a moment while a scene change is in flight.
func _current_path() -> String:
	var cs := get_tree().current_scene
	return cs.scene_file_path if cs else ""


func _run() -> void:
	# Keep this node alive across scene changes: hand "current scene" to a dummy.
	var dummy := Node.new()
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	var gs: Node = get_tree().root.get_node("GameState")
	var menu := await _scene("res://scenes/ui/main_menu.tscn")
	_check(menu != null and not gs.running, "menu loads, clock stopped")
	menu.call("_begin_intro")
	_check(not gs.finale.is_empty() and not "{finale" in "".join(menu.get("_pages")), "new game draws a finale and names it in the intro")
	# The rest of the test runs with the "Abgabe" finale (reset_week keeps it).
	gs.finale = gs.week_data["finales"][0]
	menu.set("_pages", gs.call("intro_pages"))
	await _frames(2)
	menu.call("_start_game")
	var waited := 0.0
	while _current_path() != "res://scenes/main.tscn" and waited < 20.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	await _frames(3)
	_check(_current_path() == "res://scenes/main.tscn", "intro leads to dorm")
	var audio := gs.get_node_or_null("Audio")
	_check(audio != null and audio.get("_music_id") == "campus" and (audio.get("_music") as AudioStreamPlayer).playing,
		"campus music plays in the dorm")
	_check(gs.running and gs.day == 0 and int(gs.minutes) <= 8 * 60 + 10, "week starts Monday 08:00")

	var phone: Node = get_tree().current_scene.get_node("HUD").find_children("*", "Phone", true, false)[0]
	phone.call("open")
	_check(gs.in_phone, "phone opens and pauses")
	for app in ["contacts", "todos", "schedule"]:
		phone.call("_open_app", app)
		await _frames(2)
		_check(phone.get("_list").get_child_count() > 0, "phone app " + app + " has rows")
	phone.call("_open_app", "map")
	_check(not gs.in_phone and get_tree().current_scene.get_node("CameraRig").overview, "map app opens map view")

	var outside := await _scene("res://scenes/outside.tscn")
	var stations := outside.get_node("UniStations").get_children()
	_check(stations.size() == 5, "5 stations outside (lecture, study group, finale, Mensa, Mensa job)")
	var spots: Array[Vector3] = []
	for st in stations:
		spots.append(st.position)
	for f in gs.week_data["finales"]:
		spots.append(Vector3(f["station"][0], 0, f["station"][1]))
	var placeholders := 0
	for c in outside.get_node("Campus").get_children():
		for spot in spots:
			if c is Interactable and c.position.distance_to(spot) < 3.0:
				placeholders += 1
	_check(placeholders == 0, "no placeholder door action at stations and finale stations")
	var fin := outside.get_node("UniStations/Submission") as Node3D
	var want: Array = gs.submission_info()["station"]
	_check(Vector2(fin.position.x, fin.position.z).distance_to(Vector2(want[0], want[1])) < 0.1, "finale station stands at the finale's building")
	_check(not gs.call("submission_open"), "submission closed on Monday")

	gs.minutes = 10 * 60
	_check(not gs.call("slot_now", "lecture").is_empty(), "Monday 10:00 lecture slot")
	for path in ["res://scenes/minigames/lecture.tscn", "res://scenes/minigames/study_group.tscn",
			"res://scenes/minigames/submission.tscn"]:
		var g := await _scene(path)
		g.call("_start")
		await get_tree().create_timer(2.5).timeout
		g.call("finish")
		var r: Dictionary = g.get("_result")
		_check(r.get("completed", false) and r.has("ratio"), path.get_file() + " plays and scores")

	# A minigame parks the level and comes back to the same instance (no reload).
	var lvl := await _scene("res://scenes/outside.tscn")
	gs.call("start_minigame", "res://scenes/minigames/lecture.tscn", Vector3.ZERO, 90)
	await _frames(3)
	_check(get_tree().current_scene != lvl and is_instance_valid(lvl) and not (lvl as Node3D).visible,
			"minigame keeps the level parked")
	gs.call("end_minigame", {"id": "lecture", "title": "Vorlesung", "completed": false})
	await _frames(3)
	_check(get_tree().current_scene == lvl and (lvl as Node3D).visible and not get_viewport().disable_3d,
			"back from minigame without reloading")

	# Difficulty grows easier with readiness.
	gs.readiness = 10.0
	_check(gs.call("difficulty_name") == "schwer", "10 % readiness = schwer")
	gs.readiness = 80.0
	_check(gs.call("difficulty_name") == "leicht", "80 % readiness = leicht")

	await _scene("res://scenes/main.tscn")
	gs.day = 4
	gs.minutes = 9 * 60
	_check(gs.call("submission_open"), "submission open Friday 09:00")
	gs.set("_pending_result", {"id": "submission", "title": "Abgabe", "completed": true, "score": 200,
			"points": 100, "notes": 0, "ratio": 0.8, "grade": "2,0", "level": "leicht"})
	gs.set("_minigame_minutes", 30)
	gs.call("apply_minigame_result")
	await _frames(5)
	_check(get_tree().current_scene.scene_file_path == "res://scenes/ui/week_summary.tscn", "submission ends week -> summary")
	_check(gs.submission.get("outcome", "") == "passed", "Abgabe 2,0 = passed")

	gs.call("reset_week")
	_check(gs.study_points == 0 and gs.submission.is_empty() and gs.finale["id"] == "abgabe", "reset keeps the drawn finale only")
	await _scene("res://scenes/main.tscn")
	gs.day = 4
	gs.minutes = 17 * 60 + 58
	gs.call("_advance", 5.0)
	await _frames(5)
	_check(gs.week_over and not gs.submission.get("done", true), "deadline 18:00 missed -> week over")
	_check(get_tree().current_scene.scene_file_path == "res://scenes/ui/week_summary.tscn", "missed deadline -> summary")

	# Forgetting: idle time takes back at most half of what was learned.
	gs.call("reset_week")
	gs.call("do_action", 60, 0.0, 0.0, 20.0, 0.0, 0.0)
	var learned: float = gs.readiness_earned
	var peak: float = gs.readiness
	gs.call("_forget", 100.0)
	_check(learned > 0.0 and is_equal_approx(gs.readiness, peak - learned * 0.5), "forgetting stops at 50 % of learned")
	gs.call("reset_week")
	gs.call("_forget", 100.0)
	_check(is_equal_approx(gs.readiness, 10.0), "nothing learned, nothing forgotten")

	# Playtest-1 fixes: clock waits, relief wears off, objective, routine.
	gs.call("reset_week")
	_check(not gs.clock_armed, "clock waits for the first step")
	var f1: float = gs.call("repeat_factor", "Toilette")
	gs.call("note_use", "Toilette")
	gs.call("note_use", "Toilette")
	_check(f1 == 1.0 and gs.call("repeat_factor", "Toilette") <= 0.2, "repeated relief wears off")
	_check(gs.call("current_objective")["station"] == "lecture", "Monday 08:00 objective = lecture")
	gs.minigame_best["lecture"] = 300
	var rg := await _scene("res://scenes/minigames/lecture.tscn")
	rg.call("_do_routine")
	var rr: Dictionary = rg.get("_result")
	_check(rr.get("completed", false) and int(rr.get("score", 0)) == 210, "routine = 70 % of the record without playing")
	gs.minigame_best = {}

	# Random events (data/events.json, scripts/events.gd).
	var ev: Node = gs.get("events")
	gs.call("reset_week")
	var inbox_a: Array = ev.get("inbox").duplicate(true)
	gs.call("reset_week")
	_check(not inbox_a.is_empty() and str(inbox_a[0]["text"]).begins_with("Willkommen"), "Monday starts with the welcome message")
	var seed_a: int = gs.encounter_seed
	gs.encounter_seed = seed_a
	ev.call("reset", seed_a)
	ev.call("start_day", 0)
	var first: Array = ev.get("inbox").duplicate(true)
	ev.call("reset", seed_a)
	ev.call("start_day", 0)
	_check(str(first) == str(ev.get("inbox")), "same seed, same events (no rerolling)")
	ev.call("reset", seed_a)
	ev.call("add_task", "paket")
	_check(ev.call("open_tasks").size() == 1 and not ev.call("open_task_at", "packstation").is_empty(), "side task opens at its place")
	var money_before: float = gs.money
	gs.minutes = 21 * 60
	gs.day = 2
	ev.call("tick")
	_check(ev.call("open_tasks").is_empty() and is_equal_approx(gs.money, money_before - 15.0), "missed deadline books the penalty")
	gs.day = 0
	gs.minutes = float(9 * 60)
	ev.call("reset", seed_a)
	ev.call("add_task", "waesche")
	var stress_before: float = gs.mood
	ev.call("place_done", "laundry")
	_check(ev.get("tasks")[0]["state"] == "done" and gs.mood < stress_before, "done task books the reward")
	ev.get("modifiers")["food_price"] = {"value": 0.5, "until": gs.call("absolute_minutes") + 60.0}
	var mg := await _scene("res://scenes/minigames/mensa.tscn")
	_check(mg != null and is_equal_approx(float(mg.call("money_change")), -2.25), "Mensa loads, Pizza-Tag halves the price")
	var ml := await _scene("res://scenes/minigames/mail.tscn")
	_check(ml != null and (ml.get("_words") as Array).size() > 10, "Mail minigame loads its text")
	var job := await _scene("res://scenes/minigames/mensa_job.tscn")
	_check(job != null and float(job.call("money_change", 1.0)) == 30.0, "Mensa job pays 30 € for a perfect shift")

	# Finale "Miete + Testat": passing the Testat alone does not end the week.
	gs.finale = gs.week_data["finales"][2]
	gs.call("reset_week")
	await _scene("res://scenes/main.tscn")
	gs.clock_armed = true
	gs.day = 4
	gs.minutes = 9 * 60
	gs.money = 40.0
	_check(gs.call("has_debt") and gs.call("todo_list").size() == 7, "rent finale adds debt and Testat to-dos")
	gs.set("_pending_result", {"id": "submission", "title": "Testat", "completed": true, "score": 100,
			"points": 50, "notes": 0, "ratio": 0.5, "grade": "3,7", "level": "mittel"})
	gs.set("_minigame_minutes", 30)
	gs.call("apply_minigame_result")
	_check(not gs.week_over and gs.submission.get("passed", false), "Testat 3,7 passed, week goes on while rent is open")
	_check(not gs.call("pay_debt"), "cannot pay 140 € with 40 €")
	gs.money = 200.0
	_check(gs.call("pay_debt") and gs.week_over and gs.submission.get("outcome", "") == "passed", "paying the rent ends the week: passed")
	await _frames(5)
	gs.call("reset_week")
	await _scene("res://scenes/main.tscn")
	gs.day = 4
	gs.minutes = 17 * 60 + 58
	gs.set("_pending_result", {"id": "submission", "title": "Testat", "completed": true, "score": 10,
			"points": 5, "notes": 0, "ratio": 0.1, "grade": "4,3", "level": "schwer"})
	gs.call("apply_minigame_result")
	_check(gs.week_over and gs.submission.get("outcome", "") == "failed", "Testat 4,3 = failed (pass_grade 4,0)")
	await _frames(5)
	gs.call("reset_week")
	await _scene("res://scenes/main.tscn")
	gs.day = 4
	gs.minutes = 17 * 60 + 58
	gs.set("_pending_result", {"id": "submission", "title": "Testat", "completed": true, "score": 150,
			"points": 50, "notes": 0, "ratio": 0.8, "grade": "2,0", "level": "mittel"})
	gs.call("apply_minigame_result")
	gs.call("_advance", 5.0)
	_check(gs.week_over and gs.submission.get("outcome", "") == "debt", "rent unpaid at 18:00 = debt outcome")
	await _frames(5)

	# Klausur: only 10:00-12:00.
	gs.finale = gs.week_data["finales"][1]
	gs.call("reset_week")
	gs.day = 4
	gs.minutes = 12 * 60 + 5
	_check(not gs.call("submission_open") and gs.call("schedule_for", 4)[-1]["start"] == "10:00", "Klausur closed after 12:00, in the timetable")

	# Storylines: two per week, the follow-up depends on the choice.
	ev.call("reset", 1234)
	_check((ev.get("stories") as Array).size() == 2, "two storylines drawn")
	var lena: Dictionary = {}
	for st in ev.get("_data")["storylines"]:
		if st["id"] == "lena_gruppe":
			lena = st
	ev.set("stories", [lena])
	gs.day = 0
	gs.minutes = 12 * 60 + 5
	var beat: Dictionary = ev.call("next_beat")
	_check(not beat.is_empty() and beat["key"] == "lena_gruppe/0", "first beat due Monday 12:00")
	ev.call("show_beat", beat)
	_check(Encounters.is_open() and gs.in_dialogue, "decision box open, clock stopped")
	Encounters.call("_choose", 1)
	_check(not gs.in_dialogue and is_equal_approx(float(ev.call("points_mult", "study_journal")), 1.15), "choice 'allein' sets its modifier for the week")
	gs.day = 2
	gs.minutes = 16 * 60
	_check(ev.call("next_beat").is_empty(), "no 'Lena krank' beat after choosing 'allein'")
	gs.finale = gs.week_data["finales"][0]
	gs.call("reset_week")

	gs.call("reset_week")
	await _scene("res://scenes/main.tscn")
	gs.day = 4
	gs.call("sleep_now")
	await _frames(5)
	_check(gs.submission.get("grade", "") == "5,0" and gs.submission.get("reason", "") == "slept", "sleeping Friday = 5,0 (slept)")

	gs.call("reset_week")
	await _scene("res://scenes/main.tscn")
	gs.day = 1
	gs.call("sleep_now")
	await get_tree().create_timer(3.0).timeout
	_check(gs.day == 2 and int(gs.minutes) <= 8 * 60 + 15, "sleeping skips to next day 08:00")

	print("SMOKE TEST: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)
