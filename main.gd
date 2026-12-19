extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")
const KNIGHT := preload("res://enemies/knight.tscn")
const ARCHER := preload("res://enemies/archer.tscn")
const HEALER := preload("res://enemies/healer.tscn")
const HERO := preload("res://enemies/hero.tscn")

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
	{FODDER: 56, KNIGHT: 36, ARCHER: 15, HEALER: 13},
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
	"No way is that HenryTheHero!",
]

@export var throne_max_health: int = 20

@export var hero_health: int = 100

@export var starting_gold: int = 150

@export var wave_bonus: int = 10

@export var first_spawn_gap: float = 1.0

@export var gap_shrink: float = 0.07

var throne_health: int
var gold: int
var wave: int = 0
var spawn_queue: Array[PackedScene] = []
var enemies_alive: int = 0
var game_over: bool = false

@onready var routes: Node2D = $Map1/Routes
@onready var spawn_timer: Timer = $SpawnTimer
@onready var auto_timer: Timer = $AutoTimer
@onready var throne_label: Label = $HUD/ThroneLabel
@onready var gold_label: Label = $HUD/GoldLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var button: Button = $HUD/Button
@onready var shop: Control = $HUD/Shop
@onready var placer: Node2D = $Traps
@onready var auto_toggle: CheckButton = $HUD/AutoToggle


func _ready() -> void:
	throne_health = throne_max_health
	gold = starting_gold
	spawn_timer.timeout.connect(spawn_enemy)
	auto_timer.timeout.connect(start_wave)
	button.pressed.connect(_on_button_pressed)
	auto_toggle.toggled.connect(_on_auto_toggled)
	shop.setup(placer.DEFENCES)
	shop.item_clicked.connect(placer.toggle_selected)
	placer.selection_changed.connect(shop.show_selected)
	show_round_message(1)
	update_labels()


func _on_button_pressed() -> void:
	if game_over:
		get_tree().reload_current_scene()
	else:
		start_wave()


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
		message_label.text = ""


func fill_spawn_queue() -> void:
	spawn_queue.clear()
	var counts := WAVES[wave - 1]
	for enemy_type: PackedScene in counts:
		for i in counts[enemy_type]:
			spawn_queue.append(enemy_type)
	spawn_queue.shuffle()

	if wave == WAVES.size():
		spawn_queue.push_front(HERO)


func spawn_enemy() -> void:
	var next_enemy: PackedScene = spawn_queue.pop_back()
	var enemy := next_enemy.instantiate()
	if next_enemy == HERO:
		enemy.max_health = hero_health
	enemy.died.connect(_on_enemy_died.bind(enemy))
	enemy.reached_throne.connect(_on_enemy_reached_throne.bind(enemy))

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


func _on_enemy_reached_throne(enemy: Node) -> void:
	if game_over:
		return
	enemies_alive -= 1
	if enemy.instant_loss:
		throne_health = 0
	else:
		throne_health = maxi(throne_health - enemy.throne_damage, 0)
	update_labels()

	if enemy.instant_loss:
		lose("The hero has taken your throne. With a stick.")
	elif throne_health == 0:
		lose("The throne has fallen. They're already arguing over who gets to sit in it.")
	else:
		check_wave_finished()


func check_wave_finished() -> void:
	if game_over or not spawn_queue.is_empty() or enemies_alive > 0:
		return
	gold += wave_bonus
	update_labels()
	if wave == WAVES.size():
		end_game("Level complete! The throne is yours. For now.")
	else:
		get_ready_for_next_wave()


func get_ready_for_next_wave() -> void:
	button.text = "Start wave %d" % (wave + 1)
	button.show()
	if auto_toggle.button_pressed:
		message_label.text = "Wave %d is over. The next one starts in a moment." % wave
		auto_timer.start()
	else:
		message_label.text = "Wave %d is over. Get ready for the next one." % wave
		auto_timer.stop()


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	update_labels()
	return true


func lose(message: String) -> void:
	spawn_timer.stop()
	get_tree().call_group("enemies", "queue_free")
	end_game(message)


func end_game(message: String) -> void:
	game_over = true
	message_label.text = message
	button.text = "Play again"
	button.show()


func update_labels() -> void:
	throne_label.text = "Throne: %d / %d" % [throne_health, throne_max_health]
	gold_label.text = "Gold: %d" % gold
	shop.show_affordable(gold)
	wave_label.text = "Wave %d / %d" % [wave, WAVES.size()]
