class_name Progress
extends RefCounted
## What the player has achieved: rubies and, for every level and difficulty, the
## marks that can be paid only once.

const WON := "won"
## Victory without losing a viking.
const FEAT := "feat"
## Defeat after half of the level, a small push for who is stuck.
const DEFEAT := "defeat"
const MARKS: Array[String] = [WON, FEAT, DEFEAT]
## Reason of an award that leaves no mark: a level already won.
const AGAIN := "again"

const MAX_RUBIES := 1000000

var rubies: int = 0
## Level id -> difficulty -> marks.
var _marks: Dictionary = {}


## Unknown or wrong values are left out: the file is not trusted.
static func from_data(data: Variant) -> Progress:
	var progress := Progress.new()
	if not data is Dictionary:
		return progress
	var saved_rubies: Variant = data.get("rubies")
	if (saved_rubies is float or saved_rubies is int) and is_finite(saved_rubies):
		progress.rubies = clampi(int(saved_rubies), 0, MAX_RUBIES)
	var levels: Variant = data.get("levels")
	if not levels is Dictionary:
		return progress
	for level: Variant in levels:
		if not level is String or not level.is_valid_ascii_identifier() or not levels[level] is Dictionary:
			continue
		for difficulty: String in Difficulty.ALL:
			var marks: Variant = levels[level].get(difficulty)
			for mark: String in MARKS:
				if marks is Array and marks.has(mark):
					progress._add(level, difficulty, mark)
	return progress


func to_data() -> Dictionary:
	return {"rubies": rubies, "levels": _marks}


func has(level: String, difficulty: String, mark: String) -> bool:
	return _marks.get(level, {}).get(difficulty, []).has(mark)


## A level opens when the one before it on the voyage is won, a difficulty when the
## gentler one is.
func is_open(content: Content, level: String, difficulty: String = Difficulty.EASY) -> bool:
	if not content.levels.has(level):
		return false
	var place: int = content.voyage.find(level)
	if place > 0 and not has(content.voyage[place - 1], Difficulty.EASY, WON):
		return false
	var index: int = Difficulty.ALL.find(difficulty)
	return index == 0 or has(level, Difficulty.ALL[index - 1], WON)


## The difficulty to try next: the first still to win, then the first without the
## feat. Empty when there is nothing left to earn.
func suggested(content: Content, level: String) -> String:
	for mark: String in [WON, FEAT]:
		for difficulty: String in Difficulty.ALL:
			if is_open(content, level, difficulty) and not has(level, difficulty, mark):
				return difficulty
	return ""


## Records a finished match and pays for it. Returns the awards, in the order to show
## them: {"reason", "rubies"}.
func finish(simulation: Simulation) -> Array[Dictionary]:
	var s: SimState = simulation.state
	var prizes: Dictionary = s.content.rules["rubies"]
	var awards: Array[Dictionary] = []
	if simulation.is_won():
		var is_first: bool = _add(s.level_id, s.difficulty, WON)
		awards.append({"reason": WON if is_first else AGAIN, "rubies": prizes[s.difficulty][WON if is_first else AGAIN]})
		if s.vikings.size() == s.content.vikings.size() and _add(s.level_id, s.difficulty, FEAT):
			awards.append({"reason": FEAT, "rubies": prizes[s.difficulty][FEAT]})
	elif s.waves_started > prizes["defeat_after_wave"] and _add(s.level_id, s.difficulty, DEFEAT):
		awards.append({"reason": DEFEAT, "rubies": prizes["defeat"]})
	for award: Dictionary in awards:
		rubies = mini(rubies + award["rubies"], MAX_RUBIES)
	return awards


## False when the mark was already there.
func _add(level: String, difficulty: String, mark: String) -> bool:
	if has(level, difficulty, mark):
		return false
	_marks.get_or_add(level, {}).get_or_add(difficulty, []).append(mark)
	return true
