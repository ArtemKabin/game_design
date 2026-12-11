class_name EventDirector
extends Node
## Random events of the week (data/events.json). Lives under GameState as
## "Events" (no extra autoload); GameState.events points to it.
##
## * 08:00 every day: one morning event (Monday: the fixed welcome message
##   plus one), sometimes a second one, and maybe a new side task.
## * 10:00-18:00: per game hour a small chance of a daytime event (at most
##   one per day), which can create a side task.
## * Side tasks have a place and a deadline (at most 3 open). Done in time:
##   reward; missed: penalty and a message that says why.
## * Modifiers (food_price, lecture_closed, energy_drain, points_<id>) last
##   until their time, at most until the end of the day.
## * Storylines: STORIES_PER_WEEK of them per week, each a few beats on
##   later days. A beat asks for a decision (Encounters.ask, clock stops);
##   later beats depend on what was chosen ("requires": {"choice": key}).
## Draws are seeded per playthrough and day (GameState.encounter_seed), so
## the same week always plays the same way with the same seed.

signal inbox_changed

const DATA_PATH := "res://data/events.json"
const MAX_OPEN_TASKS := 3
const SECOND_EVENT_CHANCE := 0.3
const MORNING_TASK_CHANCE := 0.5
const DAYTIME_CHANCE := 0.15   ## per game hour 10:00-18:00
const DAYTIME_FROM := 10 * 60
const DAYTIME_TO := 18 * 60
const STORIES_PER_WEEK := 2

var _data := {}
var _tasks_by_id := {}
var _rng := RandomNumberGenerator.new()
var _seed := 0

var inbox: Array = []       ## {day, time, text, icon}
var unread := 0
var modifiers := {}         ## name -> {value, until (absolute minutes)}
var tasks: Array = []       ## {id, state: open/done/missed, due (absolute minutes), def}
var used := {}              ## event/task id -> true (once per week)
var _daytime_done := -1     ## day of the last daytime event
var _last_hour := -1
var stories: Array = []     ## storyline defs drawn for this week
var story_choice := {}      ## storyline id -> key of the last choice
var beats_done := {}        ## "storyline id/beat index" -> true
var decisions := 0
var _asking := false
var _queue: Array[String] = []   ## toasts waiting until the player is free
var _next_toast := 0              ## msec; toasts 4 s apart so each can be read
const TOAST_GAP_MS := 5500


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		_data = parsed
	else:
		push_warning("Events: could not load " + DATA_PATH)
	for t in _data.get("tasks", []):
		_tasks_by_id[t["id"]] = t


func reset(seed_value: int) -> void:
	_seed = seed_value
	inbox.clear()
	unread = 0
	modifiers.clear()
	tasks.clear()
	used.clear()
	_queue.clear()
	_daytime_done = -1
	_last_hour = -1
	story_choice.clear()
	beats_done.clear()
	_history.clear()
	decisions = 0
	_asking = false
	_rng.seed = hash([_seed, "stories"])
	stories.clear()
	var pool: Array = _data.get("storylines", []).duplicate()
	for i in STORIES_PER_WEEK:
		var pick := _pick(pool, 0)
		if pick.is_empty():
			break
		stories.append(pick)
		pool.erase(pick)
	inbox_changed.emit()


# --- Queries ----------------------------------------------------------------------

## Current value of a modifier (default when not active).
func mod(name: String, default: Variant = null) -> Variant:
	var m: Dictionary = modifiers.get(name, {})
	if m.is_empty() or GameState.absolute_minutes() >= float(m["until"]):
		return default
	return m["value"]


func points_mult(minigame_id: String) -> float:
	return float(mod("points_" + minigame_id, 1.0))


func food_price() -> float:
	return float(mod("food_price", 1.0))


func lecture_closed() -> bool:
	return mod("lecture_closed", false) == true


func open_tasks() -> Array:
	return tasks.filter(func(t: Dictionary) -> bool: return t["state"] == "open")


func open_task_at(place: String) -> Dictionary:
	for t in open_tasks():
		if t["def"].get("place", "") == place:
			return t
	return {}


## "heute 20:00" / "Do 18:00"
func due_text(t: Dictionary) -> String:
	var due := int(t["due"])
	var d := due / (24 * 60)
	var m := due % (24 * 60)
	var when: String = "heute" if d == GameState.absolute_day() else GameState.DAY_NAMES[d % 7].substr(0, 2)
	return "%s %02d:%02d" % [when, m / 60, m % 60]


# --- Flow (called by GameState) ------------------------------------------------------

