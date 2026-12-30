class_name SoundPlayer
extends Node
## Plays sounds by id within the limits of the SoundBank. It has its own random
## numbers: sounds never change a match.

## Sounds together, whatever they are.
const MAX_VOICES := 20

var bank: SoundBank
var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			stop_all()
## Added to every sound.
var volume_db: float = 0.0

var _rng := RandomNumberGenerator.new()
var _now: float = 0.0
## Id -> when it started last.
var _last: Dictionary[String, float] = {}
## Id -> when each copy ends.
var _ends: Dictionary[String, Array] = {}
## Sounds to start later: {id, at}.
var _later: Array[Dictionary] = []
var _players: Array[AudioStreamPlayer] = []


func _init(new_bank: SoundBank) -> void:
	bank = new_bank


## `now` is real time in seconds.
func advance(now: float) -> void:
	_now = now
	for item: Dictionary in _later.filter(func(waiting: Dictionary) -> bool: return waiting["at"] <= now):
		_later.erase(item)
		play(item["id"])


func play_later(id: String, seconds: float) -> void:
	_later.append({"id": id, "at": _now + seconds})


## Returns the file that starts, or "" when the sound is off, unknown or over its
## limits. A higher `pitch` is also shorter.
func play(id: String, pitch: float = 1.0) -> String:
	if not enabled or not bank.sounds.has(id):
		return ""
	var sound: Dictionary = bank.sounds[id]
	if _now - _last.get(id, -INF) < sound["gap"]:
		return ""
	var ends: Array = _ends.get_or_add(id, []).filter(func(end: float) -> bool: return end > _now)
	_ends[id] = ends
	if ends.size() >= sound["voices"]:
		return ""
	var file: String = sound["files"][_rng.randi_range(0, sound["files"].size() - 1)]
	var stream: AudioStream = bank.stream(file)
	var player: AudioStreamPlayer = _free_player()
	if stream == null or player == null:
		return ""
	_last[id] = _now
	ends.append(_now + stream.get_length() / pitch)
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	if player.is_inside_tree():
		player.play()
	return file


func stop_all() -> void:
	_later.clear()
	_ends.clear()
	for player: AudioStreamPlayer in _players:
		player.stop()


## For programs that quit right after playing: the audio server frees its sounds
## only while frames go by.
static func let_go(tree: SceneTree) -> void:
	for i: int in 10:
		OS.delay_msec(10)
		await tree.process_frame


func _free_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	if _players.size() >= MAX_VOICES:
		return null
	var player := AudioStreamPlayer.new()
	add_child(player)
	_players.append(player)
	return player
