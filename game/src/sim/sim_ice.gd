class_name SimIce
extends RefCounted
## Ice floes (D-033). They come in two groups that take turns: while one is solid the
## other is water. They change between two waves, never with enemies around, except
## that a tower which melts ice opens the cells in its range at once: this can only
## add ways through.


## End of a wave, with nobody left on the field.
static func turn(s: SimState) -> void:
	s.ice_group = _group_after(s, s.waves_started)
	refresh(s)


## The solid floes will melt at the end of this wave.
static func is_cracking(s: SimState) -> bool:
	return s.grid.has_floes() and _group_after(s, s.waves_started) != s.ice_group


## To call when towers change. Water freezes again only when there are no enemies.
static func refresh(s: SimState) -> void:
	if not s.grid.has_floes():
		return
	var wanted: PackedByteArray = s.grid.whole_ice(s.ice_group)
	var formed: Array[Vector2i] = []
	var melted: Array[Vector2i] = []
	for cell: Vector2i in s.grid.floes:
		var i: int = SimGrid.index(cell)
		if wanted[i] == 1 and _is_warm(s, cell):
			wanted[i] = 0
		if wanted[i] > s.grid.ice[i] and s.has_enemies():
			wanted[i] = 0
		if wanted[i] > s.grid.ice[i]:
			formed.append(cell)
		elif wanted[i] < s.grid.ice[i]:
			melted.append(cell)
	s.grid.set_ice(wanted)
	if not melted.is_empty():
		s.emit("ice_melted", {"cells": melted})
	if not formed.is_empty():
		s.emit("ice_formed", {"cells": formed})


static func _group_after(s: SimState, wave: int) -> int:
	return 1 + s.level["ice_turns_after_waves"].filter(func(turning: int) -> bool: return turning <= wave).size() % 2


static func _is_warm(s: SimState, cell: Vector2i) -> bool:
	return s.towers.any(func(tower: Tower) -> bool:
		var data: Dictionary = s.content.towers[tower.type]
		return data["melts_ice"] and tower.pos.distance_to(SimGrid.center(cell)) <= data["grades"][tower.grade - 1]["range"])
