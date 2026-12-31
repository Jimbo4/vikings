class_name Progress
extends RefCounted
## What the player has achieved: rubies and, for every level and difficulty, the
## marks that can be paid only once.

const WON := "won"
const MARKS: Array[String] = [WON]
## What every match pays for, won or lost, in the order to show it (D-067): a ruby for so
## many vikings left, waves completed and coins saved. The rules say how many, and the most
## that a reason can give: saving must not be worth more than building (D-073).
const VIKINGS := "vikings"
const WAVES := "waves"
const COINS := "coins"
const SHARES: Array[String] = [VIKINGS, WAVES, COINS]

const MAX_RUBIES := 1000000
const MAX_PRIZE := 100
## What the first victories paid before the file remembered it.
const OLD_PRIZES: Dictionary[String, int] = {Difficulty.EASY: 4, Difficulty.MEDIUM: 7, Difficulty.HARD: 11}

var rubies: int = 0
## Level id -> difficulty -> marks.
var _marks: Dictionary = {}
## Level id -> difficulty -> rubies received for the first victory.
var _paid: Dictionary = {}


## Unknown or wrong values are left out: the file is not trusted.
static func from_data(data: Variant) -> Progress:
	var progress := Progress.new()
	if not data is Dictionary:
		return progress
	var saved_rubies: Variant = data.get("rubies")
	if (saved_rubies is float or saved_rubies is int) and is_finite(saved_rubies):
		progress.rubies = _within(saved_rubies, MAX_RUBIES)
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
			if progress.has(level, difficulty, WON):
				progress._remember_prize(level, difficulty, _read_prize(data.get("paid"), level, difficulty))
	return progress


static func _read_prize(paid: Variant, level: String, difficulty: String) -> int:
	if paid is Dictionary and paid.get(level) is Dictionary:
		var prize: Variant = paid[level].get(difficulty)
		if (prize is float or prize is int) and is_finite(prize):
			return _within(prize, MAX_PRIZE)
	return OLD_PRIZES[difficulty]


## The limit comes before the conversion: a number too large for an int becomes the
## largest one on ARM and the smallest one on x86.
static func _within(value: float, maximum: int) -> int:
	return int(clampf(value, 0.0, maximum))


func to_data() -> Dictionary:
	return {"rubies": rubies, "levels": _marks, "paid": _paid}


## No level yet, at any difficulty.
func has_never_won() -> bool:
	return not _marks.values().any(func(difficulties: Dictionary) -> bool:
		return difficulties.values().any(func(marks: Array) -> bool: return marks.has(WON)))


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


## The difficulty to try next: the first still to win. Empty when there is none.
func suggested(content: Content, level: String) -> String:
	for difficulty: String in Difficulty.ALL:
		if is_open(content, level, difficulty) and not has(level, difficulty, WON):
			return difficulty
	return ""


## When first victories are worth more than before, who already has them receives the
## difference, only once. Returns the rubies received.
func settle(content: Content) -> int:
	var raise: int = 0
	for level: String in content.levels:
		for difficulty: String in Difficulty.ALL:
			if has(level, difficulty, WON):
				var prize: int = content.rules["rubies"]["first_victory"][difficulty]
				var missing: int = maxi(prize - _paid[level][difficulty], 0)
				raise += missing
				_remember_prize(level, difficulty, _paid[level][difficulty] + missing)
	rubies = mini(rubies + raise, MAX_RUBIES)
	return raise


## Records a finished match and pays for it. Returns the awards, in the order to show
## them: {"reason", "rubies"}, and for the shares also "count" and "of", 0 for the coins.
func finish(simulation: Simulation) -> Array[Dictionary]:
	var s: SimState = simulation.state
	var rules: Dictionary = s.content.rules["rubies"]
	var counts: Dictionary[String, Vector2i] = {
		VIKINGS: Vector2i(s.vikings.size(), s.content.vikings.size()),
		# The one that brings the defeat is not completed.
		WAVES: Vector2i(s.waves_started if simulation.is_won() else maxi(s.waves_started - 1, 0), s.level["waves"].size()),
		COINS: Vector2i(maxi(s.gold - s.resold, 0), 0),
	}
	var awards: Array[Dictionary] = []
	for reason: String in SHARES:
		var rule: Dictionary = rules["shares"][reason]
		@warning_ignore("integer_division")
		var share: int = counts[reason].x / int(rule["one_every"])
		if rule["at_most"] > 0:
			share = mini(share, rule["at_most"])
		awards.append({"reason": reason, "rubies": share, "count": counts[reason].x, "of": counts[reason].y})
	if simulation.is_won() and _add(s.level_id, s.difficulty, WON):
		var prize: int = rules["first_victory"][s.difficulty]
		_remember_prize(s.level_id, s.difficulty, prize)
		awards.append({"reason": WON, "rubies": prize})
	rubies = mini(rubies + total(awards), MAX_RUBIES)
	return awards


static func total(awards: Array[Dictionary]) -> int:
	return awards.reduce(func(sum: int, award: Dictionary) -> int: return sum + award["rubies"], 0)


func _remember_prize(level: String, difficulty: String, prize: int) -> void:
	_paid.get_or_add(level, {})[difficulty] = prize


## False when the mark was already there.
func _add(level: String, difficulty: String, mark: String) -> bool:
	if has(level, difficulty, mark):
		return false
	_marks.get_or_add(level, {}).get_or_add(difficulty, []).append(mark)
	return true
