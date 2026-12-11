class_name MensaGame
extends Minigame
## Mensa (Moltke): dishes ride past on the counter belt, click only the ones
## on your order slip. A full tray gives a bonus and a new order; a wrong
## dish costs points. Food: Sättigung up, Stress down, costs money (price of
## the station, halved on "Pizza-Tag"). No study points.

const FOODS := ["Pasta", "Salat", "Pommes", "Suppe", "Pizza", "Apfel", "Pudding", "Wasser", "Kaffee", "Brötchen"]
const ITEM := 72.0
const HIT_POINTS := 12
const TRAY_BONUS := 30
const WRONG_POINTS := 6
const PRICE := 4.5

var _belt := Rect2()
var _order: Array[String] = []
var _slots: Array[TextureRect] = []
var _ticks: Array[Label] = []
var _taken: Array[bool] = []
var _items: Array[TextureButton] = []
var _spawn := 0.0
var _trays := 0
var _streak := 0
var _with_lena := false


func _init() -> void:
	game_id = "mensa"
	game_title = "Mensa"
	goal_text = "Mittagsansturm in der Mensa Moltke. Die Gerichte fahren auf dem Band vorbei: Klick nur an, was auf deinem Bestellzettel steht. Volles Tablett = Bonus und ein neuer Zettel."
	controls_text = "Maus: Gerichte anklicken. Falsches Gericht kostet Punkte, Treffer in Folge geben mehr."
	duration = 35.0
	par_score = 300.0
	accent = C_ENERGY.lerp(C_STRESS, 0.35)


func _setup() -> void:
	_with_lena = not GameState.events.open_task_at(game_id).is_empty()
	var w := board_size.x
	var h := board_size.y
	make_panel(board, Rect2(Vector2.ZERO, board_size), Color(0.36, 0.38, 0.42), 0)
	# Back wall with the menu board, steel counter, belt, tray area.
	make_panel(board, Rect2(0, 0, w, h * 0.2), Color(0.85, 0.82, 0.74), 0)
	var menu := make_panel(board, Rect2(w * 0.32, h * 0.02, w * 0.36, h * 0.15), Color(0.16, 0.22, 0.2), 8)
	var mt := make_label(menu, "Heute: Pasta · Suppe · Pizza · Salatbar", 20, C_PAPER)
	mt.position = Vector2(18, 16)
	make_panel(board, Rect2(0, h * 0.22, w, h * 0.34), Color(0.7, 0.72, 0.75), 0)
	_belt = Rect2(0, h * 0.27, w, h * 0.24)
	make_panel(board, _belt, Color(0.18, 0.19, 0.22), 0)
	for x in range(0, int(w), 60):
		make_panel(board, Rect2(x, _belt.position.y, 4, _belt.size.y), Color(0.24, 0.25, 0.28), 0)
	# Order slip and tray.
	var slip := make_panel(board, Rect2(w * 0.06, h * 0.6, w * 0.4, h * 0.34), C_PAPER, 6)
	var st := make_label(slip, "Dein Bestellzettel", 20, C_TEXT_DARK)
	st.position = Vector2(18, 10)
	for i in 4:
		var slot := Icons.rect(slip, "Pasta", 64)
		slot.position = Vector2(20 + i * (slip.size.x - 40) / 4.0, 52)
		_slots.append(slot)
		var tick := make_label(slip, "", 26, C_SATIETY.darkened(0.3))
		tick.position = slot.position + Vector2(40, 52)
		_ticks.append(tick)
	make_panel(board, Rect2(w * 0.54, h * 0.62, w * 0.4, h * 0.3), Color(0.55, 0.42, 0.3), 14, "Tablett", 18)
	_new_order()


func _new_order() -> void:
	var pool := FOODS.duplicate()
	pool.shuffle()
	var n := 3 if _trays == 0 else 4
	_order.assign(pool.slice(0, n))
	_taken.assign([])
	for i in 4:
		var used := i < n
		_slots[i].visible = used
		_ticks[i].text = ""
		_taken.append(not used)
		if used:
			_slots[i].texture = Icons.get_icon(_order[i])
			_slots[i].modulate = Color(1, 1, 1, 0.45)


func _tick(delta: float) -> void:
	var speed := lerpf(210.0, 330.0, 1.0 - time_left / duration)
	for b in _items.duplicate():
		b.position.x -= speed * delta
		if b.position.x < -ITEM:
			_items.erase(b)
			b.queue_free()
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = randf_range(0.45, 0.75)
		_spawn_item()


func _spawn_item() -> void:
	var wanted: Array[String] = []
	for i in _order.size():
		if not _taken[i]:
			wanted.append(_order[i])
	var food: String = wanted.pick_random() if not wanted.is_empty() and randf() < 0.45 else FOODS.pick_random()
	var b := TextureButton.new()
	b.texture_normal = Icons.get_icon(food)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.size = Vector2(ITEM, ITEM)
	b.pivot_offset = b.size * 0.5
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lane := randi() % 2
	b.position = Vector2(board_size.x + 4, _belt.position.y + 8 + lane * (_belt.size.y - ITEM - 16))
	b.set_meta("food", food)
	b.pressed.connect(_on_pick.bind(b))
	board.add_child(b)
	_items.append(b)


func _on_pick(b: TextureButton) -> void:
	if not is_playing() or not is_instance_valid(b):
		return
	var food: String = b.get_meta("food")
	var at := b.get_global_rect().get_center()
	var slot := -1
	for i in _order.size():
		if not _taken[i] and _order[i] == food:
			slot = i
			break
	_items.erase(b)
	if slot < 0:
		_streak = 0
		add_points(-WRONG_POINTS, at, "Steht nicht auf dem Zettel -%d" % WRONG_POINTS)
		var tw := b.create_tween()
		tw.tween_property(b, "modulate:a", 0.0, 0.2)
		tw.tween_callback(b.queue_free)
		return
	_streak += 1
	_taken[slot] = true
	_slots[slot].modulate = Color.WHITE
	_ticks[slot].text = "OK"
	add_points(HIT_POINTS + 2 * mini(_streak - 1, 5), at)
	var target := _slots[slot].get_global_rect().get_center()
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "global_position", target - b.size * 0.5, 0.25)
	tw.tween_property(b, "scale", Vector2(0.5, 0.5), 0.25)
	tw.chain().tween_callback(b.queue_free)
	if not _taken.has(false):
		_trays += 1
		add_points(TRAY_BONUS, board.get_global_rect().get_center(), "Tablett voll! +%d" % TRAY_BONUS)
		_new_order()


func _on_finish() -> void:
	for b in _items:
		if is_instance_valid(b):
			b.disabled = true


func points_factor() -> float:
	return 0.0


func satiety_change(ratio: float) -> float:
	return 20.0 + 25.0 * ratio


func stress_change(ratio: float) -> float:
	return -(2.0 + 4.0 * ratio) - (3.0 if _with_lena else 0.0)


func energy_change(_ratio: float) -> float:
	return 4.0


func money_change(_ratio := 1.0) -> float:
	return -PRICE * GameState.events.food_price()


func _intro_extra() -> String:
	var lines: PackedStringArray = ["Kostet %.2f €%s." % [-money_change(), " (Aktion: halber Preis)" if GameState.events.food_price() < 1.0 else ""]]
	if _with_lena:
		lines.append("Lena wartet schon an eurem Tisch: zusammen essen senkt den Stress extra.")
	return "  ".join(lines)


func _extra_text() -> String:
	return "Tabletts %d" % _trays + ("  ·  Serie ×%d" % _streak if _streak > 1 else "")
