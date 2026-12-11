extends Node
## Autoload "GameState": clock, week loop and player stats.
## Every action costs time (the core mechanic). Stress is derived from the
## other stats and lowers how much learning brings. Events (actions,
## minigames, NPC encounters) also shift a slowly fading mood offset, so
## their effect on stress lasts a few hours.
## Also the persistent progress: study points, found notes, minigame records,
## story progress of the NPC encounters (see encounters.gd).

signal clock_changed(day: int, minutes: int)
signal stats_changed
signal message(text: String)
signal day_ended(day: int)
signal day_started(day: int)
## Study points or found notes changed (after a minigame).
signal progress_changed
## The week is over (finale done or deadline missed), before the week
## summary is loaded.
signal week_finished

const DAY_NAMES := ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]
const DAY_START := 8 * 60   # 08:00
const DAY_END := 22 * 60    # 22:00
## 14 h game day in ~4.7 min real time (demo pace, see specs/001-demo-gameloop).
const GAME_MINUTES_PER_SECOND := 3.0

## Passive change per game hour.
const ENERGY_PER_HOUR := -3.0
const SATIETY_PER_HOUR := -6.0
## Overnight.
const SLEEP_ENERGY := 45.0
const NIGHT_SATIETY := -15.0

## Minigames (scripts/minigames/): every POINTS_PER_READINESS study points
## become 1 Prüfungssicherheit (scaled by learn_factor like any learning).
const POINTS_PER_READINESS := 40.0
## Each found note makes the study journal give 10 % more, up to +100 %.
const NOTE_BONUS_PER_NOTE := 0.1
const NOTE_BONUS_MAX := 1.0
const HUB_SCENE := "res://scenes/main.tscn"
## Lasting stress offset from events, fades by this much per game hour.
const MOOD_DECAY_PER_HOUR := 4.0
const MOOD_LIMIT := 40.0

## The week (data/week.json): timetable, to-dos, possible finales.
const WEEK_DATA := "res://data/week.json"
const SUMMARY_SCENE := "res://scenes/ui/week_summary.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
## A lecture played during its timetable slot (or up to this many minutes
## before) gives more study points.
const SLOT_EARLY_MINUTES := 30
const LECTURE_BONUS := 1.3
## Mensa and the side job there are open from 11:00 to 15:00.
const MENSA_FROM := "11:00"
const MENSA_TO := "15:00"
## Forgetting: time that is not spent learning (other actions, idling,
## sleeping) slowly takes Prüfungssicherheit away again, at most this share
## of everything learned so far. Grinding one thing and sleeping until the
## deadline therefore costs up to half of it.
const FORGET_PER_HOUR := 1.0
const FORGET_MAX_SHARE := 0.5
## Hours of forgetting per night.
const NIGHT_HOURS := 10.0

var week := 1
var day := 0
var minutes := float(DAY_START)
## False in the menu; reset_week() starts the clock.
var running := false
var started := false
## The clock of a new game starts with the player's first step, so there is
## time to look around and read the HUD (playtest 1: "time goes too fast
## while I still try to understand the mechanics").
var clock_armed := false
## Same relaxing action again within REPEAT_WINDOW game minutes helps less
## (playtest 1: the toilet could be spammed 40× down to 0 % stress).
const REPEAT_WINDOW := 180
const REPEAT_FACTORS := [1.0, 0.5, 0.2, 0.0]
var action_uses := {}   ## action key -> Array of absolute game minutes

var energy := 80.0        ## 0..100, high is good
var satiety := 70.0       ## 0..100, high is good (low = hungry)
var readiness := 10.0     ## Prüfungssicherheit 0..100
var stress := 10.0        ## 0..100, derived, high is bad
var money := 40.0         ## Euro
var mood := 0.0           ## lasting stress offset from events, fades over time

## Set by a Portal before a scene change: name of the Marker3D under
## "Spawns" in the next scene, and a message to show after arriving.
var spawn_point := ""
var arrival_message := ""

## Progress from the minigames ("growing" exam readiness).
var study_points := 0     ## Lernpunkte, all time
var notes_found := 0      ## lost study notes found while cleaning
var minigame_best := {}   ## minigame id -> best score
var minigame_runs := {}   ## minigame id -> finished runs
var minigame_last_day := {}  ## minigame id -> absolute day of the last run

