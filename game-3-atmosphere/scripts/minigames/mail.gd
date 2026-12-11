class_name MailGame
extends Minigame
## Mail an den Prof (phone app "Mail", side task "mail_prof"): type the
## answer word by word. Only letters and digits are typed; spaces and
## punctuation fill in by themselves, case does not matter and ä/ö/ü/ß can
## also be typed as a/o/u/s (works on every keyboard layout). Wrong keys
## cost points and break the streak.

const TEXTS := [
	"Sehr geehrter Herr Weber, bei Aufgabe 3 habe ich zuerst die Kettenregel benutzt. Danach habe ich den Term vereinfacht und mit einer Probe kontrolliert. Falls das so nicht passt, komme ich gern in Ihre Sprechstunde. Viele Grüße",
	"Hallo Herr Weber, danke für die schnelle Rückmeldung. In Aufgabe 3 habe ich die innere Funktion zuerst abgeleitet und dann mit der äußeren multipliziert. Den Rest habe ich gekürzt. Beste Grüße",
]
const LETTER_POINTS := 2
const WORD_BONUS := 3
const WRONG_POINTS := 3
const ALT := {"ä": "a", "ö": "o", "ü": "u", "ß": "s"}

var _text := ""
var _words: Array[String] = []      ## typed part of each word (letters/digits)
var _word := 0
var _pos := 0
var _streak := 0
var _errors := 0
var _view: RichTextLabel


func _init() -> void:
	game_id = "mail"
	game_title = "Mail an den Prof"
	goal_text = "Prof. Weber hat eine Rückfrage zu deinem Übungsblatt. Tipp deine Antwort, bevor du den Mut verlierst."
	controls_text = "Tastatur: einfach lostippen. Leerzeichen und Satzzeichen setzt das Spiel selbst, Groß/klein ist egal, Umlaute gehen auch als a/o/u. Vertipper kosten Punkte."
	duration = 40.0
	par_score = 330.0
	accent = Color(0.55, 0.6, 0.85)


func _setup() -> void:
	_text = TEXTS.pick_random()
	for w in _text.split(" ", false):
		var clean := ""
		for i in w.length():
			var c := w[i]
			if c.to_lower() != c.to_upper() or c.is_valid_int() or ALT.has(c.to_lower()):
				clean += c
		_words.append(clean)
	var w := board_size.x
	var h := board_size.y
	make_panel(board, Rect2(Vector2.ZERO, board_size), Color(0.2, 0.17, 0.15), 0)   # desk
	var laptop := make_panel(board, Rect2(w * 0.1, h * 0.05, w * 0.8, h * 0.86), Color(0.12, 0.12, 0.14), 18)
	var screen := make_panel(laptop, Rect2(16, 16, laptop.size.x - 32, laptop.size.y - 32), Color(0.96, 0.96, 0.97), 8)
	var head := make_panel(screen, Rect2(0, 0, screen.size.x, 86), Color(0.88, 0.9, 0.95), 8)
	var ic := Icons.rect(head, "mail", 48)
	ic.position = Vector2(16, 18)
	var l1 := make_label(head, "An: weber@hs-uni.de", 17, C_TEXT_DARK)
	l1.position = Vector2(80, 14)
	var l2 := make_label(head, "Betreff: Re: Rückfrage zu Aufgabe 3", 17, C_TEXT_DARK)
	l2.position = Vector2(80, 44)
	_view = RichTextLabel.new()
	_view.bbcode_enabled = true
	_view.fit_content = false
	_view.scroll_active = false
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.position = Vector2(28, 108)
	_view.size = Vector2(screen.size.x - 56, screen.size.y - 130)
	_view.add_theme_font_size_override("normal_font_size", 26)
	_view.add_theme_font_size_override("bold_font_size", 26)
	_view.add_theme_color_override("default_color", Color(0.62, 0.63, 0.67))
	screen.add_child(_view)
	_render()


func _input(event: InputEvent) -> void:
	if not is_playing() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("ui_cancel"):
		return   # the base class ends the game
	var ch := String.chr(event.unicode) if event.unicode > 0 else ""
	if ch == "" or ch == " ":
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	var want := _words[_word][_pos].to_lower()
	var got := ch.to_lower()
	if got == want or ALT.get(want, "") == got:
		_pos += 1
		score += LETTER_POINTS
		if _pos >= _words[_word].length():
			_streak += 1
			score += WORD_BONUS + mini(_streak, 5)
			Audio.play("good", 0.05)
			_next_word()
	else:
		_streak = 0
		_errors += 1
		add_points(-WRONG_POINTS, _cursor_point(), "Vertippt -%d" % WRONG_POINTS)
	_render()


func _next_word() -> void:
	_pos = 0
	_word += 1
	while _word < _words.size() and _words[_word].is_empty():
		_word += 1
	if _word >= _words.size():
		var bonus := int(ceil(time_left)) * 4
		add_points(bonus, board.get_global_rect().get_center(), "Abgeschickt! Zeitbonus +%d" % bonus)
		finish()


func _render() -> void:
	var parts := _text.split(" ", false)
	var out := ""
	for i in parts.size():
		var p: String = parts[i]
		if i < _word:
			out += "[color=#1c1e26]%s[/color] " % p
		elif i == _word:
			var typed := _count_chars(p, _pos)
			out += "[bgcolor=#ffe27a][color=#1c1e26]%s[/color][u]%s[/u][/bgcolor] " % [p.substr(0, typed), p.substr(typed)]
		else:
			out += p + " "
	_view.text = out


## Characters of `word` up to the `letters`-th letter/digit (punctuation in
## between counts as typed).
func _count_chars(word: String, letters: int) -> int:
	var n := 0
	for i in word.length():
		if n >= letters:
			return i
		var c := word[i]
		if c.to_lower() != c.to_upper() or c.is_valid_int() or ALT.has(c.to_lower()):
			n += 1
	return word.length()


func _cursor_point() -> Vector2:
	return _view.get_global_rect().position + Vector2(_view.size.x * 0.5, 40)


func points_factor() -> float:
	return 0.3


func stress_change(ratio: float) -> float:
	return -(2.0 + 4.0 * ratio)


func energy_change(_ratio: float) -> float:
	return -3.0


func _result_lines(_ratio: float) -> PackedStringArray:
	return PackedStringArray(["Wörter: %d / %d  ·  Vertipper: %d" % [mini(_word, _words.size()), _words.size(), _errors]])


func _extra_text() -> String:
	return "Wort %d / %d" % [mini(_word + 1, _words.size()), _words.size()] + ("  ·  Serie ×%d" % _streak if _streak > 1 else "")
