extends VBoxContainer
## Credits page of the main menu. The names open their web page.

@onready var scroll: ScrollContainer = $Board/Scroll
@onready var text: RichTextLabel = $Board/Scroll/Text
@onready var back_button: Button = $BackButton


func _ready() -> void:
	text.meta_clicked.connect(func(link: Variant): OS.shell_open(str(link)))
	visibility_changed.connect(func(): scroll.scroll_vertical = 0)
