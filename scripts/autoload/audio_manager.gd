extends Node
## Procedural audio synthesizer using AudioStreamGenerator (zero external audio files, Section 18).
## Generates distinct short retro tones for all 20 gameplay & UI events.

const MIX_RATE: float = 22050.0
const POOL_SIZE: int = 4

# event_name -> {f0, f1, dur, vol, wave}  wave: "sine" | "tri" | "square" | "noise"
const EVENT_SPECS: Dictionary = {
	"step": {"f0": 170.0, "f1": 120.0, "dur": 0.045, "vol": 0.12, "wave": "noise"},
	"shake": {"f0": 260.0, "f1": 180.0, "dur": 0.14, "vol": 0.2, "wave": "noise"},
	"pop": {"f0": 420.0, "f1": 740.0, "dur": 0.08, "vol": 0.22, "wave": "sine"},
	"pickup": {"f0": 560.0, "f1": 880.0, "dur": 0.1, "vol": 0.22, "wave": "tri"},
	"till": {"f0": 180.0, "f1": 95.0, "dur": 0.11, "vol": 0.25, "wave": "noise"},
	"water": {"f0": 620.0, "f1": 340.0, "dur": 0.14, "vol": 0.18, "wave": "noise"},
	"chop": {"f0": 210.0, "f1": 105.0, "dur": 0.11, "vol": 0.28, "wave": "square"},
	"rock_hit": {"f0": 520.0, "f1": 240.0, "dur": 0.09, "vol": 0.25, "wave": "square"},
	"net_swing": {"f0": 480.0, "f1": 240.0, "dur": 0.12, "vol": 0.18, "wave": "noise"},
	"catch": {"f0": 523.0, "f1": 1046.0, "dur": 0.22, "vol": 0.26, "wave": "tri"},
	"cast": {"f0": 320.0, "f1": 580.0, "dur": 0.13, "vol": 0.2, "wave": "sine"},
	"bite": {"f0": 880.0, "f1": 1175.0, "dur": 0.14, "vol": 0.28, "wave": "square"},
	"door": {"f0": 280.0, "f1": 190.0, "dur": 0.14, "vol": 0.22, "wave": "tri"},
	"elevator": {"f0": 523.0, "f1": 659.0, "dur": 0.25, "vol": 0.22, "wave": "sine"},
	"wing_flap": {"f0": 240.0, "f1": 150.0, "dur": 0.09, "vol": 0.14, "wave": "noise"},
	"wind_whoosh": {"f0": 320.0, "f1": 220.0, "dur": 0.3, "vol": 0.14, "wave": "noise"},
	"coin": {"f0": 988.0, "f1": 1318.0, "dur": 0.16, "vol": 0.24, "wave": "square"},
	"ui_open": {"f0": 440.0, "f1": 620.0, "dur": 0.08, "vol": 0.18, "wave": "tri"},
	"ui_click": {"f0": 680.0, "f1": 520.0, "dur": 0.045, "vol": 0.16, "wave": "tri"},
	"task_done": {"f0": 523.0, "f1": 1046.0, "dur": 0.28, "vol": 0.25, "wave": "tri"},
}

var muted: bool = false
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _headless: bool = false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	for _i: int in range(POOL_SIZE):
		var asp := AudioStreamPlayer.new()
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = MIX_RATE
		gen.buffer_length = 0.35
		asp.stream = gen
		add_child(asp)
		_players.append(asp)


func play(event_name: String) -> void:
	if muted or _headless:
		return
	if not EVENT_SPECS.has(event_name):
		if Config.DEBUG:
			push_warning("AudioManager: unknown sound event '%s'" % event_name)
		return
	if _players.is_empty():
		return

	var spec: Dictionary = EVENT_SPECS[event_name] as Dictionary
	var asp: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	asp.stop()
	asp.play()
	var pb: AudioStreamGeneratorPlayback = asp.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return

	var f0: float = float(spec["f0"])
	var f1: float = float(spec["f1"])
	var dur: float = float(spec["dur"])
	var vol: float = float(spec["vol"])
	var wave: String = String(spec["wave"])

	var frame_count: int = mini(int(dur * MIX_RATE), pb.get_frames_available())
	var phase: float = 0.0
	for i: int in range(frame_count):
		var t: float = float(i) / maxf(1.0, float(frame_count))
		var freq: float = lerpf(f0, f1, t)
		var env: float = (1.0 - t) * minf(1.0, t * 18.0)
		phase += (TAU * freq) / float(MIX_RATE)
		var sample: float = 0.0
		match wave:
			"sine":
				sample = sin(phase)
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"tri":
				sample = 2.0 * absf(2.0 * (phase / TAU - floor(phase / TAU + 0.5))) - 1.0
			_:
				sample = randf_range(-1.0, 1.0) * 0.65 + sin(phase) * 0.35
		var v: float = sample * env * vol
		pb.push_frame(Vector2(v, v))


# TODO(HOOK): layered ambient sea/wind soundscapes, bird vocal chirps, per-season/per-hour music.
