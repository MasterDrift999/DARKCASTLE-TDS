extends "res://enemies/enemy.gd"
## Cracks at half health. Whoever hides inside walks on when it breaks.

const CRACKED := 1
const BURST := 2
const BURST_TIME := 0.15  # Per picture

var hides: String  # Set from balance.json.


func take_damage(amount: float, is_magic: bool = false, is_blast: bool = false) -> void:
	super(amount, is_magic, is_blast)
	if health <= max_health / 2.0:
		sprite.frame = CRACKED


# Swallowed whole, so nobody gets out.
func be_eaten(gold: int) -> void:
	hides = ""
	super(gold)


# The burst pictures replace the cloud.
func puff() -> void:
	pass


# The barrel is gone by then, so the tween belongs to the other enemy.
func burst_into(enemy: Node2D) -> void:
	var picture: Sprite2D = enemy.sprite
	var normal := picture.texture
	enemy.progress = progress
	enemy.set_process(false)
	picture.flip_h = sprite.flip_h
	picture.texture = sprite.texture
	picture.hframes = sprite.hframes
	picture.frame = BURST

	var tween := enemy.create_tween()
	tween.tween_interval(BURST_TIME)
	tween.tween_callback(picture.set_frame.bind(BURST + 1))
	tween.tween_interval(BURST_TIME)
	tween.tween_callback(picture.set_frame.bind(0))
	tween.tween_callback(picture.set_hframes.bind(1))
	tween.tween_callback(picture.set_texture.bind(normal))
	tween.tween_callback(enemy.set_process.bind(true))
