class_name TestCase
extends RefCounted
## Base class for tests. Every method whose name starts with "test_" is run on a
## new instance.

## A level that never changes, so that new values of the real ones break no test.
const TEST_LEVEL := "test"
const LEVEL_DATA: Dictionary = {
	"narrator": "viking_01",
	"entry_waves": [],
	"gold": 15,
	"towers": ["spearman", "catapult", "brazier", "eagle_peak", "archer"],
	"map": [
		"XXX.E.XXX", "XR.....RX", "X..RR...X", "X.XRR.R.X", "X.......X", "XR.XX.R.X",
		"X..RX...X", "X.R....RX", "X.R.RR..X", "X....R..X", "XR.....RX", "XXR.S.RXX",
	],
	"rafts": ["single", "duo", "trio", "bend", "square", "hook", "tee", "zigzag"],
	"difficulties": {},
	"waves": [
		{"bonus": 2, "groups": [{"enemy": "skiff", "count": 4, "interval": 1.6}]},
		{"bonus": 3, "hp_factor": 1.3, "groups": [
			{"enemy": "skiff", "count": 6, "interval": 1.2}, {"enemy": "hel_raven", "count": 3, "interval": 1.5, "delay": 6.0},
		]},
		{"bonus": 0, "hp_factor": 1.6, "groups": [
			{"enemy": "sea_serpent", "count": 1, "interval": 1.0}, {"enemy": "shield_ship", "count": 4, "interval": 3.5, "delay": 4.0},
			{"enemy": "hel_drake", "count": 1, "interval": 1.0, "delay": 8.0}, {"enemy": "hel_raven", "count": 5, "interval": 0.6, "delay": 12.0},
		]},
	],
}
## Change for `content_with`: an elite in every wave, also the first.
const ELITES_ALWAYS: Dictionary = {"rules.elites": {"first_wave": 1, "chance": 1.0, "longest_gap": 0}}

var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


## The shipped content and the test level, with some values changed, as
## "file.key.key" -> value.
static func content_with(changes: Dictionary = {}) -> Content:
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	assert(errors.is_empty())
	raw["levels"][TEST_LEVEL] = LEVEL_DATA.duplicate(true)
	for path: String in changes:
		assert(Content.set_raw(raw, path, changes[path]), "Wrong path: " + path)
	return Content.build(raw)


static func count_events(events: Array[Dictionary], type: String, filter: Dictionary = {}) -> int:
	return events.filter(func(event: Dictionary) -> bool:
		return event["type"] == type and filter.keys().all(func(key: String) -> bool: return event[key] == filter[key])).size()
