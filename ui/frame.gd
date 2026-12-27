extends Control
## Shrinks the big panels when they don't fit, for example with a big UI size.

const GAP := 8.0

@onready var stats: Control = $StatsPanel
@onready var shop: Control = $Shop
@onready var start_button: Control = $Button
@onready var pause_button: Control = $PauseButton
@onready var banner_holder: Control = $BannerHolder
@onready var banner: Control = $BannerHolder/Banner
@onready var boss_holder: Control = $BossHolder
@onready var boss_bar: Control = $BossHolder/Bar
@onready var defence_panel: Control = $DefencePanel
@onready var defence_box: Control = $DefencePanel/Panel
@onready var cheats_holder: Control = $CheatMenu/Holder
@onready var cheats: Control = $CheatMenu/Holder/Panel


func _ready() -> void:
	for control: Control in [self, stats, banner, boss_bar, defence_box, cheats]:
		control.resized.connect(fit)
	fit()


func fit() -> void:
	var middle := size.x / 2.0
	# Room in the middle, between the gold on the left and the shop on the right.
	var room := 2.0 * (middle - maxf(stats.position.x + stats.size.x, shop.size.x + GAP) - GAP)
	# At the bottom the pause button is in the way too.
	var bottom_room := minf(room, 2.0 * (pause_button.position.x - middle - GAP))
	shrink(banner_holder, Vector2(middle, 0), room / banner.size.x)
	shrink(boss_holder, Vector2(middle, 0), bottom_room / boss_bar.size.x)
	if defence_panel.is_at_side:
		var tall := size.y + start_button.offset_top - defence_panel.offset_top - GAP
		shrink(defence_panel, Vector2(defence_panel.size.x, 0), tall / defence_box.size.y)
	else:
		shrink(defence_panel, Vector2(middle, defence_panel.size.y), bottom_room / defence_box.size.x)
	shrink(cheats_holder, Vector2(middle, 0), (size.y - GAP) / cheats.size.y)


func shrink(control: Control, pivot: Vector2, amount: float) -> void:
	control.pivot_offset = pivot
	control.scale = Vector2.ONE * minf(amount, 1.0)
