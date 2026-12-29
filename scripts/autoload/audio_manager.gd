extends Node
## Audio autoload skeleton.
## Procedural AudioStreamGenerator tones will be populated in P12.

const KNOWN_EVENTS: Array[String] = [
	"step", "shake", "pop", "pickup", "till", "water", "chop", "rock_hit",
	"net_swing", "catch", "cast", "bite", "door", "elevator", "wing_flap",
	"wind_whoosh", "coin", "ui_open", "ui_click", "task_done",
]

var muted: bool = false


func play(event_name: String) -> void:
	if muted:
		return
	if Config.DEBUG and not KNOWN_EVENTS.has(event_name):
		push_warning("AudioManager: unknown sound event '%s'" % event_name)
	# Procedural tone playback implemented in P12.
	# TODO(HOOK): layered ambient sea/wind soundscapes, bird vocal chirps, per-season/per-hour music.
