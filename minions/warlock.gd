extends "res://minions/goblin.gd"
## Targets like a goblin, but throws an orb that bursts on landing.

const ORB := preload("res://minions/orb.tscn")

# Set from balance.json, plus everything the goblin has.
var splash_radius: float
var sees_cloaked: bool

# Set by upgrades. Zero means off.
var hex_damage: float  # Extra share hexed enemies take from every defence.
var hex_time: float
var hex_rest: float
var blast_share: float  # Of the full health of a hexed enemy that dies.
var blast_radius: float
var cloaked_bonus: float
var reveal_time: float


func _ready() -> void:
	super()
	if sees_cloaked:
		collision_mask = 2 + 4  # Normal and cloaked layers.


func attack(target: Node2D) -> void:
	hop()
	sprite.flip_h = target.global_position.x < global_position.x
	var orb := ORB.instantiate()
	orb.position = position
	orb.target = target
	orb.landing_spot = target.global_position
	orb.damage = damage
	orb.is_magic = damage_type == "magic"
	orb.speed = shot_speed
	orb.splash_radius = splash_radius
	orb.cloaked_bonus = cloaked_bonus
	orb.hit.connect(_on_orb_hit)
	get_parent().add_child(orb)


func _on_orb_hit(enemy: Node2D) -> void:
	if hex_time > 0.0:
		enemy.hex(hex_damage, hex_time, hex_rest, blast_share, blast_radius)
	if reveal_time > 0.0:
		enemy.reveal(reveal_time)
