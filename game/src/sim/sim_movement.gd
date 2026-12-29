class_name SimMovement
extends RefCounted
## Enemy movement: sailing along the shortest route, or flying straight.


static func step(s: SimState) -> void:
	if s.zones_changed:
		_refresh_slow(s)
	for enemy: Enemy in s.enemies:
		if not enemy.alive or (enemy.serpent != null and enemy.part != Serpent.HEAD):
			continue
		var distance: float = enemy.speed * _freedom(s, enemy)
		if enemy.serpent != null:
			_slither(s, enemy.serpent)
		elif enemy.layer == Enemy.LAYER_FLYING:
			_fly(s, enemy, distance)
		else:
			_sail(s, enemy, distance)
		if s.is_over():
			return


## Share of its speed that an enemy keeps with its statuses and those of the sea.
static func _freedom(s: SimState, enemy: Enemy) -> float:
	if enemy.frozen_ticks > 0:
		return 0.0
	var share: float = 1.0 - enemy.chill_slow if enemy.chill_ticks > 0 else 1.0
	var cell_index: int = SimGrid.index_at(enemy.pos)
	if cell_index >= 0:
		share *= 1.0 - s.zone_slow[enemy.current_layer()][cell_index]
	return share


## A serpent moves at the average pace of its pieces: slowing one helps, stopping
## it takes all of them.
static func _slither(s: SimState, serpent: Serpent) -> void:
	var share: float = 0.0
	for piece: Enemy in serpent.pieces:
		share += _freedom(s, piece) / serpent.pieces.size()
	var distance: float = serpent.head().speed * serpent.speed_factor() * share
	_sail(s, serpent.head(), distance)
	if serpent.pieces.is_empty():
		return
	serpent.extend_wake()
	serpent.close_gaps(distance)
	serpent.place_pieces()


static func update_remaining(s: SimState, enemy: Enemy) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		enemy.remaining = enemy.pos.distance_to(_landing(s, enemy))
	else:
		enemy.remaining = s.grid.field(enemy.size)[SimGrid.index(enemy.next)] \
				+ enemy.pos.distance_to(SimGrid.center(enemy.next, enemy.size))


static func _sail(s: SimState, enemy: Enemy, distance: float) -> void:
	while distance > 0.0:
		var goal: Vector2 = SimGrid.center(enemy.next, enemy.size)
		var gap: float = enemy.pos.distance_to(goal)
		if gap > distance:
			enemy.pos = enemy.pos.move_toward(goal, distance)
			break
		distance -= gap
		enemy.pos = goal
		enemy.cell = enemy.next
		var next: Vector2i = SimGrid.next_cell(s.grid.field(enemy.size), enemy.cell, enemy.heading)
		if next == SimGrid.NO_CELL:
			SimWaves.reach_shore(s, enemy)
			return
		enemy.heading = next - enemy.cell
		enemy.next = next
	update_remaining(s, enemy)


static func _fly(s: SimState, enemy: Enemy, distance: float) -> void:
	var goal: Vector2 = _landing(s, enemy)
	enemy.pos = enemy.pos.move_toward(goal, distance)
	enemy.remaining = enemy.pos.distance_to(goal)
	if enemy.remaining < 0.001:
		SimWaves.reach_shore(s, enemy)


## Fliers head for the shore cell closest to their entry.
static func _landing(s: SimState, enemy: Enemy) -> Vector2:
	var best: Vector2 = SimGrid.center(s.grid.shore[0])
	var start: Vector2 = SimGrid.center(enemy.cell)
	for cell: Vector2i in s.grid.shore:
		if SimGrid.center(cell).distance_squared_to(start) < best.distance_squared_to(start):
			best = SimGrid.center(cell)
	return best


static func _refresh_slow(s: SimState) -> void:
	s.zones_changed = false
	for bit: int in Enemy.LAYER_BITS.values():
		var slow: PackedFloat32Array = []
		slow.resize(SimGrid.CELLS)
		for zone: Zone in s.zones:
			if zone.layers & bit:
				slow[zone.cell_index] = maxf(slow[zone.cell_index], zone.slow)
		s.zone_slow[bit] = slow
