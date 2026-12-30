class_name SimIce
extends RefCounted
## Ice slabs (D-051): the rafts of a level with "raft_waves". Each one melts after that
## many waves, with nobody left on the field, so it can only open ways.


## End of a wave.
static func wave_over(s: SimState) -> void:
	for raft: int in s.slabs.keys():
		if is_held(s, raft):
			continue
		s.slabs[raft] -= 1
		if s.slabs[raft] == 0:
			_melt(s, raft)


## A tower with a rune of cold keeps its slab frozen: the count stops.
static func is_held(s: SimState, raft: int) -> bool:
	return s.towers.any(func(tower: Tower) -> bool: return tower.profile.chill > 0 and s.grid.raft_at(tower.cell) == raft)


## It will melt at the end of the next wave, or of this one.
static func is_cracking(s: SimState, raft: int) -> bool:
	return s.slabs.get(raft, 0) == 1 and not is_held(s, raft)


## Whoever stood on it is never lost: all the gold and the runes come back.
static func _melt(s: SimState, raft: int) -> void:
	for tower: Tower in s.towers.duplicate():
		if s.grid.raft_at(tower.cell) != raft:
			continue
		s.gold += tower.invested
		SimCommands.remove_tower(s, tower)
		s.emit("tower_recovered", {"tower": tower.id, "tower_type": tower.type, "pos": tower.pos, "gold": tower.invested, "runes": tower.runes.duplicate()})
	var cells: Array[Vector2i] = s.grid.raft_cells(raft)
	s.slabs.erase(raft)
	s.grid.remove_raft(cells)
	s.emit("ice_melted", {"cells": cells})
