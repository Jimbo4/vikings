class_name RealTime
extends RefCounted
## The data are in seconds of the match, which last longer than those of a clock (see
## "pace" in the rules). Every number shown to the player goes through here, at normal
## speed.

const SECONDS: Array[String] = ["cooldown", "duration", "bleed_duration", "slow_duration", "interval", "up", "down"]
const EACH_SECOND: Array[String] = ["speed", "dps", "burn_dps"]


## `field` is the name of the value in the data: those that are not times stay the same.
static func of(content: Content, field: String, value: float) -> float:
	if field in SECONDS:
		return value / content.rules["pace"]
	return value * content.rules["pace"] if field in EACH_SECOND else value
