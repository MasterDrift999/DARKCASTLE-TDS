extends CanvasLayer
## Rolls a big die for a second, or until everything is loaded.

const FACES := 6  # Tumbling frames come after the faces.
const FRAME_TIME := 0.1
const HOP := 48.0
const REST := 0.4

@onready var die: Sprite2D = $Middle/Die


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func load_files(files: Array[String], done: Callable) -> void:
	# Web builds load without threads, so get the screen up first.
	await get_tree().process_frame
	await get_tree().process_frame
	for file in files:
		ResourceLoader.load_threaded_request(file)
	await roll()
	while files.any(is_loading):
		await roll()
	# Keeps them in memory until the next scene uses them.
	var loaded := files.map(ResourceLoader.load_threaded_get)
	await get_tree().create_timer(REST).timeout
	done.call()
	await get_tree().process_frame
	await get_tree().process_frame
	loaded.clear()
	queue_free()


func is_loading(file: String) -> bool:
	return ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


func roll() -> void:
	$Roll.play()
	var half := FACES * FRAME_TIME / 2.0
	var hop := create_tween().set_trans(Tween.TRANS_QUAD)
	hop.tween_property(die, "position:y", -HOP, half).set_ease(Tween.EASE_OUT)
	hop.tween_property(die, "position:y", 0.0, half).set_ease(Tween.EASE_IN)
	var tumble := create_tween()
	for i in FACES:
		tumble.tween_callback(die.set_frame.bind(FACES + i))
		tumble.tween_interval(FRAME_TIME)
	await tumble.finished
	die.frame = randi_range(0, FACES - 1)
