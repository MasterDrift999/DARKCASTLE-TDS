extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")
const KNIGHT := preload("res://enemies/knight.tscn")
const ARCHER := preload("res://enemies/archer.tscn")
const HEALER := preload("res://enemies/healer.tscn")
const HERO := preload("res://enemies/hero.tscn")
const DOG := preload("res://enemies/dog.tscn")  # Russel.

const WAVES: Array[Dictionary] = [
	{FODDER: 6},
	{FODDER: 10},
	{FODDER: 12, KNIGHT: 1},
	{FODDER: 14, KNIGHT: 2, ARCHER: 1},
	{FODDER: 16, KNIGHT: 4, ARCHER: 2, HEALER: 1},
	{FODDER: 20, KNIGHT: 7, ARCHER: 3, HEALER: 2},
	{FODDER: 26, KNIGHT: 11, ARCHER: 5, HEALER: 4},
	{FODDER: 34, KNIGHT: 17, ARCHER: 8, HEALER: 6},
	{FODDER: 44, KNIGHT: 25, ARCHER: 11, HEALER: 9},
	{FODDER: 56, KNIGHT: 36, ARCHER: 15, HEALER: 13, DOG: 1},
	{FODDER: 57, KNIGHT: 39, ARCHER: 17, HEALER: 14},
	{FODDER: 59, KNIGHT: 44, ARCHER: 19, HEALER: 15},
	{FODDER: 61, KNIGHT: 49, ARCHER: 21, HEALER: 16},
	{FODDER: 63, KNIGHT: 54, ARCHER: 23, HEALER: 17},
	{FODDER: 65, KNIGHT: 60, ARCHER: 26, HEALER: 19},
	{FODDER: 67, KNIGHT: 65, ARCHER: 29, HEALER: 20},
	{FODDER: 69, KNIGHT: 71, ARCHER: 31, HEALER: 21},
	{FODDER: 71, KNIGHT: 77, ARCHER: 34, HEALER: 23},
	{FODDER: 74, KNIGHT: 84, ARCHER: 37, HEALER: 24},
	{FODDER: 76, KNIGHT: 90, ARCHER: 40, HEALER: 26},
]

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

@export var door_max_health: int = 20

@export var hero_health: int = 600

@export var starting_gold: int = 150

@export var wave_bonus: int = 10

@export var late_gold_wave: int = 10
@export var late_kill_gold: int = 1
@export var late_wave_bonus: int = 5

@export var speed_growth: float = 0.1

@export var late_health_wave: int = 11
@export var late_health: float = 1.2

@export var late_resistance_wave: int = 11
@export_range(0.0, 1.0) var late_resistance: float = 0.2

@export var first_spawn_gap: float = 1.0

@export var gap_shrink: float = 0.07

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
@onready var end_screen: Control = $HUD/EndScreen
@onready var end_title: Label = $HUD/EndScreen/Holder/Panel/Rows/Title
@onready var end_message: Label = $HUD/EndScreen/Holder/Panel/Rows/Message
@onready var end_button: Button = $HUD/EndScreen/Holder/Panel/Rows/Button
@onready var shop: Control = $HUD/Shop
@onready var placer: Node2D = $Traps
@onready var auto_toggle: CheckButton = $HUD/AutoToggle


func _ready() -> void:
	door_health = door_max_health
	gold = starting_gold
	spawn_timer.timeout.connect(spawn_enemy)
	auto_timer.timeout.connect(start_wave)
	button.pressed.connect(start_wave)
	end_button.pressed.connect(get_tree().reload_current_scene)
	auto_toggle.toggled.connect(_on_auto_toggled)
	shop.setup(placer.DEFENCES)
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
	spawn_timer.wait_time = maxf(first_spawn_gap - gap_shrink * (wave - 1), 0.3)
	spawn_timer.start()


func show_round_message(round_number: int) -> void:
	if round_number <= ROUND_MESSAGES.size():
		message_label.text = ROUND_MESSAGES[round_number - 1]
	else:
		message_label.text = "Hold the door!"


func fill_spawn_queue() -> void:
	spawn_queue.clear()
	var counts := WAVES[wave - 1]
	for enemy_type: PackedScene in counts:
		for i in counts[enemy_type]:
			spawn_queue.append(enemy_type)
	spawn_queue.shuffle()

	if DOG in counts:
		spawn_queue.erase(DOG)
		spawn_queue.push_front(DOG)
	if wave == WAVES.size():
		spawn_queue.push_front(HERO)


func spawn_enemy() -> void:
	var next_enemy: PackedScene = spawn_queue.pop_back()
	var enemy := next_enemy.instantiate()
	if next_enemy == HERO:
		enemy.max_health = hero_health
	elif next_enemy != DOG:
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
	if spawn_queue.is_empty():
		spawn_timer.stop()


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
	if game_over or not spawn_queue.is_empty() or enemies_alive > 0:
		return
	gold += late_wave_bonus if wave >= late_gold_wave else wave_bonus
	update_labels()
	if wave == WAVES.size():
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
	speed_button.button_pressed = false
	banner.hide()
	end_title.text = title
	end_message.text = message
	end_screen.show()


func update_labels() -> void:
	door_label.text = "Door: %d / %d" % [door_health, door_max_health]
	gold_label.text = "Gold: %d" % gold
	shop.show_affordable(gold)
	wave_label.text = "Wave %d / %d" % [wave, WAVES.size()]
