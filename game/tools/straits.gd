extends SceneTree
## Measures the ways through a map and what a small raft does to them.

const HELP := """Usage: godot --headless --path game --script res://tools/straits.gd -- [options] [MAP...]

  MAP            Level id, or text file with one row of the map per line
                 (default: every level).
  --least=N      Steps to add, as a share of the average way (default 0.3).

For each map: buildable cells, steps of each way, then the places where a raft of one or
two cells adds enough steps, and the best two together."""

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
	print("%s: %d buildable cells, ways %s, average %.1f" % [name, "".join(PackedStringArray(map)).count("R"), before, mean(before)])
	var found: Array[Dictionary] = straits(grid, _least)
	for strait: Dictionary in found:
		print("  %s: +%d%%, ways %s" % [strait["cells"], roundi(strait["gain"] * 100.0), strait["ways"]])
	var best: Dictionary = {"gain": 0.0}
	for one: Dictionary in found:
		for other: Dictionary in found:
			var ways: Array = lengths(grid, one["cells"] + other["cells"])
			if not ways.is_empty() and mean(ways) / mean(before) - 1.0 > best["gain"] + 0.001:
				best = {"gain": mean(ways) / mean(before) - 1.0, "cells": [one["cells"], other["cells"]], "ways": ways}
	if best.has("cells"):
		print("  two together, %s: +%d%%, ways %s" % [best["cells"], roundi(best["gain"] * 100.0), best["ways"]])


## Places of one or two cells where a raft makes the average way longer by a share of it at
## least, from the best: {"cells", "gain", "ways"}. Two cells only where one does less.
static func straits(grid: SimGrid, least: float) -> Array[Dictionary]:
	var before: float = mean(lengths(grid, []))
	var found: Array[Dictionary] = []
	var alone: Dictionary[Vector2i, float] = {}
	for shape: Array in [[Vector2i.ZERO], [Vector2i.ZERO, Vector2i.RIGHT], [Vector2i.ZERO, Vector2i.DOWN]]:
		for i: int in SimGrid.CELLS:
			var cells: Array = shape.map(func(step: Vector2i) -> Vector2i: return SimGrid.cell_of(i) + step)
			if not cells.all(func(cell: Vector2i) -> bool:
					return grid.inside(cell) and grid.is_open_water(SimGrid.index(cell)) and not grid.is_deep(SimGrid.index(cell)) and not grid.entries.has(cell) and not grid.shore.has(cell)):
				continue
			var ways: Array = lengths(grid, cells)
			if ways.is_empty():
				continue
			var gain: float = mean(ways) / before - 1.0
			if cells.size() == 1:
				alone[cells[0]] = gain
			if gain >= least and (cells.size() == 1 or cells.all(func(cell: Vector2i) -> bool: return alone.get(cell, 1.0) < gain - 0.01)):
				found.append({"cells": cells, "gain": gain, "ways": ways})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gain"] > b["gain"])
	return found


## Steps of each way of a boat with some more rafts.
static func lengths(grid: SimGrid, cells: Array) -> Array:
	var covered: Array[Vector2i] = []
	covered.assign(cells)
	return grid.compute_routes(1, grid.with_raft(covered)).map(func(way: Array) -> int: return way.size() - 1)


static func mean(values: Array) -> float:
	return values.reduce(func(sum: float, value: int) -> float: return sum + value, 0.0) / values.size()
