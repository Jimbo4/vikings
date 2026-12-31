class_name Serpent
extends RefCounted
## What the pieces of a segmented enemy share. Every piece is an Enemy with its
## own health and statuses; the head leads and the others follow its wake.

const HEAD := "head"
const BODY := "body"
const TAIL := "tail"

## Living pieces, head first.
var pieces: Array[Enemy] = []
## Pieces at the start.
var length: int
## Distance between two pieces, in tiles.
var spacing: float
## Extra speed for each lost piece.
var haste: float
## Share of the damage that the head takes while a piece of body protects it.
var head_guard: float

## Wake of the head from the oldest point, and distance travelled at each point.
var _points: PackedVector2Array = []
var _travelled: PackedFloat32Array = []


func head() -> Enemy:
	return pieces[0]


func damage_factor(piece: Enemy) -> float:
	var guarded: bool = piece.part == HEAD and pieces.any(func(other: Enemy) -> bool: return other.part == BODY)
	return head_guard if guarded else 1.0


func speed_factor() -> float:
	return 1.0 + haste * (length - pieces.size())


## Vikings that leave with it: the shorter it is, the fewer they are.
func vikings_taken() -> int:
	return maxi(1, roundi(float(head().vikings) * pieces.size() / length))


## Straight wake above the head: the pieces come into view one after the other.
func start_wake() -> void:
	var tail_distance: float = spacing * length
	_points = [head().pos - Vector2(head().heading) * tail_distance, head().pos]
	_travelled = [0.0, tail_distance]
	for i: int in pieces.size():
		pieces[i].wake_distance = spacing * i
	place_pieces()


func extend_wake() -> void:
	var step: float = head().pos.distance_to(_points[-1])
	if step <= 0.0:
		return
	_travelled.append(_travelled[-1] + step)
	_points.append(head().pos)
	if _points.size() > 1000:
		var first: int = maxi(0, _travelled.bsearch(_travelled[-1] - spacing * (length + 1)) - 1)
		_points = _points.slice(first)
		_travelled = _travelled.slice(first)


## Pieces close the gap left by a lost one at `catch_up` tiles per tick.
func close_gaps(catch_up: float) -> void:
	for i: int in pieces.size():
		pieces[i].wake_distance = move_toward(pieces[i].wake_distance, spacing * i, catch_up)


func place_pieces() -> void:
	for piece: Enemy in pieces:
		if piece.part == HEAD:
			continue
		piece.pos = _wake_at(piece.wake_distance)
		piece.cell = Vector2i(piece.pos.floor())
		piece.next = piece.cell
		piece.remaining = head().remaining + piece.wake_distance
		var ahead: Vector2 = _wake_at(piece.wake_distance - spacing * 0.5) - piece.pos
		if ahead.length_squared() > 0.0001:
			piece.heading = Vector2i(int(signf(ahead.x)), 0) if absf(ahead.x) > absf(ahead.y) else Vector2i(0, int(signf(ahead.y)))


## Cells crossed from the head to the last piece.
func cells(step: float) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i: int in ceili(pieces[-1].wake_distance / step) + 1:
		var cell := Vector2i(_wake_at(minf(i * step, pieces[-1].wake_distance)).floor())
		if not result.has(cell):
			result.append(cell)
	return result


func _wake_at(distance: float) -> Vector2:
	var wanted: float = maxf(_travelled[-1] - distance, 0.0)
	var i: int = clampi(_travelled.bsearch(wanted), 1, _points.size() - 1)
	var span: float = _travelled[i] - _travelled[i - 1]
	return _points[i - 1].lerp(_points[i], clampf((wanted - _travelled[i - 1]) / span, 0.0, 1.0) if span > 0.0 else 1.0)