## While a minigame runs the clock stands still. Its time and rewards are
## applied when the player is back in the hub (apply_minigame_result).
var in_minigame := false
var _return_scene := ""
var _return_position := Vector3.ZERO
var _has_return := false
var _minigame_minutes := 0
var _pending_result := {}
## The level (dorm or outside) stays loaded while a minigame runs: hidden,
## paused and out of the 3D render. Coming back is instant instead of
## loading and building the whole campus again (playtest 1: lag and long
## loading after every minigame).
var _parked: Node = null

## NPC encounters (encounters.gd, data/encounters.json).
var story_index := 0         ## next scripted story beat
var story_seen: Array[String] = []
var npc_last_met := {}       ## npc id -> absolute day of the last random encounter
var encounter_seed := randi()  ## per playthrough; random encounters are seeded per NPC and day
var in_dialogue := false     ## clock and player stand still while talking
var in_phone := false        ## clock and player stand still while the phone is open

## Demo week loop.
var week_data := {}          ## data/week.json
var week_runs := {}          ## minigame id -> finished runs this week (to-dos)
var lectures_on_time := 0    ## lectures played during their timetable slot
## Result of the finale minigame: {done, grade, ratio, level, passed, reason}.
## The internal id stays "submission" for every finale.
var submission := {}
## The finale of this playthrough (one entry of week.json "finales", drawn in
## roll_finale): Abgabe, Klausur or Miete + Testat.
var finale := {}
var debt_paid := false
var readiness_earned := 0.0  ## Prüfungssicherheit gained by learning this week
var readiness_forgotten := 0.0  ## taken away again by forgetting (<= FORGET_MAX_SHARE of earned)
var week_over := false
var loops_done := 0

## Settings (menu "Einstellungen"), saved in user://settings.cfg (in the
## browser: IndexedDB). Kantenglättung and shadows are off by default on
## the web, where the playtest showed lag on laptops.
## "quality" 0 high, 1 medium (no shadows/AA, 3D at 80 %), 2 low (3D at
## 60 %, half the crowd). With "auto_quality" the game starts low on a
## software renderer (no GPU) and steps down by itself when FPS stay low.
const SETTINGS_FILE := "user://settings.cfg"
var _web := OS.has_feature("web")
var settings := {"shadows": not _web, "antialias": not _web, "auto_quality": true, "music": true,
	"sounds": true, "fullscreen": false,
	"show_fps": false, "quality": 0}
const QUALITY_NAMES := ["Hoch", "Mittel", "Niedrig"]
const QUALITY_SCALE := [1.0, 0.8, 0.6]
## 3D is never rendered taller than this many pixels (fullscreen on big or
## high-DPI screens halved the FPS in playtest 1); the UI stays sharp.
const MAX_3D_HEIGHT := 900.0
const LOW_FPS := 40.0
var _fps_samples := 0
var _fps_timer := 0.0
var _fps_scene: Node
## Scenes loaded by the loading screen, kept here so they stay in the cache.
var preloaded: Array[Resource] = []
## Random events and side tasks of the week (scripts/events.gd).
var events: EventDirector


func _ready() -> void:
	var f := FileAccess.open(WEEK_DATA, FileAccess.READ)
	if f:
		var data: Variant = JSON.parse_string(f.get_as_text())
		if data is Dictionary:
			week_data = data
	if week_data.is_empty():
		push_error("Could not load " + WEEK_DATA)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE) == OK:
		for key in settings:
			if key != "fullscreen":   # browsers only allow fullscreen after a click
				settings[key] = cfg.get_value("settings", key, settings[key])
	var audio := Audio.new()
	audio.name = "Audio"
	add_child(audio)
	events = EventDirector.new()
	events.name = "Events"
	add_child(events)
	if settings["auto_quality"] and _software_renderer():
		settings["quality"] = 2
	get_window().size_changed.connect(apply_settings)
	apply_settings()


func shadows_on() -> bool:
	return settings["shadows"] and int(settings["quality"]) == 0


## True when WebGL/OpenGL runs on the CPU (no usable GPU / blocklisted
## driver): SwiftShader in Chrome, llvmpipe on Linux, Microsoft Basic Render.
func _software_renderer() -> bool:
	var name := (RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_vendor()).to_lower()
	for s in ["swiftshader", "llvmpipe", "softpipe", "software", "basic render"]:
		if s in name:
			return true
	return false


