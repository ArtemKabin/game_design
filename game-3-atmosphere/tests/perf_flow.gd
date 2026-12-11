extends Node
## Dev tool (needs a window): times the real flow like a player sees it.
##   Godot --path game-3-atmosphere res://tests/perf_flow.tscn
## Menu -> loading screen -> dorm, then the first walk outside (longest frame
## right after the change), a minigame and back (park and resume), and the
## average frame time outside.


func _ready() -> void:
	_run.call_deferred()


func _wait_for(path: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path:
		await get_tree().process_frame


## Longest frame (ms) over the next n frames.
func _worst(n: int) -> float:
	var worst := 0.0
	for i in n:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	return worst


func _run() -> void:
	var dummy := Node.new()
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait_for("res://scenes/ui/main_menu.tscn")
	await _worst(5)
	var t0 := Time.get_ticks_msec()
	get_tree().current_scene.call("_start_game")
	await _wait_for("res://scenes/main.tscn")
	print("loading screen until dorm: %d ms" % (Time.get_ticks_msec() - t0))
	print("  worst dorm frame: %.0f ms" % await _worst(30))
	t0 = Time.get_ticks_msec()
	GameState.travel("res://scenes/outside.tscn", "DormEntrance")
	await _wait_for("res://scenes/outside.tscn")
	var w := await _worst(30)
	print("dorm -> outside: %d ms, worst frame after: %.0f ms" % [Time.get_ticks_msec() - t0, w])
	t0 = Time.get_ticks_msec()
	GameState.start_minigame("res://scenes/minigames/lecture.tscn", Vector3.ZERO, 90)
	await _wait_for("res://scenes/minigames/lecture.tscn")
	print("outside -> minigame: %d ms" % (Time.get_ticks_msec() - t0))
	await _worst(10)
	t0 = Time.get_ticks_msec()
	GameState.end_minigame({"id": "lecture", "title": "Vorlesung", "completed": false})
	await _wait_for("res://scenes/outside.tscn")
	w = await _worst(10)
	print("minigame -> outside: %d ms, worst frame after: %.0f ms" % [Time.get_ticks_msec() - t0, w])
	var t := Time.get_ticks_usec()
	for i in 300:
		await RenderingServer.frame_post_draw
	print("outside avg frame: %.2f ms, draw calls %d, primitives %d" % [(Time.get_ticks_usec() - t) / 300000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
