extends SceneTree
## Dev tool: saves UiStyle.make_theme() (scripts/ui/ui_style.gd) as
## assets/ui/theme.tres, the project theme (gui/theme/custom). Run after
## changing the style:
##   Godot --headless --path game-3-atmosphere -s res://tests/build_theme.gd


func _init() -> void:
	var style: GDScript = load("res://scripts/ui/ui_style.gd")
	var theme: Theme = style.call("make_theme")
	var err := ResourceSaver.save(theme, style.get("THEME_PATH"))
	print("build_theme: ", error_string(err))
	quit(0 if err == OK else 1)
