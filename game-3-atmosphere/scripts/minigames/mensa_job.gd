class_name MensaJobGame
extends MensaGame
## Nebenjob: Mensa-Ausgabe (station next to the Mensa, 11:00-15:00). Same
## belt as the Mensa, but now you fill the trays for the queue. Pays
## 15-30 € by result, costs energy, no study points. The money matters most
## when the week's finale is "Miete + Testat".

const PAY_BASE := 15.0
const PAY_BONUS := 15.0


func _init() -> void:
	super()
	game_id = "mensa_job"
	game_title = "Nebenjob: Mensa-Ausgabe"
	goal_text = "Du stehst hinter der Theke. Die Gerichte fahren auf dem Band vorbei: Klick an, was auf dem Bestellzettel der Schlange steht. Volles Tablett = Bonus. Je besser du bist, desto mehr Geld."
	accent = Color(0.95, 0.8, 0.3)


func satiety_change(_ratio: float) -> float:
	return 10.0   # Personalessen


func stress_change(ratio: float) -> float:
	return 5.0 - 4.0 * ratio


func energy_change(_ratio: float) -> float:
	return -12.0


func money_change(ratio := 1.0) -> float:
	return roundf(PAY_BASE + PAY_BONUS * clampf(ratio, 0.0, 1.0))


func _intro_extra() -> String:
	var text := "Lohn: %d–%d € je nach Ergebnis. Kostet 2 Stunden und Energie, dafür gibt es Personalessen." % [int(PAY_BASE), int(PAY_BASE + PAY_BONUS)]
	if GameState.has_debt():
		text += "\nFür die Miete fehlen dir noch %.2f €." % (float(GameState.submission_info()["debt"]) - GameState.money)
	return text
