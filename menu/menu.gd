extends Node2D
## Main menu: title, level choice, settings and credits.

const Levels := preload("res://maps/levels.gd")
const LEVEL_CARD := preload("res://menu/level_card.tscn")

const ZOOM := 0.5
const GAP := 8.0

@onready var dim: Control = $Screen/Dim
@onready var holder: Control = $Screen/Holder
@onready var title_page: Control = $Screen/Holder/Title
@onready var levels_page: Control = $Screen/Holder/Levels
@onready var settings: Control = $Screen/Holder/Settings
@onready var credits: Control = $Screen/Holder/Credits
@onready var difficulty_row: Control = $Screen/Holder/Levels/DifficultyRow
@onready var cards: Control = $Screen/Holder/Levels/Cards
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
	credits_button.pressed.connect(show_page.bind(credits))
	back_button.pressed.connect(show_page.bind(title_page))
	settings.back_button.pressed.connect(show_page.bind(title_page))
	credits.back_button.pressed.connect(show_page.bind(title_page))
	settings.cheats_button.hide()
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
		card.pressed.connect(play_level.bind(level))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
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
	for other in [title_page, levels_page, settings, credits]:
		other.visible = other == page
	dim.visible = page != title_page
	$Music.switch_to("credits" if page == credits else "main_menu")
	fit()


func play_level(level: int) -> void:
	Levels.choose(level)
	get_tree().change_scene_to_file("res://main.tscn")