## FPS watch while walking around: 3 bad seconds in a row (after 3 s to
## settle in a new scene) lower the quality by one step and save it.
func _watch_fps(delta: float) -> void:
	if not settings["auto_quality"] or int(settings["quality"]) >= 2 or in_minigame or not running:
		return
	var scene := get_tree().current_scene
	if scene != _fps_scene:
		_fps_scene = scene
		_fps_timer = -3.0
		_fps_samples = 0
	_fps_timer += delta
	if _fps_timer < 1.0:
		return
	_fps_timer = 0.0
	_fps_samples = _fps_samples + 1 if Engine.get_frames_per_second() < LOW_FPS else 0
	if _fps_samples >= 3:
		_fps_samples = 0
		_fps_timer = -3.0
		set_setting("quality", int(settings["quality"]) + 1)
		message.emit("Grafik automatisch auf „%s“ gestellt (flüssiger)" % QUALITY_NAMES[int(settings["quality"])])


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_FILE)
	apply_settings()


## Applies the settings to the window and to the current level's lights.
## Levels call it again after loading (level.gd).
func apply_settings() -> void:
	var vp := get_viewport()
	var q := int(settings["quality"])
	vp.msaa_3d = Viewport.MSAA_2X if settings["antialias"] and q == 0 else Viewport.MSAA_DISABLED
	var h := maxf(float(get_window().size.y), 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(minf(1.0, MAX_3D_HEIGHT / h) * QUALITY_SCALE[q], 0.3, 1.0)
	var mode := DisplayServer.window_get_mode()
	var full: bool = settings["fullscreen"]
	if full and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not full and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene:
		for light in scene.find_children("*", "DirectionalLight3D", true, false):
			light.shadow_enabled = shadows_on()
	get_tree().call_group("quality_aware", "apply_quality", q)
	var audio := get_node_or_null("Audio")
	if audio:
		audio.apply()


## Draws the finale of the next week (weighted). The menu calls this before
## the intro so the intro can name it; reset_week keeps a drawn finale.
func roll_finale() -> void:
	var pool: Array = week_data.get("finales", [])
	var total := 0.0
	for f in pool:
		total += float(f.get("weight", 1))
	var x := randf() * total
	finale = pool[-1] if not pool.is_empty() else {}
	for f in pool:
		x -= float(f.get("weight", 1))
		if x <= 0.0:
			finale = f
			break


## Intro pages with the finale's mail and note filled in.
func intro_pages() -> PackedStringArray:
	var out := PackedStringArray()
	for page in week_data.get("intro", ["Eine Woche Uni."]):
		out.append(str(page).replace("{finale_mail}", finale.get("mail", "")).replace("{finale_note}", finale.get("note", "")))
	return out


## Start values for a new week ("Neues Spiel"). Keeps an already drawn finale.
func reset_week() -> void:
	if finale.is_empty():
		roll_finale()
	debt_paid = false
	week = 1
	day = 0
	minutes = float(DAY_START)
	running = true
	started = true
	clock_armed = false
	action_uses = {}
	energy = 80.0
	satiety = 70.0
	readiness = 10.0
	stress = 10.0
	money = 40.0
	mood = 0.0
	spawn_point = ""
	arrival_message = ""
	study_points = 0
	notes_found = 0
	minigame_best = {}
	minigame_runs = {}
	minigame_last_day = {}
	in_minigame = false
	_drop_parked()
	_return_scene = ""
	_has_return = false
	_pending_result = {}
	story_index = 0
	story_seen.clear()
	npc_last_met = {}
	encounter_seed = randi()
	in_dialogue = false
	in_phone = false
	week_runs = {}
	lectures_on_time = 0
	submission = {}
	readiness_earned = 0.0
	readiness_forgotten = 0.0
	week_over = false
	events.reset(encounter_seed)
	events.start_day(0)


## A parked level that will not be resumed (new game) is freed.
func _drop_parked() -> void:
	if is_instance_valid(_parked):
		_parked.queue_free()
		get_viewport().disable_3d = false
	_parked = null


## Used by level.gd: a scene started directly from the editor gets a fresh week.
func ensure_started() -> void:
	if not started:
		reset_week()


## True while the player may act (clock runs, nothing on top of the world).
func is_free() -> bool:
	return running and not in_dialogue and not in_phone and not week_over


static func parse_time(text: String) -> int:
	var parts := text.split(":")
	return int(parts[0]) * 60 + int(parts[1])


func schedule_for(d: int) -> Array:
	var out: Array = []
	for e in week_data.get("schedule", []):
		if int(e["day"]) == d:
			out.append(e)
	var f := submission_info()
	if int(f["day"]) == d:
		out.append({"day": d, "start": f["start"], "end": f["end"], "title": f.get("title", "Abgabe"),
			"place": f["place"], "station": "submission"})
	return out


## Week to-dos from week.json plus the finale's own (Abgabe / Klausur / Testat
## and, with debt, "Miete nachzahlen").
func todo_list() -> Array:
	var out: Array = week_data.get("todos", []).duplicate()
	var f := submission_info()
	if f.get("debt", 0) > 0:
		out.append({"text": f.get("debt_todo", "Schulden bezahlen"), "station": "debt", "target": 1})
	out.append({"text": f.get("todo", "Abgabe"), "station": "submission", "target": 1})
	return out


func has_debt() -> bool:
	return float(submission_info().get("debt", 0)) > 0.0 and not debt_paid


## Phone > To-dos: pays the finale's debt at once (5 min). Ends the week if
## the Testat is already passed.
func pay_debt() -> bool:
	var amount := float(submission_info().get("debt", 0))
	if not has_debt() or not is_free():
		return false
	if not can_afford(amount):
		message.emit("Dir fehlen noch %.2f €." % (amount - money))
		return false
	do_action(5, 0.0, 0.0, 0.0, -4.0, -amount)
	debt_paid = true
	message.emit("Miete überwiesen: -%d €. Der Wohnheimplatz ist sicher." % int(amount))
	progress_changed.emit()
	if submission.get("passed", false):
		finish_week()
	return true


## The timetable slot of `station` that runs today right now (or starts within
## SLOT_EARLY_MINUTES), else {}.
func slot_now(station: String) -> Dictionary:
	for e in schedule_for(day):
		if e.get("station", "") != station:
			continue
		if minutes >= parse_time(e["start"]) - SLOT_EARLY_MINUTES and minutes < parse_time(e["end"]):
			return e
	return {}


## The finale (day, start, end, place, kind, ...); falls back to the first
## finale of week.json before one is drawn.
func submission_info() -> Dictionary:
	if not finale.is_empty():
		return finale
	var pool: Array = week_data.get("finales", [])
	return pool[0] if not pool.is_empty() else {"day": 4, "start": "08:00", "end": "18:00", "place": "Gebäude B", "kind": "Abgabe"}


func submission_open() -> bool:
	var s := submission_info()
	return day == int(s["day"]) and minutes >= parse_time(s["start"]) \
			and minutes < parse_time(s["end"]) and not submission.get("done", false)


## 0..1, how easy the submission is: grows with Prüfungssicherheit.
func difficulty() -> float:
	return clampf(readiness / 100.0, 0.0, 1.0)


func difficulty_name() -> String:
	var r := difficulty()
	if r < 0.25:
		return "schwer"
	if r < 0.6:
		return "mittel"
	return "leicht"


func todo_progress(todo: Dictionary) -> int:
	var station: String = todo.get("station", "")
	if station == "submission":
		return 1 if submission.get("done", false) else 0
	if station == "debt":
		return 1 if debt_paid else 0
	return int(week_runs.get(station, 0))


func todos_done() -> int:
	var n := 0
	for t in todo_list():
		if todo_progress(t) >= int(t.get("target", 1)):
			n += 1
	return n


## Bed: ends the day now. On submission day without a submission this ends
## the week (deadline missed).
func sleep_now() -> void:
	if not is_free():
		return
	var s := submission_info()
	if day == int(s["day"]) and (not submission.get("done", false) or has_debt()):
		finish_week("slept")
		return
	var left := DAY_END - minutes
	_forget(left / 60.0)
	# Sleeping early: hunger keeps going, but the extra sleep restores a bit.
	satiety = clampf(satiety + SATIETY_PER_HOUR * left / 60.0, 0.0, 100.0)
	energy = clampf(energy + 2.0 * left / 60.0, 0.0, 100.0)
	minutes = DAY_END
	clock_changed.emit(day, int(minutes))
	_end_day()


## Ends the week and shows the week summary. `reason` when the finale was
## missed: "deadline" or "slept". submission["outcome"] says how it ended:
## "passed", "missed" (not written / not handed in), "failed" (Testat worse
## than pass_grade) or "debt" (rent not paid).
func finish_week(reason := "deadline") -> void:
	if week_over:
		return
	week_over = true
	running = false
	in_phone = false
	if not submission.get("done", false):
		submission = {"done": false, "grade": "5,0", "ratio": 0.0, "passed": false, "reason": reason}
	var outcome := "passed"
	if not submission.get("done", false):
		outcome = "missed"
	elif not submission.get("passed", true):
		outcome = "failed"
	elif has_debt():
		outcome = "debt"
	submission["outcome"] = outcome
	loops_done += 1
	week_finished.emit()
	get_tree().change_scene_to_file.call_deferred(SUMMARY_SCENE)


## Loads another place (scene) and puts the player at `spawn` there.
## A short fade to black hides the frame in which the next place is built.
func travel(scene_path: String, spawn: String, arrival_text := "") -> void:
	Audio.play("whoosh", 0.0)
	spawn_point = spawn
	arrival_message = arrival_text
	var fade := CanvasLayer.new()
	fade.layer = 100
	var black := ColorRect.new()
	black.color = UiStyle.C_BG
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.modulate.a = 0.0
	fade.add_child(black)
	get_tree().root.add_child(fade)
	var t := black.create_tween()
	t.tween_property(black, "modulate:a", 1.0, 0.15)
	t.tween_callback(func() -> void: get_tree().change_scene_to_file(scene_path))
	t.tween_interval(0.1)   # the new scene's first frames
	t.tween_property(black, "modulate:a", 0.0, 0.25)
	t.tween_callback(fade.queue_free)


func _process(delta: float) -> void:
	_watch_fps(delta)
	if not running or not clock_armed or in_minigame or in_dialogue or in_phone:
		return
	_advance(delta * GAME_MINUTES_PER_SECOND, false)
	stress = move_toward(stress, _stress_target(), delta * 4.0)
	stats_changed.emit()


func day_name() -> String:
	return DAY_NAMES[day]


func clock_text() -> String:
	var m := int(minutes)
	return "%02d:%02d" % [m / 60, m % 60]


func is_weekend() -> bool:
	return day >= 5


## Learning multiplier: full stress halves what learning brings.
func learn_factor() -> float:
	return 1.0 - stress / 200.0


func can_afford(cost: float) -> bool:
	return money >= cost


## Applies an action: spends time, then changes stats. Positive readiness
## gains are scaled by learn_factor(). Returns false if money is missing.
func do_action(spend_minutes: int, d_energy := 0.0, d_satiety := 0.0,
		d_readiness := 0.0, d_stress := 0.0, d_money := 0.0) -> bool:
	if d_money < 0.0 and not can_afford(-d_money):
		message.emit("Nicht genug Geld.")
		return false
	var learning := d_readiness > 0.0
	clock_armed = true
	_advance(spend_minutes, learning)
	energy = clampf(energy + d_energy, 0.0, 100.0)
	satiety = clampf(satiety + d_satiety, 0.0, 100.0)
	if learning:
		d_readiness *= learn_factor()
	var before := readiness
	readiness = clampf(readiness + d_readiness, 0.0, 100.0)
	if learning:
		readiness_earned += readiness - before
	stress = clampf(stress + d_stress, 0.0, 100.0)
	mood = clampf(mood + d_stress, -MOOD_LIMIT, MOOD_LIMIT)
	money += d_money
	stats_changed.emit()
	return true


## Effects from events and side tasks: {energy, satiety, stress, money,
## readiness}. Stress goes into mood like an action's stress; no time passes.
func apply_effects(fx: Dictionary) -> void:
	energy = clampf(energy + float(fx.get("energy", 0.0)), 0.0, 100.0)
	satiety = clampf(satiety + float(fx.get("satiety", 0.0)), 0.0, 100.0)
	readiness = clampf(readiness + float(fx.get("readiness", 0.0)), 0.0, 100.0)
	var ds := float(fx.get("stress", 0.0))
	stress = clampf(stress + ds, 0.0, 100.0)
	mood = clampf(mood + ds, -MOOD_LIMIT, MOOD_LIMIT)
	money += float(fx.get("money", 0.0))
	stats_changed.emit()


func absolute_minutes() -> float:
	return absolute_day() * 24 * 60 + minutes


## How much a relaxing action still helps (1 = fully, 0 = not at all),
## from how often it was done in the last REPEAT_WINDOW game minutes.
func repeat_factor(key: String) -> float:
	var now := absolute_minutes()
	var recent := 0
	for t in action_uses.get(key, []):
		if now - float(t) < REPEAT_WINDOW:
			recent += 1
	return REPEAT_FACTORS[mini(recent, REPEAT_FACTORS.size() - 1)]


func note_use(key: String) -> void:
	var list: Array = action_uses.get(key, [])
	list.append(absolute_minutes())
	action_uses[key] = list


## The one thing the player should do next, for the HUD and the arrow:
## {text, station} (station = minigame id or task place, "" = none). Order:
## open submission, a side task due within 3 hours, the next timetable slot
## today (unless cancelled by an event), other side tasks (earliest first),
## the first open to-do, the submission later in the week.
func current_objective() -> Dictionary:
	var s := submission_info()
	if not submission.get("done", false) and submission_open():
		return {"text": "%s: %s, bis %s" % [s.get("action", "Abgeben"), s["place"], s["end"]], "station": "submission"}
	if has_debt() and can_afford(float(s["debt"])):
		return {"text": "Miete überweisen: %d € (Handy > To-dos)" % int(s["debt"]), "station": ""}
	var tasks := events.open_tasks()
	tasks.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["due"] < y["due"])
	if not tasks.is_empty() and float(tasks[0]["due"]) - absolute_minutes() <= 180.0:
		return _task_objective(tasks[0])
	for e in schedule_for(day):
		var station: String = e.get("station", "")
		if station == "submission" or minutes >= parse_time(e["end"]):
			continue
		if station == "lecture" and events.lecture_closed():
			continue
		var now := minutes >= parse_time(e["start"]) - SLOT_EARLY_MINUTES
		return {"text": "%s %s: %s, %s" % ["JETZT" if now else e["start"], e["title"], e["place"],
			"Bonus ×%.1f" % LECTURE_BONUS], "station": station}
	if has_debt() and mensa_open():
		return {"text": "Nebenjob in der Mensa: noch %.2f € für die Miete" % (float(s["debt"]) - money), "station": "mensa_job"}
	if not tasks.is_empty():
		return _task_objective(tasks[0])
	for t in week_data.get("todos", []):
		var station: String = t.get("station", "")
		if station != "submission" and todo_progress(t) < int(t.get("target", 1)):
			return {"text": "%s  %d/%d" % [t["text"], todo_progress(t), int(t.get("target", 1))], "station": station}
	if has_debt():
		return {"text": "Miete: noch %.2f € bis %s %s (Nebenjob Mensa %s–%s)" % [float(s["debt"]) - money,
			DAY_NAMES[int(s["day"])].substr(0, 2), s["end"], MENSA_FROM, MENSA_TO], "station": "mensa_job"}
	if not submission.get("done", false):
		return {"text": "%s %s ab %s, %s" % [s.get("kind", "Abgabe"), DAY_NAMES[int(s["day"])], s["start"], s["place"]], "station": "submission"}
	return {"text": "Alles erledigt. Ausruhen!", "station": ""}


