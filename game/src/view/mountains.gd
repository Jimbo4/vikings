class_name Mountains
extends RefCounted
## Covers the cliff cells with few large mountains instead of one per cell.
## Same rule as World.mountains in art/pix/world.py.

## Sizes in cells, largest first; the last one always fits.
const BLOCKS: Array[Vector2i] = [Vector2i(3, 2), Vector2i(2, 2), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
## Cells covered beyond each side and above the map. Constant, so that the result
## does not depend on the screen.
const SIDE := 12
const ABOVE := 6
## Tells the choice of the first size from the others of CellNoise.
const FIRST_SALT := 31
## Every sheet has this many frames, or a divisor of it: left and right in turn.
const VARIANTS := 60

var size: Vector2i
var cells: Array[Vector2i]
## Centre of the block, in cells.
var center: Vector2
var variant: int
## True when no tower can ever stand right above it: it may rise there, and never over a
## cell where one can build.
var is_tall: bool
## The same for one more row, where its smoke goes.
var smokes: bool


## From the bottom row up and from the middle columns outwards, each free cliff
## cell takes the largest block that fits, growing upwards and away from the
## middle. A block leaves the map by one column at most, to keep its peak in sight.
## `is_cliff` takes a cell, `map` is the size of the map. The result goes
## from the back to the front.
static func arrange(is_cliff: Callable, map: Vector2i) -> Array[Mountains]:
	var middle: float = (map.x - 1) / 2.0
	var columns: Array = range(-SIDE, map.x + SIDE)
	columns.sort_custom(func(a: int, b: int) -> bool:
		return absf(a - middle) < absf(b - middle) if absf(a - middle) != absf(b - middle) else a < b)
	var free: Dictionary[Vector2i, bool] = {}
	for y: int in range(-ABOVE, map.y):
		for x: int in columns:
			if is_cliff.call(Vector2i(x, y)):
				free[Vector2i(x, y)] = true
	var result: Array[Mountains] = []
	for y: int in range(map.y - 1, -ABOVE - 1, -1):
		for x: int in columns:
			if free.has(Vector2i(x, y)):
				var mountain: Mountains = _largest(Vector2i(x, y), -1 if x < middle else 1, free, map.x)
				var right := int(mountain.center.x - 0.5 > middle)
				mountain.variant = right + 2 * posmod(y + 3 * x + 2 * right, VARIANTS)
				var above: Array = range(1, 3).map(func(rows: int) -> bool:
					return mountain.cells.slice(-mountain.size.x).all(func(cell: Vector2i) -> bool: return is_cliff.call(cell + Vector2i.UP * rows)))
				mountain.is_tall = above[0]
				mountain.smokes = above[0] and above[1]
				for cell: Vector2i in mountain.cells:
					free.erase(cell)
				result.append(mountain)
	result.sort_custom(func(a: Mountains, b: Mountains) -> bool:
		return a.cells[0].y < b.cells[0].y if a.cells[0].y != b.cells[0].y else a.center.x < b.center.x)
	return result


static func _largest(corner: Vector2i, away: int, free: Dictionary[Vector2i, bool], width: int) -> Mountains:
	# The largest does not always come first, or a wall of cliffs becomes a pattern.
	var first: Vector2i = BLOCKS[int(CellNoise.at(corner, FIRST_SALT) * 3.0)]
	for block: Vector2i in [first] + BLOCKS:
		for step: int in [away, -away]:
			var mountain: Mountains = _block(corner, block, step)
			var inside: int = 0
			for i: int in block.x:
				inside += int(corner.x + step * i >= 0 and corner.x + step * i < width)
			if (inside == 0 or inside >= block.x - 1) and mountain.cells.all(func(cell: Vector2i) -> bool: return free.has(cell)):
				return mountain
	return _block(corner, Vector2i.ONE, 1)


## The first cells are those of the bottom row.
static func _block(corner: Vector2i, block: Vector2i, step: int) -> Mountains:
	var mountain := Mountains.new()
	mountain.size = block
	for y: int in block.y:
		for x: int in block.x:
			mountain.cells.append(corner + Vector2i(step * x, -y))
	mountain.center = Vector2(corner) + Vector2(step * (block.x - 1), 1 - block.y) / 2.0 + Vector2.ONE * 0.5
	return mountain


func sprite() -> String:
	return "block_%dx%d" % [size.x, size.y]


func frame(sheet: SpriteSheet) -> int:
	var drawings: Dictionary = sheet.animations["tall" if is_tall else "low"]
	return int(drawings["from"]) + variant % int(drawings["count"])
