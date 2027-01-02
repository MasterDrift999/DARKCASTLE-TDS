extends VBoxContainer
## Credits page of the main menu. The names open their web page.

const SPEED := 60.0
const START_DELAY := 0.4

var is_rolling: bool = false
var rolled: float
var delay: float

@onready var scroll: ScrollContainer = $Board/Scroll
@onready var text: RichTextLabel = $Board/Scroll/Text
@onready var back_button: Button = $BackButton


func _ready() -> void:
	text.meta_clicked.connect(func(link: Variant): OS.shell_open(str(link)))
	visibility_changed.connect(restart)
	scroll.get_v_scroll_bar().gui_input.connect(_on_bar_input)


func restart() -> void:
	scroll.scroll_vertical = 0
	rolled = 0.0
	delay = START_DELAY
	is_rolling = visible


func _process(delta: float) -> void:
	if not is_rolling:
		return
	# The mouse wheel counts as touching it too.
	if scroll.scroll_vertical != int(rolled):
		is_rolling = false
		return
	delay -= delta
	if delay > 0.0:
		return
	var bar := scroll.get_v_scroll_bar()
	rolled = clampf(rolled + SPEED * delta, 0.0, maxf(bar.max_value - bar.page, 0.0))
	scroll.scroll_vertical = int(rolled)


func _on_bar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		is_rolling = false