func mensa_open() -> bool:
	return minutes >= parse_time(MENSA_FROM) and minutes < parse_time(MENSA_TO)


func _task_objective(t: Dictionary) -> Dictionary:
	var place: String = t["def"].get("place", "")
	return {"text": "Aufgabe: %s (bis %s)" % [t["def"]["text"], events.due_text(t)],
		"station": "" if place == "mail" else place}


## "noch 3 Tage" / "noch 4:20 h" until the submission deadline (playable
## hours only, nights do not count).
func deadline_countdown() -> String:
	var s := submission_info()
	var due := int(s["day"])
	if due - day > 1:
		return "noch %d Tage" % (due - day)
	var left := float(parse_time(s["end"])) - minutes
	if due > day:
		left = (DAY_END - minutes) + (parse_time(s["end"]) - DAY_START)
	left = maxf(left, 0.0)
	return "noch %d:%02d h" % [int(left) / 60, int(left) % 60]


## Study-point multiplier from found notes (used by the study journal).
## `extra`: notes not counted yet (preview on a results screen).
func note_multiplier(extra := 0) -> float:
	return 1.0 + minf((notes_found + extra) * NOTE_BONUS_PER_NOTE, NOTE_BONUS_MAX)


## Adds study points and found notes (minigames, encounters). Notes can
## also be lost (lent to someone), never below 0.
func add_progress(points: int, notes: int) -> void:
	study_points += points
	notes_found = maxi(notes_found + notes, 0)
	progress_changed.emit()


