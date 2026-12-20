extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")
const KNIGHT := preload("res://enemies/knight.tscn")
const ARCHER := preload("res://enemies/archer.tscn")
const HEALER := preload("res://enemies/healer.tscn")
const HERO := preload("res://enemies/hero.tscn")
const DOG := preload("res://enemies/dog.tscn")  # Russel.

const Balance := preload("res://balance.gd")

const ENEMIES: Dictionary[String, PackedScene] = {
	"fodder": FODDER,
	"knight": KNIGHT,
	"archer": ARCHER,
	"healer": HEALER,
}

const ROUND_MESSAGES: Array[String] = [
	"Prepare defences the heroes are trying to get to the DARKLORD!",
	"They don't give up easily",
	"MORE HEROES ARE COMING",
	"ARCHERS!!",
	"Kill them all",
	"Defend the DARKLORD with your life",
	"Call Reinforcements!",
	"Will they ever stop?",
	"They are overwhelming us!",
	"Henry sent his dog! Beware of RUSSEL!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"Hold the door!",
	"No way is that HenryTheHero!",
]

const DEFEAT_MESSAGE := "The HenryTheHero has Breached the darkcastle... With a stick..."
const VICTORY_MESSAGE := "The DARKLORD is pleased"

var starting_gold: int
var sell_value: float
var door_max_health: int
var wave_count: int
var mini_boss_wave: int
var auto_wave_delay: float

var wave_bonus: int

var late_gold_wave: int
var late_kill_gold: int
var late_wave_bonus: int

var speed_growth: float

var late_health_wave: int
var late_health: float

var late_resistance_wave: int
var late_resistance: float

var waves: Array

var door_health: int
var gold: int
var wave: int = 0
var spawn_queue: Array[PackedScene] = []
var enemies_alive: int = 0
var game_over: bool = false

@onready var routes: Node2D = $Map1/Routes
@onready var spawn_timer: Timer = $SpawnTimer
@onready var auto_timer: Timer = $AutoTimer
@onready var door: Sprite2D = $Map1/Door
@onready var door_label: Label = $HUD/StatsPanel/Rows/DoorRow/DoorLabel
@onready var gold_label: Label = $HUD/StatsPanel/Rows/GoldRow/GoldLabel
@onready var wave_label: Label = $HUD/WaveHolder/WavePanel/WaveLabel
@onready var banner: Control = $HUD/BannerHolder/Banner
@onready var message_label: Label = $HUD/BannerHolder/Banner/MessageLabel
@onready var button: Button = $HUD/Button
@onready var pause_button: Button = $HUD/PauseButton
@onready var speed_button: Button = $HUD/SpeedButton
@onready var cheat_button: Button = $HUD/CheatButton
@onready var cheat_menu: Control = $HUD/CheatMenu
@onready var end_screen: Control = $HUD/EndScreen
@onready var end_title: Label = $HUD/EndScreen/Holder/Panel/Rows/Title
@onready var end_message: Label = $HUD/EndScreen/Holder/Panel/Rows/Message
@onready var end_button: Button = $HUD/EndScreen/Holder/Panel/Rows/Button
@onready var shop: Control = $HUD/Shop
@onready var placer: Node2D = $Traps
@onready var auto_toggle: CheckButton = $HUD/AutoToggle


func _ready() -> void:
	Balance.apply(self, "globals")
	waves = Balance.data["waves"]
	if wave_count > waves.size():
		push_error("balance.json: wave_count is %d, but there are only %d waves." % [wave_count, waves.size()])
		wave_count = waves.size()
	auto_timer.wait_time = auto_wave_delay
	door_health = door_max_health
	gold = starting_gold
	spawn_timer.timeout.connect(spawn_enemy)
	auto_timer.timeout.connect(start_wave)
	button.pressed.connect(start_wave)
	end_button.pressed.connect(get_tree().reload_current_scene)
	auto_toggle.toggled.connect(_on_auto_toggled)
	var costs: Array[int] = []
	for index in placer.DEFENCES.size():
		costs.append(placer.cost_of(index))
	shop.setup(placer.DEFENCES, costs)
	cheat_menu.setup(wave_count)
	shop.item_clicked.connect(placer.toggle_selected)
	placer.selection_changed.connect(shop.show_selected)
	show_round_message(1)
	update_labels()


func _on_auto_toggled(_is_on: bool) -> void:
	var between_waves := wave > 0 and button.visible and not game_over
	if between_waves:
		get_ready_for_next_wave()


