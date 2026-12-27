extends AudioStreamPlayer
## Click sound for every button. An autoload, so a new scene doesn't cut it off.


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


# The door, the coin, the die and the shop items play their own sound.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.is_in_group("own_sound") and not node.pressed.is_connected(play):
		node.pressed.connect(play)
