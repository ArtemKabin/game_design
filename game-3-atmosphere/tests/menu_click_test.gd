extends Node
## Clicks every visible button of the main menu screens with real mouse
## events (press + release at the button centre) and checks that exactly
## that button fires once. Catches invisible controls lying on top of
## buttons and double triggers.
## Needs a window (headless has no GUI hover, so no click arrives):
##   Godot --path game-3-atmosphere res://tests/menu_click_test.tscn

var _fails := 0
var _fired: Array[Button] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dummy := Node.new()
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	for i in 5:
		await get_tree().process_frame
	var menu := get_tree().current_scene
	for screen_name in ["_menu", "_controls", "_settings"]:
		var screen: Control = menu.get(screen_name)
		menu.call("_show", screen)
		await _frames(3)
		for b in screen.find_children("*", "Button", true, false):
			var button := b as Button
			menu.call("_show", screen)
			await _frames(1)
			# "Neues Spiel" leaves the menu; Vollbild resizes the window
			# (the next click positions would be stale).
			if not button.is_visible_in_tree() or button.text.begins_with("Neues Spiel") \
					or _is_fullscreen_toggle(button):
				continue
			await _click(menu, screen, button)
	print("MENU CLICK TEST: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _click(menu: Node, screen: Control, button: Button) -> void:
	# Back on the screen the button belongs to, settings restored afterwards.
	menu.call("_show", screen)
	await _frames(2)
	var before: Dictionary = GameState.settings.duplicate()
	_fired.clear()
	var watch := func() -> void: _fired.append(button)
	button.pressed.connect(watch)
	var at := button.get_global_rect().get_center()
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	await _frames(1)
	var hovered := get_viewport().gui_get_hovered_control()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		get_viewport().push_input(e)
		await _frames(1)
	await _frames(2)
	if button.pressed.is_connected(watch):
		button.pressed.disconnect(watch)
	var label := "%s / \"%s\"" % [screen.name, button.text.replace("\n", " ")]
	# Navigation buttons must also change the screen.
	var want: Control = null
	if button.text == "Steuerung":
		want = menu.get("_controls")
	elif button.text == "Einstellungen":
		want = menu.get("_settings")
	elif button.text.begins_with("Zurück"):
		want = menu.get("_menu")
	var moved := want == null or want.visible
	if _fired.size() == 1 and moved:
		print("OK   ", label)
	else:
		_fails += 1
		print("FAIL ", label, " fired %d times, screen changed: %s, under the mouse: %s" % [_fired.size(),
			moved, hovered.get_path() if hovered else "nothing"])
	for k in before:
		if GameState.settings[k] != before[k]:
			GameState.set_setting(k, before[k])


func _is_fullscreen_toggle(button: Button) -> bool:
	if not button.get_parent() is HBoxContainer:   # setting rows only
		return false
	for l in button.get_parent().find_children("*", "Label", true, false):
		if (l as Label).text == "Vollbild":
			return true
	return false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
