class_name RealTime
extends RefCounted
## The data are in seconds of the match, which last longer than those of a clock (see
## "pace" in the rules). Every number shown to the player goes through here, at normal
## speed.

const SECONDS: Array[String] = ["cooldown", "duration", "burn_duration", "bleed_duration", "slow_duration", "interval", "up", "down", "spout", "pose", "aim", "stun", "gnaws", "first", "awake_seconds"]
const EACH_SECOND: Array[String] = ["speed", "dps", "burn_dps", "damage_ratio", "bleed_ratio"]
## Shares of the damage of a hit, or of another value.
const SHARES: Array[String] = ["damage_ratio", "bleed_ratio", "damage_factor", "slow", "reach", "haste", "charge", "share", "toll", "per_cell"]


## `field` is the name of the value in the data: those that are not times stay the same.
static func of(content: Content, field: String, value: float) -> float:
	if field in SECONDS:
		return value / content.rules["pace"]
	return value * content.rules["pace"] if field in EACH_SECOND else value


## As the player reads it.
static func text(content: Content, field: String, value: float) -> String:
	var real: float = of(content, field, value)
	return "%d%%" % roundi(real * 100.0) if field in SHARES else UiKit.number(real)


## The range of a tower, which can be everywhere.
static func reach(value: float) -> String:
	return TranslationServer.translate("ui.everywhere") if is_inf(value) else UiKit.number(snappedf(value, 0.1))


## What `count` fusions add to the damage of their tower.
static func fusion_damage(content: Content, count: int = 1) -> String:
	return fill(TranslationServer.translate("ui.fusion_damage"), {"share": content.rules["fusion_damage"] * count}, content)


## Puts the numbers of `data` into the blanks of a sentence.
static func fill(sentence: String, data: Dictionary, content: Content) -> String:
	var values: Dictionary = {}
	for field: String in data:
		if data[field] is float or data[field] is int:
			values[field] = text(content, field, data[field])
	if data.get("damage_factor", 0.0) > 1.0:
		# The text tells what is added.
		values["damage_factor"] = "%d%%" % roundi((data["damage_factor"] - 1.0) * 100.0)
	return sentence.format(values)
