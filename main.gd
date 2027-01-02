extends Node2D
## Runs the waves and tracks the door's health and gold.

const FODDER := preload("res://enemies/fodder.tscn")
const KNIGHT := preload("res://enemies/knight.tscn")
const ARCHER := preload("res://enemies/archer.tscn")
const HEALER := preload("res://enemies/healer.tscn")
const BARREL := preload("res://enemies/barrel.tscn")
const HERO := preload("res://enemies/hero.tscn")
const DOG := preload("res://enemies/dog.tscn")  # Russel.

const Balance := preload("res://balance.gd")
const Levels := preload("res://maps/levels.gd")
const Saves := preload("res://maps/saves.gd")
const TUTORIAL := preload("res://ui/tutorial.tscn")
const HEART := preload("res://ui/heart.png")
const LOADING := preload("res://menu/loading.tscn")

const ENEMIES: Dictionary[String, PackedScene] = {
	"fodder": FODDER,
	"knight": KNIGHT,
	"archer": ARCHER,
	"healer": HEALER,
	"barrel": BARREL,
}

const DEFEAT_MESSAGE := "HenryTheHero has breached the DARKCASTLE. With a stick..."
const VICTORY_MESSAGE := "The DARKLORD is pleased, for now"

const MAP_RIGHT_EDGE := 2304.0
const ZOOM := 0.5
const MUSIC_FADE := 0.9
const KNOCK_GAP := 0.25
const SHAKE: Array[float] = [10.0, -8.0, 5.0, -3.0, 0.0]
## Outer wall, balcony, and a strip of sky as wide as the balcony.
const OUTSIDE_WIDTH := 608.0

# Set from "globals" in balance.json.
var sell_value: float
var auto_wave_delay: float

# Set from the level in balance.json.
var starting_gold: Dictionary  # One amount per difficulty.
var door_max_health: int
var wave_count: int
var mini_boss_wave: int

var wave_bonus: Dictionary  # One amount per difficulty.

# Late game gold rules. Russel always pays his own gold.
var late_gold_wave: int
var late_kill_gold: int
var late_wave_bonus: int

var coin_share_wave: int
var kills_per_coin: int
var shared_kills: int = 0

# Speed added per wave, as a share of normal speed. Not for bosses.
var speed_growth: float

var late_health_wave: int
var late_health: float

# Minimum resistance from late_resistance_wave; higher ones are kept.
var late_resistance_wave: int
var late_resistance: float

var enemy_changes: Dictionary  # Numbers that differ in this level.
var defence_changes: Dictionary
var defences: Dictionary  # What the shop sells, and from which wave. Empty means everything.
var has_upgrades: bool = false

var waves: Array

var door_health: int
var gold: int
var wave: int = 0
# Upcoming enemies. A float is a pause between groups.
var spawn_queue: Array = []
var enemies_alive: int = 0
var game_over: bool = false
var knocking: Tween
var shaking: Tween
var last_save: Dictionary = {}
var tutorial: Control = null
var open_routes: Array = []  # The routes this wave uses.

