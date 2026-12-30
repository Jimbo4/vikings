class_name MusicPlayer
extends Node
## One track at a time, always in a loop. The tracks have the same length, tempo and
## chords: a change waits for the end of the bar and goes on from the same point, with a
## short fade. It never sounds before `is_allowed`: browsers want a touch first.

const FOLDER := "res://assets/audio"
## Seconds of the fade towards a track; the others are quick.
const FADES: Dictionary[String, float] = {"menu": 0.5, "preparation": 0.5}
const QUICK_FADE := 0.15
## What a pause takes away, and how fast.
const DUCKED_DB := -8.0
const DUCK_SPEED := 40.0

## Id -> file, and seconds of a bar.
var tracks: Dictionary = {}
var bar: float = 1.0
var errors: PackedStringArray = []
var is_allowed := false
## The game is in the background: everything waits where it is.
var is_away := false:
	set(value):
		is_away = value
		for deck: AudioStreamPlayer in _decks:
			deck.stream_paused = value
## What should be heard, and whether from behind a pause.
var wanted: String = ""
var is_ducked := false
## Loudness chosen by the player, 0 for none (see Settings).
var level: int = Settings.LOUDEST
## What is heard, "" for nothing.
var playing: String = ""

var _decks: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
## Share of each deck, from 0 to 1. The second one is on its way out.
var _shares: Array[float] = [0.0, 0.0]
var _duck: float = 0.0
var _bar_now: int = 0
var _fade: float = QUICK_FADE


func _init() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "/music/music.json"))
	var data: Variant = DataSchema.check(raw, DataSchema.object({
		"bar": DataSchema.num(0.1, 10.0),
		"bars": DataSchema.integer(1, 1000),
		"tracks": DataSchema.table(DataSchema.text()),
	}), "music", errors)
	if errors.is_empty():
		bar = data["bar"]
		for id: String in data["tracks"]:
			var path: String = "%s/music/%s" % [FOLDER, data["tracks"][id].get_file()]
			if ResourceLoader.exists(path):
				tracks[id] = path
			else:
				errors.append("music.tracks.%s: missing file %s" % [id, path])
	for deck: AudioStreamPlayer in _decks:
		add_child(deck)


func advance(delta: float) -> void:
	if not is_allowed or is_away:
		return
	if level == 0 or not tracks.has(wanted):
		_stop()
		return
	if playing == "":
		_start(wanted, 0.0)
		_shares = [1.0, 0.0]
	var at: float = _position()
	var bar_before: int = _bar_now
	_bar_now = int(at / bar)
	if wanted != playing and _bar_now != bar_before and _shares[1] == 0.0:
		_decks.reverse()
		_shares.reverse()
		_start(wanted, at)
	_shares[0] = move_toward(_shares[0], 1.0, delta / _fade)
	_shares[1] = move_toward(_shares[1], 0.0, delta / _fade)
	if _shares[1] == 0.0 and _decks[1].playing:
		_decks[1].stop()
	_duck = move_toward(_duck, DUCKED_DB if is_ducked else 0.0, delta * DUCK_SPEED)
	for i: int in _decks.size():
		_decks[i].volume_db = linear_to_db(maxf(_shares[i], 0.001)) + _duck + Settings.LOUDNESS[level]


## Seconds from the start of the loop.
func _position() -> float:
	return _decks[0].get_playback_position()


func _start(track: String, at: float) -> void:
	playing = track
	_bar_now = int(at / bar)
	_fade = FADES.get(track, QUICK_FADE)
	_decks[0].stream = load(tracks[track])
	_decks[0].volume_db = linear_to_db(0.001)
	if is_inside_tree():
		_decks[0].play(at)


func _stop() -> void:
	playing = ""
	_shares = [0.0, 0.0]
	for deck: AudioStreamPlayer in _decks:
		deck.stop()
