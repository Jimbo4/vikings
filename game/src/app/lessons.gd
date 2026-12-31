class_name Lessons
extends RefCounted
## What the tutorial remembers between sessions: the gestures that the player already
## knows, whoever taught them, and whether the first match is behind.

const TOWER := "tower"
const WAVE := "wave"
const RAFT := "raft"
const RUNE := "rune"
const FUSION := "fusion"
const ALL: Array[String] = [TOWER, WAVE, RAFT, RUNE, FUSION]

## The player wants to see everything again, in any match, until one ends.
var is_asked := false

var _learned: Dictionary[String, bool] = {}
## The first match has been played to the end.
var _is_over := false


## Unknown or wrong values are left out: the file is not trusted.
static func from_data(data: Variant) -> Lessons:
	var lessons := Lessons.new()
	if not data is Dictionary:
		return lessons
	if data.get("learned") is Array:
		for gesture: String in ALL:
			if data["learned"].has(gesture):
				lessons._learned[gesture] = true
	lessons._is_over = is_same(data.get("over"), true)
	lessons.is_asked = is_same(data.get("asked"), true)
	return lessons


func to_data() -> Dictionary:
	return {"learned": _learned.keys(), "over": _is_over, "asked": is_asked}


func knows(gesture: String) -> bool:
	return _learned.has(gesture)


## Only who has never won learns, in the first level at the gentlest difficulty.
func is_first_match(content: Content, progress: Progress, level: String, difficulty: String) -> bool:
	return not _is_over and level == content.voyage[0] and difficulty == Difficulty.EASY and progress.has_never_won()


func is_on(simulation: Simulation) -> bool:
	return is_asked or simulation.state.tutorial and not _is_over


## Everything from the beginning.
func ask() -> void:
	_learned.clear()
	is_asked = true


## Also what the player finds out alone. True when it is something new.
func learn(event: Dictionary, simulation: Simulation) -> bool:
	var count: int = _learned.size()
	match event["type"]:
		"tower_built":
			_learned[TOWER] = true
		"wave_started":
			_learned[WAVE] = true
		"raft_placed":
			_learned[RAFT] = true
		"rune_inscribed":
			_learned[RUNE] = true
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"] and not ShotProfile.bindrunes_of(simulation.state.content, tower.runes).is_empty():
					_learned[FUSION] = true
	return _learned.size() > count


func finish(simulation: Simulation) -> void:
	if is_on(simulation):
		_is_over = true
		is_asked = false
