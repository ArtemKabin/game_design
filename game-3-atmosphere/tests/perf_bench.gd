extends Node
## Dev tool: measures load time and frame cost of the big scenes (needs a window
## for draw calls):
##   Godot --path game-3-atmosphere res://tests/perf_bench.tscn
## Prints load/instantiate/_ready time per scene, then averages over 240 frames:
## draw calls, primitives, node and object count.

const SCENES := ["res://scenes/main.tscn", "res://scenes/outside.tscn"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var gs: Node = get_tree().root.get_node("GameState")
	gs.call("reset_week")
	for path in SCENES:
		var t0 := Time.get_ticks_usec()
		var ps: PackedScene = load(path)
		var t1 := Time.get_ticks_usec()
		var inst := ps.instantiate()
		var t2 := Time.get_ticks_usec()
		get_tree().root.add_child(inst)
		get_tree().current_scene = inst
		var t3 := Time.get_ticks_usec()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var t4 := Time.get_ticks_usec()
		print("%s: load %.0f ms, instantiate %.0f ms, ready %.0f ms, first frame %.0f ms" % [path,
			(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0])
		for i in 30:
			await get_tree().process_frame
		var frame := 0.0
		var n := 240
		var tf := Time.get_ticks_usec()
		for i in n:
			await get_tree().process_frame
		frame = (Time.get_ticks_usec() - tf) / 1000.0 / n
		# TIME_PROCESS/TIME_PHYSICS_PROCESS refresh only about once a second and
		# repeat the loading spike, so only the measured frame time is printed.
		# Run with --disable-vsync, else the frame time is the monitor's refresh.
		print("  avg frame %.2f ms, draw calls %d, primitives %d, objects %d, nodes %d" % [
			frame,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		inst.queue_free()
		await get_tree().process_frame
	get_tree().quit()
