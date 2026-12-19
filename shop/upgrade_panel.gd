extends Control

signal upgrade_clicked

var cost: int = 0

@onready var title_label: Label = $Rows/Title
@onready var level_label: Label = $Rows/Level
@onready var name_label: Label = $Rows/UpgradeName
@onready var text_label: Label = $Rows/UpgradeText
@onready var button: Button = $Rows/Button


func _ready() -> void:
	button.pressed.connect(upgrade_clicked.emit)
	hide()


func show_defence(title: String, bought: int, upgrade: Dictionary) -> void:
	title_label.text = title
	level_label.text = "Level %d of 3" % (bought + 1)
	button.visible = not upgrade.is_empty()
	if upgrade.is_empty():
		name_label.text = "Fully upgraded"
		text_label.text = "It can't get any meaner."
	else:
		name_label.text = upgrade["name"]
		text_label.text = upgrade["text"]
		cost = upgrade["cost"]
		button.text = "Upgrade: %d gold" % cost
	show()


func show_affordable(gold: int) -> void:
	button.disabled = gold < cost
