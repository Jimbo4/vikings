class_name SimMovement
extends RefCounted
## Enemy movement: sailing along the chosen route, or flying straight. Pushes send
## them back the way they came.

## Tiles per tick of an enemy that is being pushed.
const DRIFT := 0.15


static func step(s: SimState) -> void:
	if s.zones_changed:
		_refresh_slow(s)
	for enemy: Enemy in s.enemies:
		if not enemy.alive or enemy.holds != null or (enemy.serpent != null and enemy.part != Serpent.HEAD):
			continue
		enemy.push_rest = maxi(enemy.push_rest - 1, 0)
		if enemy.push_rest == 0 and enemy.push_next > 0.0:
			push(s, enemy, enemy.push_next, enemy.push_next_by_water)
		if enemy.push_left > 0.0:
			_drift(s, enemy, minf(DRIFT, enemy.push_left))
			enemy.push_left = maxf(enemy.push_left - DRIFT, 0.0)
			continue
		if SimActs.holds(enemy):
			continue
		var distance: float = SimActs.speed_of(s, enemy) * _freedom(s, enemy)
		if enemy.serpent != null:
			_slither(s, enemy.serpent)
		elif enemy.layer == Enemy.LAYER_FLYING:
			_fly(s, enemy, distance)
		else:
			_sail(s, enemy, distance)
		if s.is_over():
			return


## Like the ice, every push on the same enemy is shorter, so nobody is held back for
## ever. Large boats move less; serpents, who is steady and who does not move stay where
## they are. One that comes too soon waits for its turn: a faster tower never pushes less.
static func push(s: SimState, enemy: Enemy, tiles: float, by_water: bool) -> void:
	if tiles <= 0.0 or not enemy.alive or enemy.serpent != null or enemy.steady or enemy.speed <= 0.0:
		return
	if enemy.push_rest > 0:
		if tiles > enemy.push_next:
			enemy.push_next = tiles
			enemy.push_next_by_water = by_water
		return
	enemy.push_next = 0.0
	var rule: Dictionary = s.content.rules["push"]
	enemy.push_left = tiles / enemy.size * maxf(pow(rule["repeat_factor"], enemy.push_count), rule["min_factor"])
	enemy.push_rest = SimState.ticks(rule["rest"])
	enemy.push_count += 1
	var way: Vector2 = -Vector2(enemy.heading)
	if enemy.layer == Enemy.LAYER_FLYING:
		way = enemy.landing.direction_to(enemy.pos)
	s.emit("pushed", {"enemy": enemy.id, "pos": enemy.pos, "way": way, "by_water": by_water})


static func _drift(s: SimState, enemy: Enemy, distance: float) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		var goal: Vector2 = enemy.landing
		var back: Vector2 = enemy.pos + goal.direction_to(enemy.pos) * distance
		if back.y > 0.5:
			enemy.pos = back
			enemy.remaining = back.distance_to(goal)
		return
	# Who is still entering has nothing behind.
	if enemy.next == enemy.cell and (s.grid.is_outside(enemy.pos) or not _step_back(enemy)):
		return
	while distance > 0.0:
		var goal: Vector2 = SimGrid.center(enemy.cell, enemy.size)
		var gap: float = enemy.pos.distance_to(goal)
		enemy.pos = enemy.pos.move_toward(goal, distance)
		distance -= gap
		if distance >= 0.0 and not _step_back(enemy):
			break
	update_remaining(enemy)


## The boat is now between the cell before and the one where it was.
static func _step_back(enemy: Enemy) -> bool:
	var before: Vector2i = SimGrid.cell_before(enemy.way, enemy.cell, enemy.heading)
	if before == SimGrid.NO_CELL:
		return false
	enemy.next = enemy.cell
	enemy.cell = before
	enemy.heading = enemy.next - enemy.cell
	return true


## Share of its speed that an enemy keeps with its statuses and those of the sea.
static func _freedom(s: SimState, enemy: Enemy) -> float:
	if enemy.frozen_ticks > 0:
		return enemy.frozen_pace
	var share: float = 1.0 - enemy.chill_slow if enemy.chill_ticks > 0 else 1.0
	if enemy.elite != "":
		share *= SimElites.pace(s, enemy)
	if enemy.slow_ticks > 0:
		share *= 1.0 - enemy.slow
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


static func update_remaining(enemy: Enemy) -> void:
	if enemy.layer == Enemy.LAYER_FLYING:
		enemy.remaining = enemy.pos.distance_to(enemy.landing)
	else:
		enemy.remaining = enemy.way[SimGrid.index(enemy.next)] \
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
		if enemy.act == SimActs.SLIDE and enemy.way[SimGrid.index(enemy.cell)] > 0:
			if SimActs.slide_on(s, enemy):
				continue
			break
		var next: Vector2i = SimGrid.next_cell(enemy.way, enemy.cell, enemy.heading)
		if next == SimGrid.NO_CELL:
			SimWaves.reach_shore(s, enemy)
			return
		enemy.heading = next - enemy.cell
		enemy.next = next
		if SimActs.stops_at_cell(s, enemy):
			break
	update_remaining(enemy)


static func _fly(s: SimState, enemy: Enemy, distance: float) -> void:
	var goal: Vector2 = enemy.landing
	enemy.pos = enemy.pos.move_toward(goal, distance)
	enemy.remaining = enemy.pos.distance_to(goal)
	if enemy.remaining < 0.001:
		if s.content.enemies[enemy.type]["crosses"]:
			SimVisitor.leave(s, enemy)
		else:
			SimWaves.reach_shore(s, enemy)


static func _refresh_slow(s: SimState) -> void:
	s.zones_changed = false
	for bit: int in Enemy.LAYER_BITS.values():
		var slow: PackedFloat32Array = []
		slow.resize(SimGrid.CELLS)
		for zone: Zone in s.zones:
			if zone.layers & bit:
				slow[zone.cell_index] = maxf(slow[zone.cell_index], zone.slow)
		s.zone_slow[bit] = slow
