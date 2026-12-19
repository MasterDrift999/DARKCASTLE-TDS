extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")

@export var throne_max_health: int = 100

@export var total_waves: int = 5

@export var first_wave_size: int = 10

@export var extra_per_wave: int = 2

var throne_health: int
var wave: int = 0
var left_to_spawn: int = 0
var enemies_alive: int = 0
var game_over: bool = false

@onready var enemy_path: Path2D = $Map1/EnemyPath
@onready var spawn_timer: Timer = $SpawnTimer
@onready var throne_label: Label = $HUD/ThroneLabel
@onready var wave_label: Label = $HUD/WaveLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var button: Button = $HUD/Button


func _ready() -> void:
	throne_health = throne_max_health
	spawn_timer.timeout.connect(spawn_enemy)
	button.pressed.connect(_on_button_pressed)
	message_label.text = "Click the path to place traps, then start the wave."
	update_labels()


func _on_button_pressed() -> void:
	if game_over:
		get_tree().reload_current_scene()
	else:
		start_wave()


func start_wave() -> void:
	wave += 1
	left_to_spawn = first_wave_size + extra_per_wave * (wave - 1)
	button.hide()
	message_label.text = ""
	update_labels()
	spawn_enemy()
	spawn_timer.start()


func spawn_enemy() -> void:
	var enemy := FODDER.instantiate()
	enemy.died.connect(_on_enemy_died)
	enemy.reached_throne.connect(_on_enemy_reached_throne.bind(enemy))
	enemy_path.add_child(enemy)

	enemies_alive += 1
	left_to_spawn -= 1
	if left_to_spawn == 0:
		spawn_timer.stop()


func _on_enemy_died() -> void:
	enemies_alive -= 1
	check_wave_finished()


func _on_enemy_reached_throne(enemy: Node) -> void:
	if game_over:
		return
	enemies_alive -= 1
	throne_health = maxi(throne_health - enemy.throne_damage, 0)
	update_labels()
	if throne_health == 0:
		lose()
	else:
		check_wave_finished()


func check_wave_finished() -> void:
	if game_over or left_to_spawn > 0 or enemies_alive > 0:
		return
	if wave == total_waves:
		end_game("Level complete! The throne is yours. For now.")
	else:
		message_label.text = "Wave %d is over. Get ready for the next one." % wave
		button.text = "Start wave %d" % (wave + 1)
		button.show()


func lose() -> void:
	spawn_timer.stop()
	for enemy in enemy_path.get_children():
		enemy.queue_free()
	end_game("The throne has fallen. To pitchforks, of all things.")


func end_game(message: String) -> void:
	game_over = true
	message_label.text = message
	button.text = "Play again"
	button.show()


func update_labels() -> void:
	throne_label.text = "Throne: %d / %d" % [throne_health, throne_max_health]
	wave_label.text = "Wave %d / %d" % [wave, total_waves]