## Prüfungssicherheit for `points` study points before learn_factor.
func points_to_readiness(points: int) -> float:
	return points / POINTS_PER_READINESS


func total_runs() -> int:
	var n := 0
	for id in minigame_runs:
		n += int(minigame_runs[id])
	return n


func met_today(npc_id: String) -> bool:
	return int(npc_last_met.get(npc_id, -1)) == absolute_day()


func mark_met(npc_id: String) -> void:
	npc_last_met[npc_id] = absolute_day()


## How much Prüfungssicherheit `points` study points bring right now.
func readiness_for_points(points: int) -> float:
	return points / POINTS_PER_READINESS * learn_factor()


func absolute_day() -> int:
	return (week - 1) * DAY_NAMES.size() + day


func minigame_done_today(id: String) -> bool:
	return int(minigame_last_day.get(id, -1)) == absolute_day()


## Opens a full-screen minigame. The player comes back to `return_position`
## in the current scene; `spend_minutes` is charged on return.
func start_minigame(scene_path: String, return_position: Vector3, spend_minutes: int) -> void:
	_return_scene = get_tree().current_scene.scene_file_path
	_return_position = return_position
	_has_return = true
	_minigame_minutes = spend_minutes
	_pending_result = {}
	in_minigame = true
	Audio.music("focus")
	_open_minigame.call_deferred(scene_path)


