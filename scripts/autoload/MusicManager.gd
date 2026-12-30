extends Node

## Autoload MusicManager — BGM lintas scene dengan crossfade + loop seamless.
## Track disimpan di res://assets/music/<name>.wav (hasil tools/generate_music.py).

const MUSIC_DIR := "res://assets/music/"
const TRACKS := [
	"menu", "act1", "tutorial", "hub", "training",
	"combat", "boss", "act3", "act0", "ending_jester",
	"ending_joker", "infinity",
]

var _player_a: AudioStreamPlayer
var _player_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _old: AudioStreamPlayer
var _current_track: String = ""
var _fade_tween: Tween
var _old_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player_a = _make_player()
	_player_b = _make_player()
	_active = _player_a
	_old = _player_b

func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Master"
	p.volume_db = -80.0
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	return p

func track_path(track_name: String) -> String:
	return MUSIC_DIR + track_name + ".wav"

func has_track(track_name: String) -> bool:
	return ResourceLoader.exists(track_path(track_name))

func get_current_track() -> String:
	return _current_track

func _load_stream(track_name: String) -> AudioStream:
	var path := track_path(track_name)
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return stream

## Putar track BGM. Tidak restart jika track yang sama masih berputar.
func play_track(track_name: String, fade: float = 0.8) -> void:
	if track_name == _current_track and _active != null and _active.playing:
		return
	var stream := _load_stream(track_name)
	if stream == null:
		return
	_current_track = track_name
	var prev := _active
	var next := _old
	_old = prev
	_active = next
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _old_tween != null and _old_tween.is_valid():
		_old_tween.kill()
	next.stream = stream
	next.volume_db = -40.0 if fade > 0.0 else -6.0
	next.play()
	if fade <= 0.0:
		prev.stop()
		prev.volume_db = -80.0
		return
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(next, "volume_db", -6.0, fade)
	if prev.playing:
		_old_tween = create_tween()
		_old_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_old_tween.tween_property(prev, "volume_db", -80.0, fade)
		_old_tween.tween_callback(func():
			if prev != _active:
				prev.stop())

## Hentikan BGM dengan fade-out.
func stop(fade: float = 0.6) -> void:
	if _current_track == "":
		return
	_current_track = ""
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _active != null and _active.playing:
		if fade <= 0.0:
			_active.stop()
			_active.volume_db = -80.0
		else:
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_active, "volume_db", -80.0, fade)
			var target := _active
			tw.tween_callback(func():
				if target != null and target != _active or _current_track == "":
					target.stop())
