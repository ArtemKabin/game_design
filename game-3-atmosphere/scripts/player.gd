class_name Player
extends CharacterBody3D
## Student as a simple bean (capsule, 0.6 m wide, 1.75 m tall, feet at y = 0).
## 1 unit = 1 m. Movement is relative to the camera.

signal interactable_changed(target: Interactable)

## Playtest 1: "the character walks a bit too slowly" (campus is 1:1).
const WALK_SPEED := 4.3     ## m/s, brisk walk (real walk is ~1.4)
const SPRINT_SPEED := 7.0   ## m/s, running late
const ACCEL := 30.0         ## m/s²
const GRAVITY := 9.8

var _nearby: Array[Interactable] = []
var _focus: Interactable


func _ready() -> void:
	add_to_group("player")
	_build_map_marker()


## "Du bist hier" for the map view (playtest 1 asked for a location marker):
## a big pulsing ring and label, only shown while the camera is in overview.
var _map_marker: Node3D
var _map_ring: Node3D

func _build_map_marker() -> void:
	_map_marker = Node3D.new()
	add_child(_map_marker)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 5.0
	tm.outer_radius = 7.0
	tm.rings = 24
	tm.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = UiStyle.C_MARKER
	mat.no_depth_test = true
	mat.render_priority = 30
	tm.material = mat
	ring.mesh = tm
	ring.position.y = 0.5
	var holder := Node3D.new()
	_map_marker.add_child(holder)
	_map_ring = holder
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ring)
	var l := Label3D.new()
	l.text = "Du"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.0009
	l.font_size = 30
	l.outline_size = 10
	l.modulate = UiStyle.C_MARKER
	l.no_depth_test = true
	l.render_priority = 31
	l.outline_render_priority = 30
	l.position.y = 4.0
	l.offset.y = 40
	_map_marker.add_child(l)
	_map_marker.visible = false
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "scale", Vector3.ONE * 1.4, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	var rig := scene.get_node_or_null("CameraRig") if scene else null
	_map_marker.visible = rig != null and rig.get("overview") == true
	if _map_marker.visible:
		_map_ring.scale = Vector3.ONE * clampf(float(rig.get("overview_distance")) / 130.0, 0.5, 5.0)


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(input.x, 0.0, input.y)
	var cam := get_viewport().get_camera_3d()
	if cam:
		dir = dir.rotated(Vector3.UP, cam.global_rotation.y)
	if not GameState.is_free():
		dir = Vector3.ZERO
	elif dir != Vector3.ZERO and not GameState.clock_armed:
		GameState.clock_armed = true   # the week starts with the first step

	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(dir * speed, ACCEL * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	_update_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _focus and GameState.is_free():
		_focus.interact()
		get_viewport().set_input_as_handled()


func add_interactable(i: Interactable) -> void:
	if not _nearby.has(i):
		_nearby.append(i)


func remove_interactable(i: Interactable) -> void:
	_nearby.erase(i)


## Prompt text may change after an action (e.g. relief wearing off).
func refresh_focus() -> void:
	interactable_changed.emit(_focus)


func _update_focus() -> void:
	var best: Interactable = null
	var best_d := INF
	for i in _nearby:
		var d := global_position.distance_squared_to(i.global_position)
		if d < best_d:
			best_d = d
			best = i
	if best != _focus:
		_focus = best
		interactable_changed.emit(_focus)
