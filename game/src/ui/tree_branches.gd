class_name TreeBranches
extends Control
## The wood of Yggdrasil: a trunk through the first node, three branches above and three
## roots below. What is still closed is a shadow that never goes away, what can be bought
## is dotted, what is owned is whole. Shapes from art/scenes/yggdrasil_*.toml.

## Where the first node is, and the others around it.
const ROOT := Vector2(135, 214)
const PLACES: Dictionary[String, Vector2] = {
	"nest_egg": Vector2.ZERO,
	"foundations": Vector2(-90, -70), "master_axeman": Vector2(-112, -118), "rich_prey": Vector2(-68, -118),
	"big_clan": Vector2(-112, -166), "njords_beard": Vector2(-68, -166),
	"second_thoughts": Vector2(0, -86), "laguz": Vector2(-22, -134), "odins_eye": Vector2(22, -134),
	"heritage": Vector2(-22, -182), "wandering_rune": Vector2(22, -182),
	"aim": Vector2(90, -80), "hard_hitting": Vector2(68, -128), "carpenters_eye": Vector2(112, -128),
	"last_farewell": Vector2(68, -176), "restless_waters": Vector2(112, -176),
	"sacred_oak": Vector2(-90, 81), "heavy_gaze": Vector2(-112, 129), "extra_spark": Vector2(-68, 129),
	"war_horn": Vector2(0, 86), "ragnarok": Vector2(0, 182),
	"harpoon": Vector2(90, 71), "little_kraken": Vector2(112, 119),
}
## How far from the first node each branch leaves the trunk, on the left, in the middle and
## on the right: never three from the same point (D-006).
const FORKS_ABOVE: Array[float] = [24.0, 30.0, 40.0]
const FORKS_BELOW: Array[float] = [40.0, 30.0, 24.0]
const TRUNK := 42.0
const TRUNK_WIDTH := 6.0
const DOT_STEP := 6
## A purchase grows its own branch, or the trunk, and then those to the next nodes.
const GROW_SECONDS := 0.35
const REVEAL_SECONDS := 0.5

## Node just bought for the first time, empty when nothing is growing.
var source: String = ""
## Seconds since then.
var age: float = 0.0:
	set(value):
		age = value
		queue_redraw()

var _content: Content
var _tree: WorldTree
## Node -> points of its branch, one for each pixel of the way.
var _ways: Dictionary[String, PackedVector2Array] = {}


func _init(content: Content, tree: WorldTree) -> void:
	_content = content
	_tree = tree
	for id: String in PLACES:
		if id != content.yggdrasil.keys()[0]:
			_ways[id] = _way(id)


static func place_of(id: String) -> Vector2:
	return ROOT + PLACES[id]


## Still a shadow: nobody has reached it, or its branch is on the way.
func is_closed(id: String) -> bool:
	return not _tree.is_known(_content, id) or (source != "" and _content.yggdrasil[id]["after"] == source and not _tree.loadout.nodes.has(id))


func _draw() -> void:
	var owned: Dictionary[String, int] = _tree.loadout.nodes
	var grown: float = clampf(age / GROW_SECONDS, 0.0, 1.0)
	var revealed: float = clampf((age - GROW_SECONDS) / REVEAL_SECONDS, 0.0, 1.0)
	var whole: Dictionary[String, float] = {}
	for id: String in _ways:
		if owned.has(id):
			whole[id] = grown if id == source else 1.0
		var dotted: float = 0.0
		if owned.has(id) or _tree.is_known(_content, id):
			dotted = revealed if _content.yggdrasil[id]["after"] == source and not owned.has(id) else 1.0
		_draw_way(_ways[id], dotted, 1.0, 1, 2.0, Palette.INK_SOFT)
		if whole.get(id, 0.0) < 1.0:
			_draw_way(_ways[id], 0.0, dotted, DOT_STEP, 2.0, Palette.TIDE)
	for id: String in whole:
		var leaves_trunk: bool = _content.yggdrasil[id]["after"] == _content.yggdrasil.keys()[0]
		_draw_way(_ways[id], 0.0, whole[id], 1, 4.0 if leaves_trunk else 3.0, Palette.LEATHER if PLACES[id].y < 0.0 else Palette.WOOD)
	var first: String = _content.yggdrasil.keys()[0]
	_draw_trunk(1.0, Palette.INK_SOFT, Palette.INK_SOFT)
	if owned.has(first):
		var share: float = grown if first == source else 1.0
		draw_rect(Rect2(ROOT + Vector2(-1.0, -TRUNK * share), Vector2(TRUNK_WIDTH, 2.0 * TRUNK * share)), Palette.WOOD_DARK)
		_draw_trunk(share, Palette.LEATHER, Palette.WOOD)


func _draw_trunk(share: float, above: Color, below: Color) -> void:
	var half := Vector2(TRUNK_WIDTH, TRUNK * share)
	draw_rect(Rect2(ROOT - Vector2(TRUNK_WIDTH / 2.0, half.y), half), above)
	draw_rect(Rect2(ROOT - Vector2(TRUNK_WIDTH / 2.0, 0.0), half), below)


## Squares from a share of the way to another.
func _draw_way(way: PackedVector2Array, from: float, to: float, step: int, thick: float, colour: Color) -> void:
	for i: int in range(ceili(from * way.size() / step) * step, int(to * way.size()), step):
		draw_rect(Rect2(way[i].round() - Vector2.ONE * floorf(thick / 2.0), Vector2.ONE * thick), colour)


## A curve that leaves the trunk almost flat, or the node before it straight up or down.
func _way(id: String) -> PackedVector2Array:
	var end: Vector2 = place_of(id)
	var before: String = _content.yggdrasil[id]["after"]
	var start: Vector2 = place_of(before)
	var pull := Vector2(end.x, (start.y + end.y) / 2.0)
	if before == _content.yggdrasil.keys()[0]:
		var side: float = signf(PLACES[id].y)
		var fork: float = (FORKS_ABOVE if side < 0.0 else FORKS_BELOW)[int(signf(PLACES[id].x)) + 1]
		start.y += side * fork
		# The one in the middle is not a straight line either.
		pull = ROOT + Vector2(PLACES[id].x * 0.6 if PLACES[id].x != 0.0 else -9.0 * side, side * (fork + 14.0))
	var curve := Curve2D.new()
	curve.bake_interval = 1.0
	curve.add_point(start, Vector2.ZERO, (pull - start) * 2.0 / 3.0)
	curve.add_point(end, (pull - end) * 2.0 / 3.0)
	return curve.get_baked_points()
