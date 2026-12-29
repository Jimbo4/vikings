class_name TestCase
extends RefCounted
## Base class for tests. Every method whose name starts with "test_" is run on a
## new instance.

var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


## The shipped content with some values changed, as "file.key.key" -> value.
static func content_with(changes: Dictionary = {}) -> Content:
	var errors: PackedStringArray = []
	var raw: Dictionary = Content.read_raw(Content.DATA_DIR, errors)
	assert(errors.is_empty())
	for path: String in changes:
		assert(Content.set_raw(raw, path, changes[path]), "Wrong path: " + path)
	return Content.build(raw)


static func count_events(events: Array[Dictionary], type: String, filter: Dictionary = {}) -> int:
	return events.filter(func(event: Dictionary) -> bool:
		return event["type"] == type and filter.keys().all(func(key: String) -> bool: return event[key] == filter[key])).size()