@onready var routes: Node2D = $Map/Routes
@onready var doors: Node2D = $Map/Doors
@onready var camera: Camera2D = $Camera2D
@onready var spawn_timer: Timer = $SpawnTimer
@onready var auto_timer: Timer = $AutoTimer
@onready var message_timer: Timer = $MessageTimer
@onready var door_icon: TextureButton = $HUD/Frame/StatsPanel/Rows/DoorRow/Door
@onready var door_label: Label = $HUD/Frame/StatsPanel/Rows/DoorRow/DoorLabel
@onready var gold_label: Label = $HUD/Frame/StatsPanel/Rows/GoldRow/GoldLabel
@onready var wave_label: Label = $HUD/Frame/WaveHolder/WavePanel/WaveLabel
@onready var banner: Control = $HUD/Frame/BannerHolder/Banner
@onready var boss_bar: Control = $HUD/Frame/BossHolder
@onready var message_label: Label = $HUD/Frame/BannerHolder/Banner/MessageLabel
@onready var button: Button = $HUD/Frame/Button
@onready var pause_button: Button = $HUD/Frame/PauseButton
@onready var speed_button: Button = $HUD/Frame/SpeedButton
@onready var dice: Button = $HUD/Frame/Dice
@onready var cheat_menu: Control = $HUD/Frame/CheatMenu
@onready var end_screen: Control = $HUD/Frame/EndScreen
@onready var end_title: Label = $HUD/Frame/EndScreen/Holder/Panel/Rows/Title
@onready var end_message: Label = $HUD/Frame/EndScreen/Holder/Panel/Rows/Message
@onready var next_button: Button = $HUD/Frame/EndScreen/Holder/Panel/Rows/Buttons/NextButton
@onready var end_button: Button = $HUD/Frame/EndScreen/Holder/Panel/Rows/Buttons/Button
@onready var demo_end: Control = $HUD/Frame/DemoEnd
@onready var shop: Control = $HUD/Frame/Shop
@onready var defence_panel: Control = $HUD/Frame/DefencePanel
@onready var placer: Node2D = $Traps
@onready var auto_toggle: CheckButton = $HUD/Frame/PauseScreen/Holder/Settings/Board/Options/AutoToggle


# Before the other nodes are ready, because they look for the map.
func _enter_tree() -> void:
	var map: Node2D = load(Levels.info()["map"]).instantiate()
	map.name = "Map"
	add_child(map)
	move_child(map, 0)


func _ready() -> void:
	Balance.apply(self, "globals")
	Balance.apply(self, "levels", str(Levels.current))
	if wave_count > waves.size():
		push_error("balance.json: wave_count is %d, but there are only %d waves." % [wave_count, waves.size()])
		wave_count = waves.size()
	auto_timer.wait_time = maxf(auto_wave_delay, 0.01)  # Timers can't wait 0 seconds.
	door_health = door_max_health
	gold = starting_gold[Levels.difficulty]
	spawn_timer.timeout.connect(spawn_enemy)
	auto_timer.timeout.connect(start_wave)
	message_timer.timeout.connect(banner.hide)
	button.pressed.connect(start_wave)
	door_icon.pressed.connect(knock)
	if doors.get_child_count() == 0:
		door_icon.texture_normal = HEART
	$HUD/Frame/StatsPanel/Rows/GoldRow/Coin.pressed.connect($Sounds.play.bind("Coin"))
	next_button.pressed.connect(to_next_level)
	end_button.pressed.connect(get_tree().reload_current_scene)
	$HUD/Frame/EndScreen/Holder/Panel/Rows/Buttons/MenuButton.pressed.connect(to_menu)
	demo_end.menu_button.pressed.connect(to_menu)
	demo_end.back_button.pressed.connect(show_demo_end.bind(false))
	auto_toggle.toggled.connect(_on_auto_toggled)
	var costs: Array[int] = []
	for index in placer.DEFENCES.size():
		costs.append(placer.cost_of(index))
	shop.setup(placer.DEFENCES, costs)
	cheat_menu.setup(wave_count)
	shop.item_clicked.connect(placer.toggle_selected)
	placer.selection_changed.connect(shop.show_selected)
	if Levels.info()["doors_below"]:
		boss_bar.move_to_top()
	if Levels.info()["has_tutorial"] or Levels.info().has("free_defences") or Levels.info().has("upgrade_lesson"):
		tutorial = TUTORIAL.instantiate()
		end_screen.add_sibling(tutorial)
		tutorial.get_parent().move_child(tutorial, end_screen.get_index())
	if Levels.info()["doors_below"] or Levels.info()["has_tutorial"] or has_upgrades:
		boss_bar.push_up = null
		defence_panel.move_to_side()
	if Levels.info()["has_tutorial"]:
		banner.hide()
	else:
		show_round_message(1)
	pick_routes(1)
	unlock_defences(1)
	var saved := Saves.take_picked()
	if saved.is_empty():
		var ready_made: Dictionary = Levels.info().get("starts_with", {})
		for cell: Vector2i in ready_made:
			placer.place_ready_made(ready_made[cell], cell)
	else:
		load_game(saved)
	$SaveTimer.timeout.connect(save_game)
	get_viewport().size_changed.connect(fit_camera)
	fit_camera()
	update_labels()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


