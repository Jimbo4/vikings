class_name Boons
extends RefCounted
## Effects of the lit nodes of Yggdrasil, ready for the rules of the match. Without
## nodes nothing changes.

var gold: int = 0
## Coins off the first tower of the match.
var first_tower: int = 0
var full_refund := false
## More coins from each elite.
var elite_gold: int = 0
## Multiplies the range of the towers.
var reach: float = 1.0
## Multiplies the damage of the towers, fire included.
var damage: float = 1.0
## Coins off the last upgrade of every tower.
var last_upgrade: int = 0
## More slowdown from the stare of the idols, more jumps of the bolts of the totems.
var gaze: float = 0.0
var sparks: int = 0
## Between two waves one rune can go back from a tower into the bag.
var take_rune := false
## Runes on offer beyond two, and how many times the offer can be changed.
var offer_extra: int = 0
var rerolls: int = 0
## Rune chosen by the player, and the wave after which it comes.
var first_rune: String = ""
var first_rune_wave: int = 0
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
		"damage":
			damage += node["share"] * grade
		"clan":
			last_upgrade += node["discount"]
		"offer":
			offer_extra += node["amount"]
		"reroll":
			rerolls += node["amount"]
		"take_rune":
			take_rune = true
		"elite_gold":
			elite_gold += node["amount"]
		"gaze":
			gaze += node["slow"]
		"spark":
			sparks += node["amount"]
		"start_rune":
			first_rune = loadout.rune_choice(content)
			first_rune_wave = node["wave"]
		"raft_hand":
			raft_hand += node["amount"]
		"raft_refund":
			raft_refund = node["share"]
		"farewell":
			farewell = node
		"zone_time":
			zone_time = node["factor"]