func _open_minigame(scene_path: String) -> void:
	var tree := get_tree()
	var level := tree.current_scene
	var ps := load(scene_path) as PackedScene
	if not level is Node3D or ps == null:
		tree.change_scene_to_file(scene_path)
		return
	_set_parked(level, true)
	_parked = level
	var game := ps.instantiate()
	tree.root.add_child(game)
	tree.current_scene = game


## Hides and pauses a level (or shows and resumes it again).
func _set_parked(level: Node, parked: bool) -> void:
	level.process_mode = Node.PROCESS_MODE_DISABLED if parked else Node.PROCESS_MODE_INHERIT
	(level as Node3D).visible = not parked
	for c in level.get_children():
		if c is CanvasLayer:
			c.visible = not parked
	get_viewport().disable_3d = parked


func minigame_minutes() -> int:
	return _minigame_minutes


## Called by the minigame when the player leaves it. `result` keys: id, title,
## completed, score, points, notes, d_energy, d_stress.
func end_minigame(result: Dictionary) -> void:
	in_minigame = false
	Audio.music("campus")
	_pending_result = result
	if is_instance_valid(_parked):
		_resume_level.call_deferred()
		return
	var scene := _return_scene if _return_scene != "" else HUB_SCENE
	get_tree().change_scene_to_file.call_deferred(scene)