## Only between waves, so a wave that was cut off starts over.
func save_game() -> void:
	if game_over or wave == 0 or not button.visible or dice.rolling:
		return
	var data := {
		"difficulty": Levels.difficulty,
		"wave": wave,
		"gold": gold,
		"health": door_health,
		"shared_kills": shared_kills,
		"rolls_left": dice.rolls_left,
		"defences": placer.saved_defences(),
	}
	if tutorial and tutorial.has_rolls:
		data["next_rolls"] = dice.next_rolls.duplicate()
	if data != last_save:
		last_save = data
		Saves.write(Levels.current, data)


func load_game(saved: Dictionary) -> void:
	wave = int(saved["wave"])
	gold = int(saved["gold"])
	door_health = int(saved["health"])
	shared_kills = int(saved["shared_kills"])
	dice.reset_rolls()
	if saved.get("rolls_left") is float:
		dice.rolls_left = clampi(int(saved["rolls_left"]), 0, dice.rolls_per_wave)
	for defence: Dictionary in saved["defences"]:
		placer.load_defence(defence)
	if tutorial and saved.get("next_rolls") is Array:
		tutorial.has_rolls = true
		dice.next_rolls.assign(saved["next_rolls"])
	get_ready_for_next_wave()
	auto_timer.stop()


# Wave 1 always waits for the button.
func _on_auto_toggled(_is_on: bool) -> void:
	var between_waves := wave > 0 and button.visible and not game_over
	if between_waves:
		get_ready_for_next_wave()


func start_wave() -> void:
	save_game()
	auto_timer.stop()
	wave += 1
	fill_spawn_queue()
	show_start_button(false)
	show_round_message(wave)
	if Levels.info()["wave_sounds"].has(wave):
		$Sounds.play(Levels.info()["wave_sounds"][wave])
	update_labels()
	spawn_enemy()


# The speed button takes its place during a wave.
func show_start_button(is_waiting: bool) -> void:
	button.visible = is_waiting
	speed_button.visible = not is_waiting


func show_round_message(round_number: int) -> void:
	var messages: Array = Levels.info()["messages"]
	if round_number <= messages.size():
		show_message(messages[round_number - 1])
	else:
		show_message("Hold the door!")


## Gone again after a few seconds, just as long at double speed.
func show_message(text: String) -> void:
	message_label.text = text
	banner.show()
	message_timer.start()


func unlock_defences(number: int) -> void:
	if not defences.is_empty():
		shop.sell_only(defences.keys().filter(func(id): return defences[id] <= number))


## A wave without "doors" uses every route.
func pick_routes(number: int) -> void:
	open_routes = routes.get_children()
	if waves[number - 1].has("doors"):
		open_routes = waves[number - 1]["doors"].map(func(route): return routes.get_node(route))


## The wave's groups; a wave without "groups" is one group.
static func groups_of(wave_info: Dictionary) -> Array:
	if wave_info.has("groups"):
		return wave_info["groups"]
	return [{"enemies": wave_info["enemies"]}]


# Each group is shuffled on its own.
func fill_spawn_queue() -> void:
	spawn_queue.clear()
	var wave_info: Dictionary = waves[wave - 1]
	for group: Dictionary in groups_of(wave_info):
		var part: Array = []
		var counts: Dictionary = group["enemies"]
		for enemy_name: String in counts:
			for i in int(counts[enemy_name]):
				part.append(ENEMIES[enemy_name])
		part.shuffle()
		spawn_queue.append_array(part)
		if group.has("pause_after"):
			spawn_queue.append(float(group["pause_after"]))

	if wave == mini_boss_wave:
		insert_after(DOG, int(wave_info.get("russel_after", -1)))
	if wave == wave_count:
		insert_after(HERO, int(wave_info.get("hero_after", -1)))


