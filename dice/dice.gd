extends Button
## Gambling die in the HUD.

const Balance := preload("res://balance.gd")

const FACES := 6  # Tumbling frames come after the faces.
const FRAME_TIME := 0.09
const HOP := 12.0

# Set from "dice" in balance.json.
var pays: Array  # Gold for rolling 1 to 6.
var debt_limit: int
var rolls_per_wave: int
var first_wave_rolls: int

var odds: String
var rolls_left: int
var rolling: bool = false
var next_rolls: Array[int] = []  # Set by the tutorial, empty means random.
var popup_tween: Tween

@onready var game: Node2D = $"../../.."
@onready var sprite: Sprite2D = $Sprite2D
@onready var popup: Label = $Popup


func _ready() -> void:
	Balance.apply(self, "dice")
	odds = ", ".join(range(FACES).map(func(i): return "%d: %+d" % [i + 1, pays[i]]))
	pressed.connect(roll)
	reset_rolls()


func _process(_delta: float) -> void:
	disabled = is_locked()
	sprite.modulate = Color(0.45, 0.45, 0.45) if disabled else Color.WHITE
	if not disabled:
		tooltip_text = "Roll the die (%d left)\n%s" % [rolls_left, odds]
	elif game.gold <= debt_limit:
		tooltip_text = "Pay your debt first"
	else:
		tooltip_text = "No rolls left until wave %d is beaten" % (game.wave + int(game.button.visible))


func is_locked() -> bool:
	return next_rolls.is_empty() and (rolls_left <= 0 or game.gold <= debt_limit)


## Unused rolls don't carry over.
func reset_rolls() -> void:
	rolls_left = first_wave_rolls if game.wave == 0 else rolls_per_wave


func roll() -> void:
	if rolling or game.game_over or is_locked():
		return
	rolling = true
	rolls_left = maxi(rolls_left - 1, 0)
	get_tree().call_group("sounds", "play", "Dice")
	popup.hide()
	var number: int = randi_range(1, FACES) if next_rolls.is_empty() else next_rolls.pop_front()

	var tumble := create_tween()
	for i in FACES:
		tumble.tween_callback(sprite.set_frame.bind(FACES + i))
		tumble.tween_interval(FRAME_TIME)
	tumble.tween_callback(land.bind(number))

	var ground := size.y / 2.0
	var half := FACES * FRAME_TIME / 2.0
	var hop := create_tween().set_trans(Tween.TRANS_QUAD)
	hop.tween_property(sprite, "position:y", ground - HOP, half).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", ground, half).set_ease(Tween.EASE_IN)


func land(number: int) -> void:
	rolling = false
	sprite.frame = number - 1
	if game.game_over:
		return
	var amount := int(pays[number - 1])
	change_gold(amount)
	get_tree().call_group("sounds", "play", "Coin" if amount > 0 else "Denied")


func change_gold(amount: int) -> void:
	var before: int = game.gold
	game.gold = maxi(before + amount, debt_limit)
	game.update_labels()
	show_popup(game.gold - before)


func show_popup(amount: int) -> void:
	if popup_tween:
		popup_tween.kill()
	popup.text = "%+d" % amount
	popup.modulate = Color(1, 0.86, 0.42) if amount > 0 else Color(1, 0.35, 0.3)
	popup.position.y = size.y
	popup.show()
	popup_tween = create_tween()
	popup_tween.tween_property(popup, "position:y", size.y + 14.0, 0.9)
	popup_tween.parallel().tween_property(popup, "modulate:a", 0.0, 0.4).set_delay(0.5)
	popup_tween.tween_callback(popup.hide)