func start_wave() -> void:
	auto_timer.stop()
	wave += 1
	fill_spawn_queue()
	button.hide()
	show_round_message(wave)
	update_labels()
	spawn_enemy()
	spawn_timer.wait_time = waves[wave - 1]["spawn_gap"]
	spawn_timer.start()


func show_round_message(round_number: int) -> void:
	if round_number <= ROUND_MESSAGES.size():
		message_label.text = ROUND_MESSAGES[round_number - 1]
	else:
		message_label.text = "Hold the door!"


func fill_spawn_queue() -> void:
	spawn_queue.clear()
	var counts: Dictionary = waves[wave - 1]["enemies"]
	for enemy_name: String in counts:
		for i in int(counts[enemy_name]):
			spawn_queue.append(ENEMIES[enemy_name])
	spawn_queue.shuffle()

	if wave == mini_boss_wave:
		spawn_queue.push_front(DOG)
	if wave == wave_count:
		spawn_queue.push_front(HERO)


func spawn_enemy() -> void:
	add_enemy(spawn_queue.pop_back())
	if spawn_queue.is_empty():
		spawn_timer.stop()


func add_enemy(next_enemy: PackedScene) -> void:
	var enemy := next_enemy.instantiate()
	if next_enemy != HERO and next_enemy != DOG:
		enemy.speed *= 1.0 + speed_growth * wave
		if wave >= late_health_wave:
			enemy.max_health *= late_health
	if wave >= late_resistance_wave:
		enemy.physical_resistance = maxf(enemy.physical_resistance, late_resistance)
		enemy.magic_resistance = maxf(enemy.magic_resistance, late_resistance)
	if wave >= late_gold_wave and next_enemy != DOG:
		enemy.gold_reward = late_kill_gold
	enemy.died.connect(_on_enemy_died.bind(enemy))
	enemy.reached_door.connect(_on_enemy_reached_door.bind(enemy))

	var route: Path2D = routes.get_children().pick_random()
	route.add_child(enemy)

	enemies_alive += 1


func _on_enemy_died(enemy: Node) -> void:
	enemies_alive -= 1
	gold += enemy.gold_reward
	update_labels()
	check_wave_finished()


func _on_enemy_reached_door(enemy: Node) -> void:
	if game_over:
		return
	enemies_alive -= 1
	if enemy.instant_loss:
		door_health = 0
	else:
		door_health = maxi(door_health - enemy.door_damage, 0)
	update_labels()

	if door_health == 0:
		lose()
	else:
		check_wave_finished()


func check_wave_finished() -> void:
	if button.visible:
		return
	if game_over or not spawn_queue.is_empty() or enemies_alive > 0:
		return
	gold += late_wave_bonus if wave >= late_gold_wave else wave_bonus
	update_labels()
	if wave == wave_count:
		end_game("Victory", VICTORY_MESSAGE)
	else:
		get_ready_for_next_wave()


func get_ready_for_next_wave() -> void:
	button.text = "Start wave %d" % (wave + 1)
	button.show()
	if auto_toggle.button_pressed:
		message_label.text = "Wave %d is beaten back. More approach!" % wave
		auto_timer.start()
	else:
		message_label.text = "Wave %d is beaten back. Make ready for the next!" % wave
		auto_timer.stop()


func skip_wave() -> void:
	if button.visible:
		auto_timer.stop()
		wave += 1
		button.hide()
	remove_enemies()
	check_wave_finished()


func go_to_wave(number: int) -> void:
	remove_enemies()
	wave = number - 1
	button.text = "Start wave %d" % number
	button.show()
	show_round_message(number)
	update_labels()
	auto_timer.stop()
	if auto_toggle.button_pressed and wave > 0:
		auto_timer.start()


func remove_enemies() -> void:
	spawn_queue.clear()
	spawn_timer.stop()
	get_tree().call_group("enemies", "queue_free")
	enemies_alive = 0


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	update_labels()
	return true


func lose() -> void:
	door.frame = 1
	spawn_timer.stop()
	get_tree().call_group("enemies", "queue_free")
	end_game("Defeat", DEFEAT_MESSAGE)


func end_game(title: String, message: String) -> void:
	game_over = true
	button.hide()
	pause_button.hide()
	speed_button.hide()
	cheat_button.hide()
	speed_button.button_pressed = false
	banner.hide()
	end_title.text = title
	end_message.text = message
	end_screen.show()


func update_labels() -> void:
	door_label.text = "Health: %d / %d" % [door_health, door_max_health]
	gold_label.text = "Gold: %d" % gold
	shop.show_affordable(gold)
	wave_label.text = "Wave %d / %d" % [wave, wave_count]
