class_name WorldTree
extends RefCounted
## Yggdrasil as the player grows it: every node bought reveals the next ones, and nothing
## is taken back (G-16).

const OK := ""
## Nobody has reached it yet, or it is still to come.
const HIDDEN := "hidden"
const COMPLETE := "complete"
const POOR := "poor"

var loadout := Loadout.new()

var _progress: Progress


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


## From season 3 to 4 aim goes from two grades of 2 rubies to one of 3. Who has both gets
## the difference back, because `repair` leaves one; who has only the first does not pay
## the ruby more, which could make the tree worth more than the rubies earned.
func renew() -> void:
	if loadout.nodes.get("aim", 0) == 1:
		_progress.rubies = mini(_progress.rubies + 1, Progress.MAX_RUBIES)


## Every ruby comes back: only for files from before the nodes changed.
func reset() -> void:
	loadout.nodes.clear()