## Back to the parked level: the player still stands where they left.
func _resume_level() -> void:
	var tree := get_tree()
	var game := tree.current_scene
	var level := _parked
	_parked = null
	_has_return = false
	_set_parked(level, false)
	tree.current_scene = level
	if game and game != level:
		game.queue_free()
	apply_minigame_result()


## Used by level.gd after loading: where the player stood before the minigame.
func take_return_position() -> Variant:
	if not _has_return:
		return null
	_has_return = false
	return _return_position


## Called by level.gd once the hub is loaded (so the HUD sees the changes).
func apply_minigame_result() -> void:
	if _pending_result.is_empty():
		return
	var r := _pending_result
	_pending_result = {}
	var title: String = r.get("title", "Minispiel")
	if not r.get("completed", false):
		message.emit(title + " abgebrochen.")
		return
	var id: String = r.get("id", "")
	var points := int(r.get("points", 0))
	var notes := int(r.get("notes", 0))
	minigame_runs[id] = int(minigame_runs.get(id, 0)) + 1
	minigame_best[id] = maxi(int(minigame_best.get(id, 0)), int(r.get("score", 0)))
	minigame_last_day[id] = absolute_day()
	week_runs[id] = int(week_runs.get(id, 0)) + 1
	if r.get("on_time", false):
		lectures_on_time += 1
	if id == "submission":
		var grade: String = r.get("grade", "5,0")
		submission = {"done": true, "grade": grade, "ratio": r.get("ratio", 0.0),
				"level": r.get("level", ""), "passed": grade_passes(grade)}
	study_points += points
	notes_found += notes
	progress_changed.emit()
	var text := "%s: +%d Lernpunkte" % [title, points] if points > 0 else title + ": erledigt"
	if notes > 0:
		text += " · %d Notiz%s gefunden" % [notes, "en" if notes > 1 else ""]
	message.emit(text)
	var d_money := float(r.get("d_money", 0.0))
	if d_money < 0.0 and not can_afford(-d_money):
		d_money = -money   # paid what was left (the trigger checks before)
	do_action(_minigame_minutes, float(r.get("d_energy", 0.0)), float(r.get("d_satiety", 0.0)),
			points / POINTS_PER_READINESS, float(r.get("d_stress", 0.0)), d_money)
	events.place_done(id)
	if id == "submission":
		if submission["passed"] and has_debt():
			message.emit("%s bestanden (%s)! Jetzt noch die Miete bis %s überweisen (Handy > To-dos)." % [
				submission_info().get("kind", "Testat"), submission["grade"], submission_info()["end"]])
		else:
			finish_week()