func start_day(day: int) -> void:
	_rng.seed = hash([_seed, day, "morning"])
	for e in _data.get("morning", []):
		if int(e.get("fixed_day", -1)) == day and not used.has(e["id"]):
			_fire(e)
	var picked := _pick(_data.get("morning", []), day)
	if not picked.is_empty():
		_fire(picked)
		if _rng.randf() < SECOND_EVENT_CHANCE:
			var second := _pick(_data.get("morning", []), day)
			if not second.is_empty():
				_fire(second)
	if open_tasks().size() < MAX_OPEN_TASKS and _rng.randf() < MORNING_TASK_CHANCE:
		var pool: Array = _data.get("tasks", []).filter(func(t: Dictionary) -> bool: return not t.get("only_from_event", false))
		var task := _pick(pool, day)
		if not task.is_empty():
			add_task(task["id"])


## Every clock change: modifiers run out, deadlines pass, daytime events.
func tick() -> void:
	var now := GameState.absolute_minutes()
	for t in open_tasks():
		if now >= float(t["due"]):
			_miss(t)
	var hour := int(GameState.minutes) / 60
	if hour != _last_hour:
		_last_hour = hour
		_roll_daytime()
	_flush()


func _process(_delta: float) -> void:
	if not _queue.is_empty():
		_flush()
	elif not stories.is_empty():
		_try_story()


## A minigame or task spot was finished: completes the open task there.
func place_done(place: String) -> void:
	var t := open_task_at(place)
	if t.is_empty():
		return
	t["state"] = "done"
	var def: Dictionary = t["def"]
	GameState.apply_effects(def.get("reward", {}))
	_post(def.get("done_text", def["text"] + ": erledigt."), def.get("icon", "todos"))
	GameState.progress_changed.emit()


func add_task(id: String) -> void:
	var def: Dictionary = _tasks_by_id.get(id, {})
	if def.is_empty() or used.has(id) or open_tasks().size() >= MAX_OPEN_TASKS:
		return
	used[id] = true
	var due_def: Dictionary = def.get("due", {})
	var day := GameState.absolute_day()
	var due_day := int(due_def.get("day", day + int(due_def.get("day_offset", 0))))
	var due_min := GameState.parse_time(due_def.get("time", "22:00"))
	# Tasks never run past Friday of this week (the end of the run).
	due_day = mini(due_day, day - GameState.day + 4)
	if due_day == day and due_min <= GameState.minutes + 60:
		due_min = mini(int(GameState.minutes) + 180, GameState.DAY_END)
	tasks.append({"id": id, "state": "open", "due": due_day * 24 * 60 + due_min, "def": def})
	var t: Dictionary = tasks[-1]
	_post("Neue Aufgabe: %s  ·  bis %s" % [def["text"], due_text(t)], def.get("icon", "todos"))
	GameState.progress_changed.emit()


# --- Storylines -----------------------------------------------------------------------

## The next beat that is due now: right day (or one day late), time
## reached, its required choice made. {} if none. `story` is set in the result.
func next_beat() -> Dictionary:
	for st in stories:
		var beats: Array = st.get("beats", [])
		for i in beats.size():
			var b: Dictionary = beats[i]
			var key := "%s/%d" % [st["id"], i]
			if beats_done.has(key):
				continue
			var d := int(b.get("day", 0))
			if GameState.day < d or GameState.day > d + 1:
				continue
			if GameState.day == d and GameState.minutes < GameState.parse_time(b.get("at", "08:00")):
				continue
			var req: Dictionary = b.get("requires", {})
			if req.has("choice") and not _chosen_before(st["id"], req["choice"]):
				continue
			return {"story": st, "beat": b, "key": key}
	return {}


## Shows the next due beat as a decision box (only when the player is free
## in a level, after the first step, with no toast waiting).
func _try_story() -> void:
	if _asking or not GameState.clock_armed or not GameState.is_free() or not _queue.is_empty():
		return
	var scene := get_tree().current_scene
	if scene == null or not scene is Node3D:
		return
	var next := next_beat()
	if not next.is_empty():
		show_beat(next)


func show_beat(next: Dictionary) -> void:
	var st: Dictionary = next["story"]
	var b: Dictionary = next["beat"]
	beats_done[next["key"]] = true
	_post("%s: %s" % [st.get("title", ""), b["text"]], st.get("icon", "contacts"))
	_queue.pop_back()   # shown in the box, no toast
	if b.has("effects"):
		GameState.apply_effects(b["effects"])
	var choices: Array = b.get("choices", [{"label": "OK"}])
	var shown: Array = []
	for c in choices:
		var cost := -float(c.get("effects", {}).get("money", 0.0))
		shown.append({"label": c.get("label", "OK"), "disabled": cost > 0.0 and not GameState.can_afford(cost)})
	_asking = true
	Encounters.ask(st.get("npc", ""), st.get("name", ""), b["text"], shown, _on_choice.bind(st, choices))


