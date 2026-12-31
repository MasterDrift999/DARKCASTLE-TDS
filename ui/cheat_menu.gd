extends Control
## Test cheats. Process Mode is Always, so it works while paused.

const Levels := preload("res://maps/levels.gd")
const Saves := preload("res://maps/saves.gd")

## Display names; others use their balance.json name.
const ENEMY_NAMES := {"fodder": "Villager"}

const AMOUNTS: Array[int] = [1, 2, 3, 5, 10, 20, 50, 100]

const CHEAT_GOLD := 1000
const SMALL := 0.5

var enemy_index: int = 0
var amount_index: int = 0
var to_spawn: Array[PackedScene] = []
var is_reset_sure: bool = false

@onready var game: Node2D = $"../../.."
@onready var rows: Control = $Holder/Panel/Rows
@onready var status: Label = $Holder/Panel/Rows/Status
@onready var wave_grid: GridContainer = $Holder/Panel/Rows/Waves
@onready var enemy_label: Label = $Holder/Panel/Rows/EnemyRow/Enemy
@onready var amount_label: Label = $Holder/Panel/Rows/EnemyRow/Amount
@onready var spawn_button: Button = $Holder/Panel/Rows/EnemyRow/Spawn
@onready var small_button: Button = $Holder/Panel/Rows/SmallSprites
@onready var unlock_button: Button = $Holder/Panel/Rows/MenuRow/UnlockAll
@onready var sky_button: Button = $Holder/Panel/Rows/MenuRow/SkyButton
@onready var reset_button: Button = $Holder/Panel/Rows/MenuRow/Reset
@onready var spawn_timer: Timer = $SpawnTimer


func _ready() -> void:
	$Holder/Panel/Rows/TopRow/SkipWave.pressed.connect(skip_wave)
	$Holder/Panel/Rows/TopRow/Gold.pressed.connect(add_gold)
	$Holder/Panel/Rows/TopRow/NoGold.pressed.connect(remove_gold)
	$Holder/Panel/Rows/EnemyRow/EnemyBack.pressed.connect(change_enemy.bind(-1))
	$Holder/Panel/Rows/EnemyRow/EnemyNext.pressed.connect(change_enemy.bind(1))
	$Holder/Panel/Rows/EnemyRow/Less.pressed.connect(change_amount.bind(-1))
	$Holder/Panel/Rows/EnemyRow/More.pressed.connect(change_amount.bind(1))
	$Holder/Panel/Rows/BossRow/Russel.pressed.connect(spawn_boss.bind("Russel", game.DOG))
	$Holder/Panel/Rows/BossRow/Henry.pressed.connect(spawn_boss.bind("Henry", game.HERO))
	$Holder/Panel/Rows/Close.pressed.connect(close)
	spawn_button.pressed.connect(spawn_picked)
	small_button.toggled.connect(set_small_sprites)
	unlock_button.button_pressed = Levels.read("game", "all_unlocked", false)
	sky_button.button_pressed = Levels.read("game", "sky_button", false)
	unlock_button.toggled.connect(set_all_unlocked)
	sky_button.toggled.connect(set_sky_button)
	reset_button.pressed.connect(reset_progress)
	name_menu_buttons()
	spawn_timer.timeout.connect(spawn_next)
	change_enemy(0)
	change_amount(0)


func setup(wave_count: int) -> void:
	for number in range(1, wave_count + 1):
		var wave_button := Button.new()
		wave_button.text = str(number)
		wave_button.custom_minimum_size = Vector2(46, 38)
		wave_button.focus_mode = Control.FOCUS_NONE
		wave_button.pressed.connect(go_to_wave.bind(number))
		wave_grid.add_child(wave_button)


func open() -> void:
	status.text = "The game is paused"
	ask_reset(false)
	get_tree().paused = true
	show()


func close() -> void:
	hide()
	get_tree().paused = false


func skip_wave() -> void:
	to_spawn.clear()
	game.skip_wave()
	status.text = "Wave %d skipped" % game.wave
	if game.game_over:
		close()  # Last wave: let the end screen show.


func add_gold() -> void:
	game.gold += CHEAT_GOLD
	game.update_labels()
	status.text = "+%d gold" % CHEAT_GOLD


func remove_gold() -> void:
	game.gold = 0
	game.update_labels()
	status.text = "All gold is gone"


func go_to_wave(number: int) -> void:
	to_spawn.clear()
	game.go_to_wave(number)
	status.text = "Ready for wave %d" % number


func change_enemy(step: int) -> void:
	enemy_index = posmod(enemy_index + step, game.ENEMIES.size())
	enemy_label.text = picked_enemy_name()


func change_amount(step: int) -> void:
	amount_index = clampi(amount_index + step, 0, AMOUNTS.size() - 1)
	amount_label.text = str(AMOUNTS[amount_index])


func picked_enemy_name() -> String:
	var id: String = game.ENEMIES.keys()[enemy_index]
	return ENEMY_NAMES.get(id, id.capitalize())


func spawn_picked() -> void:
	for i in AMOUNTS[amount_index]:
		to_spawn.append(game.ENEMIES.values()[enemy_index])
	status.text = "%d x %s on the way" % [AMOUNTS[amount_index], picked_enemy_name()]


func spawn_boss(boss_name: String, scene: PackedScene) -> void:
	to_spawn.append(scene)
	status.text = "%s is on the way" % boss_name


# Doesn't run while paused.
func spawn_next() -> void:
	if game.game_over:
		to_spawn.clear()
	elif not to_spawn.is_empty():
		game.add_enemy(to_spawn.pop_front())


func set_all_unlocked(is_on: bool) -> void:
	Levels.save("all_unlocked", is_on)
	status.text = "All levels can be played" if is_on else "Only levels you unlocked can be played"
	name_menu_buttons()


func set_sky_button(is_on: bool) -> void:
	Levels.save("sky_button", is_on)
	status.text = "Sky button in the main menu" if is_on else "No sky button in the main menu"
	name_menu_buttons()


# Needs a second click.
func reset_progress() -> void:
	if not is_reset_sure:
		ask_reset(true)
		return
	ask_reset(false)
	unlock_button.button_pressed = false
	game.save_game()  # So it doesn't save this wave again afterwards.
	Saves.reset()
	status.text = "Progress and saved games are gone"


func ask_reset(is_sure: bool) -> void:
	is_reset_sure = is_sure
	reset_button.text = "Are you sure?" if is_sure else "Reset progress"


func name_menu_buttons() -> void:
	unlock_button.text = "Unlock all levels: ON" if unlock_button.button_pressed else "Unlock all levels: OFF"
	sky_button.text = "Sky button: ON" if sky_button.button_pressed else "Sky button: OFF"


## Halves sprite sizes only; ranges and hits stay the same.
func set_small_sprites(is_small: bool) -> void:
	small_button.text = "Small sprites: ON" if is_small else "Small sprites: OFF"
	status.text = "Sprites are half size" if is_small else "Sprites are normal size"
	for sprite: Node in game.find_children("*", "Sprite2D", true, false):
		if can_shrink(sprite):
			sprite.scale *= SMALL if is_small else 1.0 / SMALL
	if is_small:
		get_tree().node_added.connect(_on_node_added)
	else:
		get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if can_shrink(node):
		node.scale *= SMALL


# Enemies and defences hold their sprite; shots and the preview are sprites.
func can_shrink(node: Node) -> bool:
	if not node is Sprite2D:
		return false
	var parent := node.get_parent()
	return parent == game.placer or parent.is_in_group("enemies") or parent.is_in_group("traps")
