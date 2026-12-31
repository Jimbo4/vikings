class_name WorldTree
extends RefCounted
## Yggdrasil as the player grows it: every node bought reveals the next ones, and nothing
## is taken back (G-16).

const OK := ""
## Nobody has reached it yet, or it is still to come.
const HIDDEN := "hidden"
const COMPLETE := "complete"
const POOR := "poor"

## What the nodes cost in the seasons whose trees go on: see SaveGame.TREE_SEASON.
const OLD_COSTS: Dictionary[float, Dictionary] = {
	3.0: {"aim": [2, 2]},
	4.0: {
		"nest_egg": [1, 2], "foundations": [2], "master_axeman": [2], "rich_prey": [3], "big_clan": [4], "njords_beard": [2],
		"second_thoughts": [2], "laguz": [4], "odins_eye": [4], "heritage": [4], "wandering_rune": [2],
		"aim": [3], "hard_hitting": [3], "carpenters_eye": [3], "last_farewell": [2], "restless_waters": [2],
		"sacred_oak": [4], "heavy_gaze": [3], "extra_spark": [3], "war_horn": [4], "ragnarok": [8], "harpoon": [3], "little_kraken": [5],
	},
}

var loadout := Loadout.new()

var _progress: Progress
## Rubies spent on a tree of an older season, until `repair` has the new prices. -1 for none.
var _spent_before: int = -1


func _init(progress: Progress, new_loadout: Loadout = Loadout.new()) -> void:
	_progress = progress
	loadout = new_loadout


## To call once the content is known. Nodes that no longer exist give their rubies back;
## those bought when the branches ran elsewhere stay. A tree worth more than the rubies
## earned cannot be right and starts again.
func repair(content: Content) -> void:
	for id: String in loadout.nodes.keys():
		var grade: int = loadout.grade(content, id)
		if grade == 0:
			loadout.nodes.erase(id)
		else:
			loadout.nodes[id] = grade
	# Prices have changed: the nodes stay, and so do the rubies still to spend.
	if _spent_before >= 0 and _progress.rubies >= _spent_before:
		_progress.rubies = mini(_progress.rubies + spent(content) - _spent_before, Progress.MAX_RUBIES)
	_spent_before = -1
	if available(content) < 0:
		loadout.nodes.clear()


func spent(content: Content) -> int:
	var total: int = 0
	for id: String in loadout.nodes:
		for price: int in content.yggdrasil[id]["costs"].slice(0, loadout.nodes[id]):
			total += price
	return total


## Rubies that can still be used.
func available(content: Content) -> int:
	return _progress.rubies - spent(content)


## Price of the next grade of a node, -1 when it is complete.
func price(content: Content, id: String) -> int:
	var costs: Array = content.yggdrasil[id]["costs"]
	var grade: int = loadout.nodes.get(id, 0)
	return costs[grade] if grade < costs.size() else -1


## True for the nodes that the player can see.
func is_known(content: Content, id: String) -> bool:
	var before: String = content.yggdrasil[id]["after"]
	return before == "" or loadout.grade(content, id) > 0 or loadout.grade(content, before) > 0


## OK or why the next grade cannot be bought.
func refusal(content: Content, id: String) -> String:
	if not is_known(content, id):
		return HIDDEN
	if price(content, id) < 0:
		return COMPLETE
	return OK if price(content, id) <= available(content) else POOR


func buy(content: Content, id: String) -> bool:
	if refusal(content, id) != OK:
		return false
	loadout.nodes[id] = loadout.nodes.get(id, 0) + 1
	return true


## For a tree of an older season, which keeps its nodes. What is missing in the table of a
## season costs as in the next one.
func renew(season: int) -> void:
	_spent_before = 0
	for id: String in loadout.nodes:
		var costs: Array = OLD_COSTS[4.0].get(id, [])
		if season == 3:
			costs = OLD_COSTS[3.0].get(id, costs)
		for price: int in costs.slice(0, loadout.nodes[id]):
			_spent_before += price


## Every ruby comes back: only for files from before the nodes changed.
func reset() -> void:
	loadout.nodes.clear()
