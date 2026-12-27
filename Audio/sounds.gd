extends Node
## Sound effects. The volumes are on the players in the scene.

const Levels := preload("res://maps/levels.gd")

# Many goblins hitting at once would be one loud noise.
const REST := 60  # In ms.
# These would never stop in a big wave.
const LONG_RESTS: Dictionary[String, int] = {"Slime": 800, "Healing": 600, "Vulture": 200, "Spikes": 150}

var last_played: Dictionary[String, int] = {}
var speed: int = 1


func _ready() -> void:
	get_node(Levels.info()["ambience"]).play()


## Sounds play as fast as the game runs, except the wind and the fire.
func set_speed(game_speed: int) -> void:
	speed = game_speed
	for player: AudioStreamPlayer in get_children():
		if player not in [$Wind, $Fireplace]:
			player.pitch_scale = speed


## Any scene can use this with call_group("sounds", "play", name).
func play(sound: String) -> void:
	var now := Time.get_ticks_msec()
	var rest: int = LONG_RESTS.get(sound, REST) / speed
	if now - last_played.get(sound, -rest) < rest:
		return
	last_played[sound] = now
	get_node(sound).play()