# Inserts a boss after this many enemies, or at the end if -1.
func insert_after(boss: PackedScene, enemies: int) -> void:
	var place := spawn_queue.size()
	var enemies_before := 0
	for i in spawn_queue.size():
		if enemies_before == enemies:
			place = i
			break
		if spawn_queue[i] is PackedScene:
			enemies_before += 1
	spawn_queue.insert(place, boss)


func spawn_enemy() -> void:
	if not spawn_queue.is_empty():
		add_enemy(spawn_queue.pop_front())
	var wait: float = waves[wave - 1]["spawn_gap"]
	if not spawn_queue.is_empty() and spawn_queue[0] is float:
		wait = spawn_queue.pop_front()
	if spawn_queue.is_empty():
		spawn_timer.stop()
	else:
		spawn_timer.start(wait)


## Spawns an enemy, scaled for the current wave. Without a route it picks one.
func add_enemy(next_enemy: PackedScene, route: Node = null) -> Node2D:
	var enemy := next_enemy.instantiate()
	Balance.set_numbers(enemy, enemy_changes.get(enemy.balance_id, {}), "enemy_changes")
	if next_enemy != HERO and next_enemy != DOG:
		enemy.speed *= 1.0 + speed_growth * wave
		if wave >= late_health_wave:
			enemy.max_health *= late_health
		enemy.max_health *= waves[maxi(wave, 1) - 1].get("health", 1.0)
	if wave >= late_resistance_wave:
		enemy.physical_resistance = maxf(enemy.physical_resistance, late_resistance)
		enemy.magic_resistance = maxf(enemy.magic_resistance, late_resistance)
	if wave >= late_gold_wave and next_enemy != DOG:
		enemy.gold_reward = late_kill_gold
		enemy.shares_coin = wave >= coin_share_wave
	enemy.died.connect(_on_enemy_died.bind(enemy))
	enemy.reached_door.connect(_on_enemy_reached_door.bind(enemy))

	if route == null:
		route = open_routes.pick_random()
	route.add_child(enemy)
	if next_enemy == HERO:
		boss_bar.track(enemy)

	enemies_alive += 1
	return enemy


func _on_enemy_died(enemy: Node) -> void:
	enemies_alive -= 1
	if enemy.instant_loss:
		$Sounds.play("HenryDies")
	elif enemy.balance_id == "russel":
		$Sounds.play("RusselDies")
	if enemy.shares_coin:
		shared_kills += 1
		if shared_kills % kills_per_coin == 0:
			gold += enemy.gold_reward
	else:
		gold += enemy.gold_reward
	if enemy.get("hides") and not game_over:
		enemy.burst_into(add_enemy(ENEMIES[enemy.hides], enemy.get_parent()))
	update_labels()
	check_wave_finished()


func _on_enemy_reached_door(enemy: Node) -> void:
	if game_over:
		return
	$Sounds.play("Knock")
	shake()
	enemies_alive -= 1
	if enemy.instant_loss:
		door_health = 0
	else:
		door_health = maxi(door_health - enemy.door_damage, 0)
	update_labels()

	if door_health == 0:
		lose(doors.door_of(enemy.get_parent()))
	else:
		check_wave_finished()


# Only up and down, so nothing shows past the sides of the map.
func shake() -> void:
	if shaking:
		shaking.kill()
	shaking = create_tween()
	for height: float in SHAKE:
		shaking.tween_property(camera, "offset:y", height, 0.05)


func knock() -> void:
	if knocking and knocking.is_running():
		return
	knocking = create_tween().set_loops(3)
	knocking.tween_callback($Sounds.play.bind("Knock"))
	knocking.tween_interval(KNOCK_GAP)


func check_wave_finished() -> void:
	if button.visible:
		return  # Extra enemies from a cheat between waves.
	if game_over or not spawn_queue.is_empty() or enemies_alive > 0:
		return
	gold += late_wave_bonus if wave >= late_gold_wave else int(wave_bonus[Levels.difficulty])
	update_labels()
	if wave == wave_count:
		Levels.mark_beaten(Levels.current)
		$Sounds.play("Victory")
		end_game("Victory", VICTORY_MESSAGE)
		if Levels.current < Levels.COUNT:
			next_button.show()
			next_button.text = "Continue to level %d" % (Levels.current + 1)
	else:
		dice.reset_rolls()
		get_ready_for_next_wave()


