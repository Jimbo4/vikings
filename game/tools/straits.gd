extends SceneTree
## Measures the ways through a map and what a small raft does to them.

const HELP := """Usage: godot --headless --path game --script res://tools/straits.gd -- [options] [MAP...]

  MAP            Level id, or text file with one row of the map per line
                 (default: every level).
  --least=N      Steps to add, as a share of the average way (default 0.3).

For each map: buildable cells, steps of each way from each entry, then the places where a
raft of one or two cells adds enough steps to the ways of an entry, and the best two
together."""

var _least: float = 0.3


func _initialize() -> void:
	var names: PackedStringArray = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--least="):
			_least = float(argument.trim_prefix("--least="))
		elif argument.begins_with("--"):
			print(HELP)
			quit(0 if argument == "--help" else 1)
			return
		else:
			names.append(argument)
	var content: Content = Content.load_default()
	for name: String in names if not names.is_empty() else PackedStringArray(content.levels.keys()):
		_measure(name, content.levels[name]["map"] if content.levels.has(name) else Array(FileAccess.get_file_as_string(name).split("\n", false)))
	quit()


func _measure(name: String, map: Array) -> void:
	var errors: PackedStringArray = SimGrid.map_errors(map, name)
	if not errors.is_empty():
		print("\n".join(errors))
		return
	var grid := SimGrid.new(map)
	var before: Array = lengths(grid, [])
	print("%s: %d buildable cells, ways %s" % [name, "".join(PackedStringArray(map)).count("R"), before])
	var found: Array[Dictionary] = straits(grid, _least)
	for strait: Dictionary in found:
		print("  %s: +%d%%, ways %s" % [strait["cells"], roundi(strait["gain"] * 100.0), strait["ways"]])
	var best: Dictionary = {"gain": 0.0}
	for one: Dictionary in found:
		for other: Dictionary in found:
			var ways: Array = lengths(grid, one["cells"] + other["cells"])
			if gain(before, ways) > best["gain"] + 0.001:
				best = {"gain": gain(before, ways), "cells": [one["cells"], other["cells"]], "ways": ways}
	if best.has("cells"):
		print("  two together, %s: +%d%%, ways %s" % [best["cells"], roundi(best["gain"] * 100.0), best["ways"]])


## Places of one or two cells where a raft makes the average way from an entry longer by a
## share of it at least, from the best: {"cells", "gain", "ways"}. Two cells only where one does less.
static func straits(grid: SimGrid, least: float) -> Array[Dictionary]:
	var before: Array = lengths(grid, [])
	var found: Array[Dictionary] = []
	var alone: Dictionary[Vector2i, float] = {}
	for shape: Array in [[Vector2i.ZERO], [Vector2i.ZERO, Vector2i.RIGHT], [Vector2i.ZERO, Vector2i.DOWN]]:
		for i: int in SimGrid.CELLS:
			var cells: Array = shape.map(func(step: Vector2i) -> Vector2i: return SimGrid.cell_of(i) + step)
			if not cells.all(func(cell: Vector2i) -> bool:
					return grid.inside(cell) and grid.is_open_water(SimGrid.index(cell)) and not grid.is_deep(SimGrid.index(cell)) and not grid.entries.has(cell) and not grid.shore.has(cell)):
				continue
			var ways: Array = lengths(grid, cells)
			if ways.any(func(from_entry: Array) -> bool: return from_entry.is_empty()):
				continue
			var added: float = gain(before, ways)
			if cells.size() == 1:
				alone[cells[0]] = added
			if added >= least and (cells.size() == 1 or cells.all(func(cell: Vector2i) -> bool: return alone.get(cell, 1.0) < added - 0.01)):
				found.append({"cells": cells, "gain": added, "ways": ways})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gain"] > b["gain"])
	return found


## Steps of each way of a boat with some more rafts, one list for each entry.
static func lengths(grid: SimGrid, cells: Array) -> Array:
	var covered: Array[Vector2i] = []
	covered.assign(cells)
	var routes: Array[Array] = grid.compute_routes(1, grid.with_raft(covered))
	return grid.entries.map(func(entry: Vector2i) -> Array:
		return routes.filter(func(way: Array) -> bool: return way[0] == entry).map(func(way: Array) -> int: return way.size() - 1))


## How much longer the average way became for the entry that changed most; nothing when one
## of them is closed.
static func gain(before: Array, after: Array) -> float:
	if after.any(func(ways: Array) -> bool: return ways.is_empty()):
		return 0.0
	return range(before.size()).map(func(i: int) -> float: return mean(after[i]) / mean(before[i]) - 1.0).max()


static func mean(values: Array) -> float:
	return values.reduce(func(sum: float, value: int) -> float: return sum + value, 0.0) / values.size()
