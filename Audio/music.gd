extends AudioStreamPlayer
## Loops the song of the menu, the credits or the level.

const Levels := preload("res://maps/levels.gd")
const SWITCH_FADE := 0.4

## In dB, so every song sounds equally loud.
const VOLUMES: Dictionary[String, float] = {
	"main_menu": 7.4,
	"credits": 0.8,
	"level_02_castle_front": -2.8,
	"level_05_armoury": -2.9,
	"level_08_clock_tower": 1.6,
	"level_09_bedroom": -4.4,
	"level_10_tower_top": -2.6,
}

@export var song: String = "main_menu"
## Plays the song of the picked level instead.
@export var use_level_song: bool = false

## Kept across restarts so the same song doesn't start over.
static var last_song: String = ""
static var resume_at: float = 0.0

## Where the other songs of this scene stopped.
var stopped_at: Dictionary[String, float] = {}
var fade: Tween

@onready var normal_volume: float = volume_db


func _ready() -> void:
	if use_level_song:
		song = Levels.SONGS[Levels.current]
	finished.connect(play)
	start(resume_at if song == last_song else 0.0)


func switch_to(other: String) -> void:
	if other == song:
		return
	stopped_at[last_song] = get_playback_position()
	song = other
	if volume_linear > 0.0:
		fade_out(SWITCH_FADE)
		await fade.finished
	start(stopped_at.get(song, 0.0))


func fade_out(seconds: float) -> void:
	if fade:
		fade.kill()
	fade = create_tween()
	fade.tween_property(self, "volume_linear", 0.0, seconds)


func start(from: float) -> void:
	if fade:
		fade.kill()
	stream = load(Levels.song_file(song))
	if stream == null:
		push_warning("Could not load the music. Try Project > Reload Current Project.")
		return
	volume_db = normal_volume + VOLUMES.get(song, 0.0)
	play(from)
	last_song = song


func _exit_tree() -> void:
	if playing:
		resume_at = get_playback_position()
