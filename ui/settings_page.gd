extends VBoxContainer
## Settings page of the main menu and the pause menu. Everything but the screen shape is saved.

const SETTINGS_FILE := "user://settings.cfg"

## Fixed shapes are letterboxed.
const SHAPES: Array = [
	["Fit window", 0, 0],
	["16:9", 16, 9],
	["16:10", 16, 10],
	["4:3", 4, 3],
	["21:9", 21, 9],
	["32:9", 32, 9],
]

## In percent.
const UI_SIZES: Array[int] = [70, 80, 90, 100, 110, 120, 130]

## First-launch volume, 0 to 100.
@export var first_volume: float = 30.0

# static: kept when the scene changes.
static var shape_index: int = 0
static var normal_size: Vector2i

var ui_size: int = 100

@onready var music_slider: HSlider = $Board/Options/MusicSlider
@onready var sfx_slider: HSlider = $Board/Options/SfxSlider
@onready var shape_label: Label = $Board/Options/ShapeRow/Shape
@onready var size_label: Label = $Board/Options/SizeRow/Size
@onready var auto_toggle: CheckButton = $Board/Options/AutoToggle
@onready var cheats_button: Button = $CheatsButton
@onready var back_button: Button = $BackButton


func _ready() -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)  # No file yet on first launch.
	music_slider.value = settings.get_value("sound", "volume", first_volume)
	sfx_slider.value = settings.get_value("sound", "sfx_volume", music_slider.value)
	auto_toggle.button_pressed = settings.get_value("game", "auto_waves", false)
	set_volumes()
	set_ui_size(settings.get_value("screen", "ui_size", 100))
	music_slider.value_changed.connect(_on_slider_changed)
	sfx_slider.value_changed.connect(_on_slider_changed)
	# To hear how loud it is now.
	sfx_slider.drag_ended.connect(func(_changed: bool): get_tree().call_group("clicks", "play"))
	auto_toggle.toggled.connect(func(is_on: bool): save("game", "auto_waves", is_on))
	$Board/Options/ShapeRow/Back.pressed.connect(change_shape.bind(-1))
	$Board/Options/ShapeRow/Next.pressed.connect(change_shape.bind(1))
	$Board/Options/SizeRow/Back.pressed.connect(change_ui_size.bind(-1))
	$Board/Options/SizeRow/Next.pressed.connect(change_ui_size.bind(1))
	if normal_size == Vector2i.ZERO:
		normal_size = get_tree().root.content_scale_size
	shape_label.text = SHAPES[shape_index][0]


func save(section: String, key: String, value: Variant) -> void:
	var settings := ConfigFile.new()
	settings.load(SETTINGS_FILE)
	settings.set_value(section, key, value)
	settings.save(SETTINGS_FILE)


func _on_slider_changed(_value: float) -> void:
	set_volumes()
	save("sound", "volume", music_slider.value)
	save("sound", "sfx_volume", sfx_slider.value)


func set_volumes() -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), music_slider.value / 100.0)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("SFX"), sfx_slider.value / 100.0)


func change_ui_size(step: int) -> void:
	var index := clampi(UI_SIZES.find(ui_size) + step, 0, UI_SIZES.size() - 1)
	set_ui_size(UI_SIZES[index])
	save("screen", "ui_size", ui_size)


## This scales the map too, so the cameras zoom the other way.
func set_ui_size(percent: int) -> void:
	ui_size = percent if percent in UI_SIZES else 100
	size_label.text = "%d%%" % ui_size
	get_tree().root.content_scale_factor = ui_size / 100.0


func change_shape(step: int) -> void:
	shape_index = posmod(shape_index + step, SHAPES.size())
	shape_label.text = SHAPES[shape_index][0]
	var root := get_tree().root
	var wide: int = SHAPES[shape_index][1]
	var high: int = SHAPES[shape_index][2]
	if wide == 0:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = normal_size
		return
	# Wider shapes add width, taller ones add height.
	var size_wanted := Vector2(normal_size)
	if float(wide) / high > size_wanted.x / size_wanted.y:
		size_wanted.x = roundf(size_wanted.y * wide / high)
	else:
		size_wanted.y = roundf(size_wanted.x * high / wide)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(size_wanted)
