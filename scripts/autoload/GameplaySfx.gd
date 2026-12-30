extends Node

## Autoload GameplaySfx — SFX gameplay (di luar UI) yang disintesis prosedural
## (assets/sfx/*.wav, hasil tools/generate_sfx.py) plus pitch variation.

const SFX_DIR := "res://assets/sfx/"
const NAMES := [
	"card_play", "card_discard", "card_select",
	"score_tick", "boss_hit", "potion",
	"victory_sting", "defeat_sting", "gold_gain", "narrative_open",
]
const MAX_VOICES := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var volume_db: float = 0.0
var muted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path: String = SFX_DIR + str(n) + ".wav"
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path)
			if s is AudioStreamWAV:
				(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			_streams[str(n)] = s
	for i in MAX_VOICES:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)

func has_sound(sfx_name: String) -> bool:
	return _streams.has(sfx_name)

func play(sfx_name: String, pitch_variation: float = 0.0, volume_offset_db: float = 0.0) -> AudioStreamPlayer:
	if muted:
		return null
	if not _streams.has(sfx_name):
		return null
	var player := _players[_next % _players.size()]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db + volume_offset_db
	player.pitch_scale = 1.0 if pitch_variation <= 0.0 else maxf(randf_range(1.0 - pitch_variation, 1.0 + pitch_variation), 0.01)
	player.play()
	return player