func get_ready_for_next_wave() -> void:
	pick_routes(wave + 1)
	unlock_defences(wave + 1)
	button.text = "Start wave %d" % (wave + 1)
	show_start_button(true)
	if auto_toggle.button_pressed:
		show_message("Wave %d is beaten back. More approach!" % wave)
		auto_timer.start()
		if tutorial != null:
			tutorial.update()  # Stops the timer if there is something to learn first.
	else:
		show_message("Wave %d is beaten back. Make ready for the next!" % wave)
		auto_timer.stop()


## Keeps the castle at the right edge; wider screens show more forest.
## Tower levels stay in the middle, but the balcony and some sky go first.
func fit_camera() -> void:
	camera.zoom = Vector2.ONE * ZOOM / get_window().content_scale_factor
	var width := get_viewport().get_visible_rect().size.x / camera.zoom.x
	if Levels.info()["centered"]:
		var extra := maxf(width - MAP_RIGHT_EDGE, 0.0)
		var left := minf(extra, maxf(extra / 2.0, OUTSIDE_WIDTH))
		camera.position.x = width / 2.0 - left
	else:
		camera.position.x = MAP_RIGHT_EDGE - width / 2.0


## Cheat: ends the current or next wave.
func skip_wave() -> void:
	if button.visible:
		auto_timer.stop()
		wave += 1
		show_start_button(false)
	remove_enemies()
	check_wave_finished()


## Cheat: jumps to the given wave.
func go_to_wave(number: int) -> void:
	remove_enemies()
	wave = number - 1
	dice.reset_rolls()
	button.text = "Start wave %d" % number
	show_start_button(true)
	show_round_message(number)
	pick_routes(number)
	unlock_defences(number)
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


func lose(broken_door: Sprite2D = null) -> void:
	if broken_door:
		broken_door.frame = 1
	$Sounds.play("Defeat")
	spawn_timer.stop()
	get_tree().call_group("enemies", "queue_free")
	end_game("Defeat", Levels.info().get("defeat_message", DEFEAT_MESSAGE))


func end_game(title: String, message: String) -> void:
	game_over = true
	Saves.delete(Levels.current)
	button.hide()
	pause_button.hide()
	speed_button.hide()
	dice.hide()
	speed_button.button_pressed = false
	banner.hide()
	end_title.text = title
	end_message.text = message
	end_screen.show()


func to_menu() -> void:
	save_game()
	leave(["res://menu/menu.tscn", Levels.song_file("main_menu")], "res://menu/menu.tscn", Levels.current)


func to_next_level() -> void:
	if not Levels.LEVELS.has(Levels.current + 1):
		show_demo_end(true)
		return
	Saves.pick(Levels.current + 1)
	leave(Levels.files_of(Levels.current + 1), "res://main.tscn", Levels.current + 1)


func show_demo_end(is_open: bool) -> void:
	demo_end.visible = is_open
	end_screen.visible = not is_open


# The game stands still behind the loading screen.
func leave(files: Array[String], scene: String, level: int) -> void:
	speed_button.button_pressed = false
	if not get_tree().paused:
		$Music.process_mode = PROCESS_MODE_ALWAYS
		$Music.fade_out(MUSIC_FADE)
	get_tree().paused = true
	var loading := LOADING.instantiate()
	get_tree().root.add_child(loading)
	loading.load_files(files, open_scene.bind(scene, level))


func open_scene(scene: String, level: int) -> void:
	Levels.choose(level)
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)


func update_labels() -> void:
	door_label.text = "Health: %d / %d" % [door_health, door_max_health]
	gold_label.text = "Gold: %d" % gold
	shop.show_affordable(gold)
	defence_panel.show_affordable(gold)
	wave_label.text = "Wave %d / %d" % [wave, wave_count]
