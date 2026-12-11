class_name TaskSpot
extends Interactable
## The place of a side task (data/events.json "place"): Packstation,
## Waschmaschine, Briefkasten, ... Only active and marked (icon, pulsing
## disc, map arrow target) while a task for `place` is open; E does it
## (costs the task's minutes) and GameState.events books the reward.

@export var place := ""

var _disc: MeshInstance3D


func _ready() -> void:
	super()
	_disc = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.7
	mesh.bottom_radius = 0.7
	mesh.height = 0.01
	mesh.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(UiStyle.C_MARKER, 0.5)
	mesh.material = mat
	_disc.mesh = mesh
	_disc.position.y = 0.03
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_disc)
	GameState.progress_changed.connect(_refresh)
	_refresh()


func is_active() -> bool:
	return not GameState.events.open_task_at(place).is_empty()


func _refresh() -> void:
	var on := is_active()
	set_deferred("monitoring", on)
	_disc.visible = on
	if _icon_sprite:
		_icon_sprite.visible = on


func prompt() -> String:
	var t := GameState.events.open_task_at(place)
	if t.is_empty():
		return ""
	var def: Dictionary = t["def"]
	return "[E] %s  ·  %d min  ·  bis %s" % [def["text"], int(def.get("minutes", 0)), GameState.events.due_text(t)]


func interact() -> void:
	var t := GameState.events.open_task_at(place)
	if t.is_empty() or not GameState.is_free():
		return
	if GameState.do_action(int(t["def"].get("minutes", 0))):
		GameState.events.place_done(place)
		_refresh()
		get_tree().call_group("player", "refresh_focus")
