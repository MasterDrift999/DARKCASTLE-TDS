extends Node2D
## A level's doors.
## A door belongs to the route with the same name, or to every route if it's the only one.
## The forest has none.


func door_of(route: Node) -> Sprite2D:
	if get_child_count() == 0:
		return null
	return get_node(NodePath(route.name)) if get_child_count() > 1 else get_child(0)
