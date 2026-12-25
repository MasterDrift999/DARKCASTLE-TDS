extends Node2D
## Main menu: title, level choice and settings.

const Levels := preload("res://maps/levels.gd")
const LEVEL_CARD := preload("res://menu/level_card.tscn")

@onready var title_page: Control = $Screen/Holder/Title
@onready var levels_page: Control = $Screen/Holder/Levels
@onready var settings: Control = $Screen/Holder/Settings
@onready var cards: Control = $Screen/Holder/Levels/Cards
@onready var play_button: Button = $Screen/Holder/Title/PlayButton
@onready var settings_button: Button = $Screen/Holder/Title/SettingsButton
@onready var quit_button: Button = $Screen/Holder/Title/QuitButton
@onready var back_button: Button = $Screen/Holder/Levels/BackButton


func _ready() -> void:
	get_viewport().size_changed.connect(fit_camera)
	fit_camera()
	play_button.pressed.connect(show_page.bind(levels_page))
	settings_button.pressed.connect(show_page.bind(settings))
	back_button.pressed.connect(show_page.bind(title_page))
	settings.back_button.pressed.connect(show_page.bind(title_page))
	settings.cheats_button.hide()
	quit_button.pressed.connect(get_tree().quit)
	# Browsers can't close the page, so no Quit on web.
	quit_button.visible = not OS.has_feature("web")
	for level in Levels.LEVELS:
		var card: Button = LEVEL_CARD.instantiate()
		cards.add_child(card)
		card.show_level(level)
		card.pressed.connect(play_level.bind(level))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		show_page(title_page)


# The UI size scales everything, so the map zooms the other way.
func fit_camera() -> void:
	$Camera2D.zoom = Vector2.ONE / get_window().content_scale_factor


func show_page(page: Control) -> void:
	for other in [title_page, levels_page, settings]:
		other.visible = other == page


func play_level(level: int) -> void:
	Levels.choose(level)
	get_tree().change_scene_to_file("res://main.tscn")
