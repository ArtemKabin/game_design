class_name Interactable
extends Area3D
## A place on campus where the player can do something with E.
## Every action costs time and changes stats (see GameState.do_action).

@export var title := "Aktion"
@export var minutes := 30
@export var d_energy := 0.0
@export var d_satiety := 0.0
@export var d_readiness := 0.0
@export var d_stress := 0.0
@export var d_money := 0.0
## Radius of the trigger zone in metres (only used if no shape child exists).
@export var radius := 1.5
## Optional text shown instead of "title (n min)" after the action.
@export var note := ""
## Pixel icon floating above the spot (Icons), "" = picked from the title.
@export var icon_name := ""
@export var show_icon := true

var _icon_sprite: Sprite3D


func _ready() -> void:
	if not _has_shape():
		var col := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = radius
		col.shape = sphere
		col.position.y = 1.0
		add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if show_icon:
		_build_icon()


func icon_id() -> String:
	return icon_name if icon_name != "" else Icons.for_text(title)


## Small floating icon so every action is visible in the room, not only in
## the prompt (stations with a label put it above the label).
func _build_icon(height := 1.7, px := 34.0) -> void:
	var id := icon_id()
	if id == "" or not Icons.has_icon(id):
		return
	_icon_sprite = Icons.sprite3d(id, px)
	_icon_sprite.position.y = height
	add_child(_icon_sprite)


func prompt() -> String:
	var parts: PackedStringArray = ["[E] " + title]
	var weak := d_stress < 0.0 and GameState.repeat_factor(title) < 1.0
	if minutes > 0:
		parts.append("%d min" % minutes)
	if d_money != 0.0:
		parts.append("%+.2f €" % d_money)
	if d_energy != 0.0:
		parts.append("Energie %+d" % int(d_energy))
	if d_satiety != 0.0:
		parts.append("Sättigung %+d" % int(d_satiety))
	if d_readiness != 0.0:
		parts.append("Sicherheit %+d" % int(d_readiness))
	if d_stress != 0.0:
		var ds := d_stress * (GameState.repeat_factor(title) if d_stress < 0.0 else 1.0)
		parts.append("Stress %+d" % int(round(ds)) + ("  (gerade erst gemacht)" if weak else ""))
	return "  ·  ".join(parts)


## Stress relief wears off when the same action is repeated soon after
## (GameState.repeat_factor, keyed by title so both WCs count together).
func interact() -> void:
	var relief := d_stress < 0.0
	var f := GameState.repeat_factor(title) if relief else 1.0
	if GameState.do_action(minutes, d_energy, d_satiety, d_readiness, d_stress * f, d_money):
		if relief:
			GameState.note_use(title)
		var text := note if note != "" else title + " (" + str(minutes) + " min)"
		if relief and f < 1.0:
			text += "  ·  hilft gerade kaum" if f > 0.0 else "  ·  bringt gerade nichts mehr"
		GameState.message.emit(text)
		get_tree().call_group("player", "refresh_focus")


func _has_shape() -> bool:
	for c in get_children():
		if c is CollisionShape3D:
			return true
	return false


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("add_interactable"):
		body.add_interactable(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("remove_interactable"):
		body.remove_interactable(self)
