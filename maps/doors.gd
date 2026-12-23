extends Node2D
## A level's doors, with arrows over the ones about to be attacked.
## A door belongs to the route with the same name, or to every route if it's the only one.

var next_doors: Array = []
var hero: Node2D = null


func door_of(route: Node) -> Sprite2D:
	return get_node(NodePath(route.name)) if get_child_count() > 1 else get_child(0)


func warn(routes: Array) -> void:
	next_doors = routes.map(door_of)


func _process(_delta: float) -> void:
	var hero_door: Node2D = null
	if is_instance_valid(hero) and not hero.is_queued_for_deletion():
		hero_door = door_of(hero.get_parent())
	for door in get_children():
		if door.has_node("Arrow"):
			door.get_node("Arrow").point(door in next_doors, door == hero_door)
