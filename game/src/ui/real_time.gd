class_name RealTime
extends RefCounted
## The data are in seconds of the match, which last longer than those of a clock (see
## "pace" in the rules). Every number shown to the player goes through here, at normal
## speed.

const SECONDS: Array[String] = ["cooldown", "duration", "burn_duration", "bleed_duration", "slow_duration", "interval", "up", "down"]
const EACH_SECOND: Array[String] = ["speed", "dps", "burn_dps", "damage_ratio", "bleed_ratio"]
## Shares of the damage of a hit, or of another value.
const SHARES: Array[String] = ["damage_ratio", "bleed_ratio", "damage_factor", "armor_factor", "slow", "reach", "haste", "share", "toll", "per_cell"]


## `field` is the name of the value in the data: those that are not times stay the same.
static func of(content: Content, field: String, value: float) -> float:
	if field in SECONDS:
		return value / content.rules["pace"]
	return value * content.rules["pace"] if field in EACH_SECOND else value


## As the player reads it.
static func text(content: Content, field: String, value: float) -> String:
	var real: float = of(content, field, value)
	return "%d%%" % roundi(real * 100.0) if field in SHARES else UiKit.number(real)


## Puts the numbers of `data` into the blanks of a sentence.
static func fill(sentence: String, data: Dictionary, content: Content) -> String:
	var values: Dictionary = {}
	for field: String in data:
		if data[field] is float or data[field] is int:
			values[field] = text(content, field, data[field])
	if data.has("armor_factor"):
		# The text tells what is left out.
		values["armor_factor"] = "%d%%" % roundi((1.0 - data["armor_factor"]) * 100.0)
		values["damage_factor"] = "%d%%" % roundi((data["damage_factor"] - 1.0) * 100.0)
	return sentence.format(values)
