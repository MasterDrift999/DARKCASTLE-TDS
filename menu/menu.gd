extends Node2D
## Main menu: title, level choice, settings and credits.

const Levels := preload("res://maps/levels.gd")
const Saves := preload("res://maps/saves.gd")
const LEVEL_CARD := preload("res://menu/level_card.tscn")
const LOADING := preload("res://menu/loading.tscn")

const ZOOM := 0.5
const GAP := 8.0
const MUSIC_FADE := 0.9
const VERSION_LEFT := 10.0
const VERSION_LEFT_BUTTON := 86.0  # Next to the sky button.

@onready var dim: Control = $Screen/Dim
@onready var holder: Control = $Screen/Holder
@onready var title_page: Control = $Screen/Holder/Title
@onready var levels_page: Control = $Screen/Holder/Levels
@onready var saved_page: Control = $Screen/Holder/SavedGame
@onready var settings: Control = $Screen/Holder/Settings
@onready var credits: Control = $Screen/Holder/Credits
@onready var difficulty_row: Control = $Screen/Holder/Levels/DifficultyRow
@onready var cards: Control = $Screen/Holder/Levels/Cards
@onready var sky_button: Button = $Screen/SkyButton
@onready var version: Label = $Screen/Version
@onready var play_button: Button = $Screen/Holder/Title/PlayButton
@onready var settings_button: Button = $Screen/Holder/Title/SettingsButton
@onready var credits_button: Button = $Screen/Holder/Title/CreditsButton
@onready var quit_button: Button = $Screen/Holder/Title/QuitButton
@onready var back_button: Button = $Screen/Holder/Levels/BackButton


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	holder.resized.connect(fit)
	holder.minimum_size_changed.connect(fit)
	fit()
	play_button.pressed.connect(show_page.bind(levels_page))
	settings_button.pressed.connect(show_page.bind(settings))
	credits_button.pressed.connect(open_credits)
	back_button.pressed.connect(show_page.bind(title_page))
	settings.back_button.pressed.connect(show_page.bind(title_page))
	credits.back_button.pressed.connect(close_credits)
	settings.cheats_button.hide()
	saved_page.continued.connect(continue_level)
	saved_page.restarted.connect(play_level)
	saved_page.closed.connect(show_page.bind(levels_page))
	version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	show_corner()
	quit_button.pressed.connect(get_tree().quit)
	# Browsers can't close the page, so no Quit on web.
	quit_button.visible = not OS.has_feature("web")
	for choice in Levels.DIFFICULTIES:
		var button: Button = difficulty_row.get_node(choice.capitalize())
		button.button_pressed = choice == Levels.difficulty
		button.pressed.connect(Levels.choose_difficulty.bind(choice))
	for level in range(1, Levels.COUNT + 1):
		var card: Button = LEVEL_CARD.instantiate()
		cards.add_child(card)
		card.show_level(level)
		card.pressed.connect(pick_level.bind(level))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if credits.visible:
			close_credits()
		elif saved_page.visible:
			show_page(levels_page)
		else:
			show_page(title_page)


func fit() -> void:
	# The UI size scales everything, so the background zooms the other way.
	$Camera2D.zoom = Vector2.ONE * ZOOM / get_window().content_scale_factor
	# Shrinks the page if it doesn't fit.
	var screen := get_viewport().get_visible_rect().size
	var room := (screen - Vector2.ONE * GAP * 2.0) / holder.get_combined_minimum_size()
	holder.pivot_offset = holder.size / 2.0
	holder.scale = Vector2.ONE * minf(1.0, minf(room.x, room.y))


func show_page(page: Control) -> void:
	for other in [title_page, levels_page, saved_page, settings, credits]:
		other.visible = other == page
	dim.visible = page != title_page
	show_corner()
	$Music.switch_to("credits" if page == credits else "main_menu")
	fit()


func show_corner() -> void:
	sky_button.visible = title_page.visible and sky_button.is_wanted()
	version.visible = title_page.visible
	version.position.x = VERSION_LEFT_BUTTON if sky_button.visible else VERSION_LEFT


func pick_level(level: int) -> void:
	var saved := Saves.read(level)
	if saved.is_empty():
		play_level(level)
	else:
		saved_page.show_game(level, saved)
		show_page(saved_page)


func continue_level(level: int) -> void:
	Saves.pick(level)
	open_level(level)


func play_level(level: int) -> void:
	Saves.delete(level)
	open_level(level)


func open_level(level: int) -> void:
	Levels.choose(level)
	show_loading(Levels.files_of(level), get_tree().change_scene_to_file.bind("res://main.tscn"))


func open_credits() -> void:
	show_loading([Levels.song_file("credits")], show_page.bind(credits))


func close_credits() -> void:
	show_loading([Levels.song_file("main_menu")], show_page.bind(title_page))


func show_loading(files: Array[String], done: Callable) -> void:
	var loading := LOADING.instantiate()
	get_tree().root.add_child(loading)
	loading.load_files(files, done)
	$Music.fade_out(MUSIC_FADE)