func _on_choice(index: int, st: Dictionary, choices: Array) -> void:
	_asking = false
	var c: Dictionary = choices[index]
	if c.has("key"):
		story_choice[st["id"]] = c["key"]
		_history.append("%s/%s" % [st["id"], c["key"]])
		decisions += 1
		inbox.append({"day": GameState.day, "time": GameState.clock_text(),
			"text": "Deine Entscheidung: " + c.get("label", ""), "icon": st.get("icon", "contacts")})
		inbox_changed.emit()
	var fx: Dictionary = c.get("effects", {})
	var mins := int(c.get("minutes", 0))
	if mins > 0:
		GameState.do_action(mins, float(fx.get("energy", 0.0)), float(fx.get("satiety", 0.0)),
			float(fx.get("readiness", 0.0)), float(fx.get("stress", 0.0)), float(fx.get("money", 0.0)))
	elif not fx.is_empty():
		GameState.apply_effects(fx)
	var week_end := (GameState.absolute_day() - GameState.day + 4) * 24 * 60 + GameState.DAY_END
	for name in c.get("modifiers", {}):
		modifiers[name] = {"value": c["modifiers"][name], "until": week_end}
	GameState.progress_changed.emit()


var _history: Array[String] = []   ## "storyline/key" of every choice this week

func _chosen_before(story_id: String, key: String) -> bool:
	return ("%s/%s" % [story_id, key]) in _history


func summary_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for t in tasks:
		var def: Dictionary = t["def"]
		match t["state"]:
			"done":
				lines.append("Erledigt: " + def.get("done_text", def["text"]))
			"missed":
				lines.append("Verpasst: " + def.get("missed_text", def["text"]))
			_:
				lines.append("Offen: " + def["text"])
	return lines


# --- Internals ------------------------------------------------------------------------

func _roll_daytime() -> void:
	var day := GameState.day
	if _daytime_done == day or GameState.minutes < DAYTIME_FROM or GameState.minutes >= DAYTIME_TO:
		return
	_rng.seed = hash([_seed, day, "daytime", _last_hour])
	if _rng.randf() >= DAYTIME_CHANCE:
		return
	var e := _pick(_data.get("daytime", []), day)
	if e.is_empty():
		return
	if e.has("task") and open_tasks().size() >= MAX_OPEN_TASKS:
		return
	_daytime_done = day
	_fire(e)


## Weighted draw from `pool`: right day, requirements met, not used this week.
func _pick(pool: Array, day: int) -> Dictionary:
	var options: Array = []
	var total := 0.0
	for e in pool:
		if used.has(e["id"]) or e.has("fixed_day"):
			continue
		if e.has("days") and not (day in e["days"]):
			continue
		if not _requirements_met(e.get("requires", {}), day):
			continue
		if e.has("task") and used.has(e["task"]):
			continue
		options.append(e)
		total += float(e.get("weight", 1))
	if options.is_empty():
		return {}
	var r := _rng.randf() * total
	for e in options:
		r -= float(e.get("weight", 1))
		if r <= 0.0:
			return e
	return options[-1]


func _requirements_met(req: Dictionary, day: int) -> bool:
	if req.has("slot"):
		var found := false
		for s in GameState.schedule_for(day):
			if s.get("station", "") == req["slot"]:
				found = true
		if not found:
			return false
	if req.has("before") and GameState.minutes >= GameState.parse_time(req["before"]):
		return false
	return true


func _fire(e: Dictionary) -> void:
	used[e["id"]] = true
	var until := GameState.absolute_day() * 24 * 60 + GameState.DAY_END
	if e.has("until"):
		until = GameState.absolute_day() * 24 * 60 + GameState.parse_time(e["until"])
	for name in e.get("modifiers", {}):
		modifiers[name] = {"value": e["modifiers"][name], "until": until}
	_post(e["text"], e.get("icon", "messages"))
	if e.has("effects"):
		GameState.apply_effects(e["effects"])
	if int(e.get("minutes", 0)) > 0:
		GameState.do_action(int(e["minutes"]))
	if e.has("task"):
		add_task(e["task"])


func _miss(t: Dictionary) -> void:
	t["state"] = "missed"
	var def: Dictionary = t["def"]
	GameState.apply_effects(def.get("penalty", {}))
	_post(def.get("missed_text", "Verpasst: " + def["text"]), "deadline")
	GameState.progress_changed.emit()


func _post(text: String, icon: String) -> void:
	inbox.append({"day": GameState.day, "time": GameState.clock_text(), "text": text, "icon": icon})
	unread += 1
	_queue.append(text)
	inbox_changed.emit()


## Toasts wait until the player can read them (not in a minigame, dialogue,
## phone, or before the first step of the week).
func _flush() -> void:
	if _queue.is_empty() or not GameState.clock_armed or not GameState.is_free():
		return
	var scene := get_tree().current_scene
	if scene == null or not scene is Node3D or Time.get_ticks_msec() < _next_toast:
		return
	_next_toast = Time.get_ticks_msec() + TOAST_GAP_MS
	GameState.message.emit("Neue Nachricht: " + _queue.pop_front())
