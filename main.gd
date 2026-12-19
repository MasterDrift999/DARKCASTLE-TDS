extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")
const KNIGHT := preload("res://enemies/knight.tscn")
const HERO := preload("res://enemies/hero.tscn")

@export var throne_max_health: int = 20

@export var total_waves: int = 5

@export var first_wave_size: int = 10

@export var extra_per_wave: int = 2

@export var first_knight_wave: int = 2

@export var extra_knights_per_wave: int = 2

@export var hero_health: int = 50

@export var starting_gold: int = 50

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
@onready var upgrade_panel: Control = $HUD/UpgradePanel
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
	placer.inspected_changed.connect(_on_inspected_changed)
	upgrade_panel.upgrade_clicked.connect(placer.upgrade_inspected)
	message_label.text = "Pick a defence on the right, then click the map to place it."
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
	message_label.text = ""
	update_labels()
	spawn_enemy()
	spawn_timer.start()


func fill_spawn_queue() -> void:
	spawn_queue.clear()
	for i in first_wave_size + extra_per_wave * (wave - 1):
		spawn_queue.append(FODDER)
	if wave >= first_knight_wave:
		for i in 1 + extra_knights_per_wave * (wave - first_knight_wave):
			spawn_queue.append(KNIGHT)
	spawn_queue.shuffle()

	if wave == total_waves:
		spawn_queue.push_front(HERO)


func spawn_enemy() -> void:
	var next_enemy: PackedScene = spawn_queue.pop_back()
	var enemy := next_enemy.instantiate()
	if next_enemy == HERO:
		enemy.max_health = hero_health
		message_label.text = "The hero has arrived. He brought a stick."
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
	if wave == total_waves:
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


func _on_inspected_changed(defence: Node2D) -> void:
	if defence == null:
		upgrade_panel.hide()
		return
	var title: String = placer.info_for(defence)["name"]
	var bought: int = defence.get_meta("upgrades_bought")
	upgrade_panel.show_defence(title, bought, placer.next_upgrade(defence))
	upgrade_panel.show_affordable(gold)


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
	upgrade_panel.show_affordable(gold)
	wave_label.text = "Wave %d / %d" % [wave, total_waves]
