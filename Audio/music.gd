extends AudioStreamPlayer
## Loops the level music.

@export_file("*.wav", "*.ogg", "*.mp3") var song: String = "res://Audio/Music/boss_battle_#2.wav"

## Kept across restarts so the song doesn't start over.
static var resume_at: float = 0.0


func _ready() -> void:
	stream = load(song)
	if stream == null:
		push_warning("Could not load the music. Try Project > Reload Current Project.")
		return
	finished.connect(play)
	play(resume_at)


func _exit_tree() -> void:
	if playing:
		resume_at = get_playback_position()
