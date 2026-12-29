class_name Boons
extends RefCounted
## Effects of the lit nodes of Yggdrasil, ready for the rules of the match. Without
## nodes nothing changes.

var gold: int = 0
## Coins off the first tower of the match.
var first_tower: int = 0
var full_refund := false
## Multiplies the range of the towers.
var reach: float = 1.0
var clan: String = ""
var clan_extra: int = 0
## Runes on offer beyond two, and how many times the offer can be changed.
var offer_extra: int = 0
var rerolls: int = 0
## Rune to inscribe before the first wave.
var first_rune: String = ""
var raft_hand: int = 0
## Share of its price that a raft gives back; 0 when it cannot be removed.
var raft_refund: float = 0.0
## Data of the node "farewell", empty without it.
var farewell: Dictionary = {}
var zone_time: float = 1.0


static func of(content: Content, loadout: Loadout) -> Boons:
	var boons := Boons.new()
	for id: String in content.yggdrasil:
		var grade: int = loadout.grade(content, id)
		if grade > 0:
			boons._add(content, loadout, content.yggdrasil[id], grade)
	return boons


func _add(content: Content, loadout: Loadout, node: Dictionary, grade: int) -> void:
	match node["effect"]:
		"gold":
			gold += node["amount"] * grade
		"first_tower":
			first_tower += node["discount"]
		"full_refund":
			full_refund = true
		"reach":
			reach += node["share"] * grade
		"clan":
			clan = _pick(loadout.clan, loadout.owned(content, "tower"))
			clan_extra = node["amount"]
		"offer":
			offer_extra += node["amount"]
		"reroll":
			rerolls += node["amount"]
		"start_rune":
			first_rune = _pick(loadout.first_rune, loadout.owned(content, "rune"))
		"raft_hand":
			raft_hand += node["amount"]
		"raft_refund":
			raft_refund = node["share"]
		"farewell":
			farewell = node
		"zone_time":
			zone_time = node["factor"]


static func _pick(chosen: String, available: Array[String]) -> String:
	return chosen if available.has(chosen) else available[0]
