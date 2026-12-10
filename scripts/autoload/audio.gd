extends Node

## Central audio autoload: pooled SFX playback + a looping stage music track.
##
## All sounds are procedurally generated WAVs (see tools/generate_audio.py).
## Usage from anywhere:  Audio.play("explosion")  /  Audio.play_music()
## Press M to toggle mute.

const AUDIO_DIR := "res://assets/audio/"
const POOL_SIZE := 14

## name -> { file, db (base volume), pitch (random pitch spread), voices }
const SFX := {
	"shoot_smg": {"file": "shoot_smg.wav", "db": -9.0, "pitch": 0.05},
	"shoot_rifle": {"file": "shoot_rifle.wav", "db": -5.0, "pitch": 0.03},
	"shoot_mg": {"file": "shoot_mg.wav", "db": -10.0, "pitch": 0.07},
	"jump": {"file": "jump.wav", "db": -10.0, "pitch": 0.04},
	"hurt": {"file": "hurt.wav", "db": -3.0, "pitch": 0.03},
	"explosion": {"file": "explosion.wav", "db": -2.0, "pitch": 0.08},
	"enemy_die": {"file": "enemy_die.wav", "db": -6.0, "pitch": 0.10},
	"pickup": {"file": "pickup.wav", "db": -4.0, "pitch": 0.0},
	"boss_roar": {"file": "boss_roar.wav", "db": -2.0, "pitch": 0.0},
	"victory": {"file": "victory.wav", "db": -3.0, "pitch": 0.0},
	"gameover": {"file": "gameover.wav", "db": -3.0, "pitch": 0.0},
}

const MUSIC := {
	"stage": "music_stage.wav",
}

var music_volume_db: float = -13.0
var sfx_muted: bool = false

var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_next: int = 0
var _music_player: AudioStreamPlayer
var _music_track: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	for sfx_name in SFX:
		var path: String = AUDIO_DIR + SFX[sfx_name]["file"]
		if ResourceLoader.exists(path):
			_streams[sfx_name] = load(path)
		else:
			push_warning("Audio: missing SFX %s" % path)

	for track in MUSIC:
		var path: String = AUDIO_DIR + MUSIC[track]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			_enable_loop(stream)
			_music_streams[track] = stream
		else:
			push_warning("Audio: missing music %s" % path)

	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_pool.append(player)

	_music_player = AudioStreamPlayer.new()
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player.volume_db = music_volume_db
	add_child(_music_player)


func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute"):
		sfx_muted = not sfx_muted
		AudioServer.set_bus_mute(0, sfx_muted)


func play(sfx_name: String, db_offset: float = 0.0) -> void:
	var stream: AudioStream = _streams.get(sfx_name)
	if stream == null:
		return
	var cfg: Dictionary = SFX[sfx_name]
	var player := _next_player()
	player.stream = stream
	player.volume_db = cfg["db"] + db_offset
	var spread: float = cfg["pitch"]
	player.pitch_scale = 1.0 + randf_range(-spread, spread)
	player.play()


func _next_player() -> AudioStreamPlayer:
	for i in POOL_SIZE:
		var idx := (_pool_next + i) % POOL_SIZE
		if not _pool[idx].playing:
			_pool_next = (idx + 1) % POOL_SIZE
			return _pool[idx]
	# All voices busy: steal the next one.
	var stolen := _pool[_pool_next]
	_pool_next = (_pool_next + 1) % POOL_SIZE
	return stolen


func play_music(track: String = "stage") -> void:
	# The headless dummy audio driver never mixes, so a playback left running at
	# quit is reported as leaked. Streams are still loaded/validated above.
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = _music_streams.get(track)
	if stream == null or _music_track == track and _music_player.playing:
		return
	_music_track = track
	_music_player.stream = stream
	_music_player.volume_db = music_volume_db
	_music_player.play()


func _exit_tree() -> void:
	# Release streams before shutdown so the audio thread doesn't outlive them.
	for player in _pool:
		player.stop()
		player.stream = null
	if _music_player:
		_music_player.stop()
		_music_player.stream = null
	_streams.clear()
	_music_streams.clear()


func stop_music(fade: bool = false) -> void:
	_music_track = ""
	if fade:
		var tween := create_tween()
		tween.tween_property(_music_player, "volume_db", -40.0, 0.35)
		tween.tween_callback(_music_player.stop)
	else:
		_music_player.stop()
