extends LectureGame
## The week's finale (Abgabe in B, Klausur in M, Testat in F) (GameState.finale from week.json): Abgabe,
## Zwischenklausur or Testat. Wrong formulas (red) pop up on the sheet, click
## them to fix them; correct ones (green) are traps. How hard it is comes
## from Prüfungssicherheit (GameState.difficulty) minus the finale's "hard";
## more readiness = errors stay longer, fewer traps. The grade ends the week
## (GameState.apply_minigame_result); a Testat also needs pass_grade.

const ERRORS := ["(a+b)² = a²+b²", "e^0 = 0", "ln(1) = 1", "(x²)' = x", "sqrt(4) = -2",
	"2^3 = 6", "sin(0) = 1", "1/0 = 0", "(2x)' = 2x", "lim 1/n = 1", "x/x = 0"]
const CORRECT := ["(a+b)² = a²+2ab+b²", "e^0 = 1", "ln(1) = 0", "(x²)' = 2x", "sin(0) = 0", "2^3 = 8"]

var level := "mittel"


func _init() -> void:
	super()
	game_id = "submission"
	game_title = "Abgabe: Übungsblatt 1"
	goal_text = "Letzte Durchsicht vor der Abgabe. Falsche Rechnungen (rot) tauchen auf dem Blatt auf – klick sie an, um sie zu korrigieren, bevor sie wieder verschwinden."
	controls_text = "Maus: rote Fehler anklicken. Grüne Rechnungen sind richtig – NICHT anklicken."
	duration = 40.0
	accent = Color(0.9, 0.6, 0.25)
	use_slot_bonus = false
	combo_bonus = 0
	hit_points = 10
	decoy_penalty = 10
	miss_penalty = 5
	surface_title = "Übungsblatt 1 – Analysis"
	surface_color = C_PAPER
	title_color = C_TEXT_DARK
	term_color = Color(1.0, 0.86, 0.84)
	term_text = C_STRESS.darkened(0.45)
	decoy_color = Color(0.84, 0.95, 0.84)
	decoy_text = C_SATIETY.darkened(0.5)
	var f := GameState.submission_info()
	game_title = f.get("game_title", game_title)
	surface_title = f.get("surface", surface_title)
	goal_text = f.get("goal", goal_text)
	duration = float(f.get("duration", duration))


func _setup() -> void:
	var f := GameState.submission_info()
	var r := clampf(GameState.difficulty() - float(f.get("hard", 0.0)), 0.0, 1.0)
	level = GameState.difficulty_name()
	life = lerpf(1.3, 2.6, r)
	interval = lerpf(0.5, 0.85, r)
	decoy_chance = lerpf(0.45, 0.15, r)
	# Par = every error caught: a 1,0 needs a nearly perfect run. Missed errors
	# and clicked traps cost points.
	par_score = roundf(duration / interval * (1.0 - decoy_chance) * hit_points)
	super()


func _next_word() -> Array:
	if randf() < decoy_chance:
		return [CORRECT.pick_random(), true]
	return [ERRORS.pick_random(), false]


func points_factor() -> float:
	return 0.5


func stress_change(ratio: float) -> float:
	return 6.0 - 16.0 * ratio


func energy_change(_ratio: float) -> float:
	return -8.0


func _result_extra() -> Dictionary:
	return {"on_time": false, "level": level}


func _intro_extra() -> String:
	var f := GameState.submission_info()
	var text := "Schwierigkeit: %s – deine Prüfungssicherheit liegt bei %d %%%s.\nJe sicherer du bist, desto länger bleiben Fehler sichtbar (jetzt %.1f s) und desto weniger Fallen gibt es (jetzt %d %%). Übersehene Fehler kosten Punkte." % [
		level, int(GameState.readiness), "  (Klausur: schwerer als ein Übungsblatt)" if float(f.get("hard", 0.0)) > 0.0 else "",
		life, int(decoy_chance * 100.0)]
	if f.has("pass_grade"):
		text += "\nBestanden ab Note %s." % f["pass_grade"]
	return text + " Kein zweiter Versuch."


func _result_lines(_ratio: float) -> PackedStringArray:
	return PackedStringArray(["Schwierigkeit %s" % level])
