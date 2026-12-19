extends Node2D

const FODDER := preload("res://enemies/fodder.tscn")

@onready var enemy_path: Path2D = $Map1/EnemyPath


func _ready() -> void:
	spawn_enemy()


func spawn_enemy() -> void:
	var enemy := FODDER.instantiate()
	enemy_path.add_child(enemy)
