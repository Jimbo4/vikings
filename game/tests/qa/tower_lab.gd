extends SceneTree
## Which tower answers which class of enemies (G-23). Every tower type alone, with
## the same gold and no runes, meets one wave of a single class on level 1. Its
## strength is the health factor of the enemies at which it stops half of them.
##
##   godot --headless --path game --script res://tests/qa/tower_lab.gd -- [GOLD ...]
##
## The QA bot places and upgrades the towers; without rafts, so the places are the same.

const StyleBot := preload("res://tests/qa/style_bot.gd")
const LEVEL := "fjord_01"
const WAVES: Dictionary = {
	"skiff": {"count": 8, "interval": 1.4}, "eel": {"count": 6, "interval": 1.6}, "shield_ship": {"count": 4, "interval": 2.6}, "sea_serpent": {"count": 3, "interval": 8.0},
	"hel_drake": {"count": 3, "interval": 6.0}, "hel_raven": {"count": 8, "interval": 1.0},
}
const STRONGEST := 32.0
const Together := preload("res://tests/qa/together.gd")
const HALVINGS := 8
const LIMIT := 5 * 60 * SimState.TICK_RATE

var _raw: Dictionary
var _rows: Array[Dictionary] = []


func _initialize() -> void:
	var errors: PackedStringArray = []
	_raw = Content.read_raw(Content.DATA_DIR, errors)
	var budgets: Array = Array(OS.get_cmdline_user_args()).map(func(text: String) -> int: return int(text))
	var towers: Array = _raw["towers"].keys().filter(func(type: String) -> bool: return _raw["towers"][type].has("attack"))
	for gold: int in budgets if not budgets.is_empty() else [30, 70]:
		for enemy: String in WAVES:
			for tower: String in towers:
				_rows.append({"gold": gold, "enemy": enemy, "tower": tower})
	# Every tower once.
	Together.run(_measure, _rows.size(), Array(range(towers.size()), TYPE_INT, "", null))
	for i: int in _rows.size():
		if i % towers.size() == 0:
			print("\n%d gold, %s" % [_rows[i]["gold"], _rows[i]["enemy"]])
		print("  %-11s %5.2f  %s" % [_rows[i]["tower"], _rows[i]["strength"], _rows[i]["built"]])
	quit()


func _measure(index: int) -> void:
	var row: Dictionary = _rows[index]
	var low: float = 0.0
	var high: float = STRONGEST
	for i: int in HALVINGS:
		var middle: float = (low + high) / 2.0
		if _stops_half(row, middle):
			low = middle
		else:
			high = middle
	row["strength"] = low


func _stops_half(row: Dictionary, hp_factor: float) -> bool:
	var raw: Dictionary = _raw.duplicate(true)
	var group: Dictionary = WAVES[row["enemy"]].merged({"enemy": row["enemy"]})
	raw["levels"][LEVEL].merge({
		"gold": row["gold"], "difficulties": {},
		"waves": [{"bonus": 0, "hp_factor": hp_factor, "groups": [group]}],
	}, true)
	raw["enemies"][row["enemy"]]["gold"] = 0
	var content: Content = Content.build(raw)
	assert(content.is_valid(), "\n".join(content.errors))
	var game := Simulation.new(content, LEVEL, 1)
	# Not in the data: a level cannot give the towers of Yggdrasil.
	game.state.hand.assign([row["tower"]])
	game.state.unlocked.assign([row["tower"]])
	var bot: Bot = StyleBot.new()
	bot.arguments = {"weights": {row["tower"]: 1}, "rafts": "none", "use_runes": false}
	bot.start(game)
	var kills: int = 0
	while not game.is_over() and game.state.tick < LIMIT:
		bot.act(game)
		game.step(10)
		kills += game.take_events().filter(func(event: Dictionary) -> bool:
			return event["type"] == "enemy_killed" and event.get("enemy_type") == row["enemy"]).size()
	row["built"] = " ".join(game.state.towers.map(func(tower: Tower) -> String: return str(tower.grade)))
	return kills * 2 >= group["count"]