## True if `grade` ("2,3") is at least the finale's pass_grade (if it has one).
func grade_passes(grade: String) -> bool:
	var limit: String = submission_info().get("pass_grade", "")
	return limit == "" or grade.replace(",", ".").to_float() <= limit.replace(",", ".").to_float() + 0.001


## How much Prüfungssicherheit can still be forgotten.
func forgettable() -> float:
	return maxf(readiness_earned * FORGET_MAX_SHARE - readiness_forgotten, 0.0)


func _forget(hours: float) -> void:
	var amount := minf(FORGET_PER_HOUR * hours, minf(forgettable(), readiness))
	if amount <= 0.0:
		return
	readiness -= amount
	readiness_forgotten += amount


## `learning`: the time is spent learning, so nothing is forgotten.
func _advance(game_minutes: float, learning := false) -> void:
	var hours := game_minutes / 60.0
	if not learning:
		_forget(hours)
	energy = clampf(energy + ENERGY_PER_HOUR * float(events.mod("energy_drain", 1.0)) * hours, 0.0, 100.0)
	satiety = clampf(satiety + SATIETY_PER_HOUR * hours, 0.0, 100.0)
	mood = move_toward(mood, 0.0, MOOD_DECAY_PER_HOUR * hours)
	minutes += game_minutes
	clock_changed.emit(day, int(minutes))
	var s := submission_info()
	if running and day == int(s["day"]) and minutes >= parse_time(s["end"]) \
			and (not submission.get("done", false) or has_debt()):
		finish_week()
		return
	if minutes >= DAY_END and running:
		_end_day()
		return
	events.tick()


## Stress comes from being tired, hungry and from the deadline at the end of
## the week getting closer while readiness is low.
func _stress_target() -> float:
	var body := (100.0 - energy) * 0.3 + (100.0 - satiety) * 0.3
	var week_progress := clampf((day + (minutes - DAY_START) / (DAY_END - DAY_START)) / 5.0, 0.0, 1.0)
	var deadline := week_progress * 45.0 * (1.0 - readiness / 100.0)
	if is_weekend():
		deadline *= 0.3
	return clampf(body + deadline + mood, 0.0, 100.0)


func _end_day() -> void:
	running = false
	minutes = DAY_END
	day_ended.emit(day)
	await get_tree().create_timer(2.5).timeout
	if week_over:
		return
	_forget(NIGHT_HOURS)
	energy = clampf(energy + SLEEP_ENERGY, 0.0, 100.0)
	satiety = clampf(satiety + NIGHT_SATIETY, 0.0, 100.0)
	day += 1
	if day >= DAY_NAMES.size():
		day = 0
		week += 1
	minutes = DAY_START
	running = true
	events.start_day(day)
	day_started.emit(day)
	clock_changed.emit(day, int(minutes))
	stats_changed.emit()
