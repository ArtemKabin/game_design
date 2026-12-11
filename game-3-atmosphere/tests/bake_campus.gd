extends SceneTree
## Dev tool: builds the campus from data/hka_site.json (site.gd) and saves it
## as scenes/campus_baked.scn, which outside.tscn instances. Run after
## changing the site data, site.gd or site_building.gd:
##   Godot --headless --path game-3-atmosphere -s res://tests/bake_campus.gd

const OUT := "res://scenes/campus_baked.scn"


func _init() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var outside: Node = load("res://scenes/outside.tscn").instantiate()
	root.add_child(outside)   # door stations (group door_station) must be in the tree
	var campus: Node3D = outside.get_node("Campus")
	campus.call("_build")
	var fresh := Node3D.new()
	fresh.name = "Campus"
	fresh.set_script(campus.get_script())
	for c in campus.get_children():
		if c.is_queued_for_deletion():
			continue
		campus.remove_child(c)
		fresh.add_child(c)
	_own(fresh, fresh)
	var ps := PackedScene.new()
	var err := ps.pack(fresh)
	if err == OK:
		err = ResourceSaver.save(ps, OUT, ResourceSaver.FLAG_COMPRESS)
	print("bake_campus: %s (%d nodes) -> %s" % [error_string(err), _count(fresh), OUT])
	fresh.free()
	quit(0 if err == OK else 1)


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _count(c)
	return k
