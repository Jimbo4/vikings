class_name SimIce
extends RefCounted
## Ice slabs (D-052): the rafts of a level with "raft_waves". Each one stays whole for that
## many waves, is water for "raft_melted_waves", then forms again in the same place, and
## so on. It changes only when nobody is left on the field, unless something big breaks it:
## that can only open ways. Slabs count as whole when a
## new one is placed, so that a way is always there: see SimGrid.with_every_raft.


## End of a wave.
static func wave_over(s: SimState) -> void:
	for raft: int in s.slabs:
		if is_held(s, raft):
			continue
		s.slabs[raft] -= 1
		if s.slabs[raft] == 0:
			_turn(s, raft)


## A tower with a rune of cold keeps its slab frozen: the count stops. Under water it
## can do nothing, and the slab comes back in its time.
static func is_held(s: SimState, raft: int) -> bool:
	return not s.grid.melted.has(raft) and s.towers.any(func(tower: Tower) -> bool: return tower.profile.chill > 0 and s.grid.raft_at(tower.cell) == raft)


## It will melt at the end of the next wave, or of this one.
static func is_cracking(s: SimState, raft: int) -> bool:
	return s.slabs.get(raft, 0) == 1 and not s.grid.melted.has(raft) and not is_held(s, raft)


## Something big has hit it: a whole slab cracks, a cracked one breaks at once. The cold of
## a rune saves it.
static func strike(s: SimState, raft: int) -> void:
	if not s.slabs.has(raft) or s.grid.melted.has(raft) or is_held(s, raft):
		return
	if not is_cracking(s, raft):
		s.slabs[raft] = 1
		return
	_turn(s, raft)
	# The wave that is going on does not count.
	s.slabs[raft] += 1


## Water becomes ice, or the other way round. Whoever stands there goes under, off, and
## comes back as it was.
static func _turn(s: SimState, raft: int) -> void:
	var melts: bool = not s.grid.melted.has(raft)
	var cells: Array[Vector2i] = s.grid.raft_cells(raft)
	s.grid.set_melted(raft, melts)
	s.slabs[raft] = s.level["raft_melted_waves" if melts else "raft_waves"]
	for tower: Tower in s.towers:
		if cells.has(tower.cell):
			tower.sunk = melts
	s.emit("ice_melted" if melts else "ice_formed", {"cells": cells})
