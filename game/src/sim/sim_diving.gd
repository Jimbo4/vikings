class_name SimDiving
extends RefCounted
## Enemies that go under water and come back up, again and again: only the towers that
## reach the submerged ones hit them down there (G-30). A serpent does it all together.
## In deep water they never come up, and they do it as soon as they leave it.


static func step(s: SimState) -> void:
	for enemy: Enemy in s.enemies:
		if not enemy.alive or enemy.dive_down <= 0 or (enemy.serpent != null and enemy.part != Serpent.HEAD):
			continue
		# Ice holds it where it is, and nobody dives before coming into view.
		if s.grid.is_outside(enemy.pos) or SimWaves.pieces_of(enemy).any(func(piece: Enemy) -> bool: return piece.frozen_ticks > 0):
			continue
		if s.grid.is_deep(SimGrid.index_at(enemy.pos)):
			enemy.in_deep = true
			if not enemy.under:
				_turn(s, enemy, true)
			continue
		if enemy.in_deep:
			enemy.in_deep = false
			if enemy.dive_spout == 0:
				_turn(s, enemy, false)
				continue
			# Its spout comes first here too.
			enemy.dive_ticks = enemy.dive_down - enemy.dive_spout - 1
		enemy.dive_ticks += 1
		if enemy.under and enemy.dive_spout > 0 and enemy.dive_ticks == enemy.dive_down - enemy.dive_spout:
			s.emit("spout", {"enemy": enemy.id, "pos": enemy.pos})
		if enemy.dive_ticks >= (enemy.dive_down if enemy.under else enemy.dive_up):
			_turn(s, enemy, not enemy.under)


## Seconds on the surface and under water. Fliers never dive.
static func teach(enemy: Enemy, dive: Dictionary) -> void:
	if not dive.is_empty() and enemy.layer != Enemy.LAYER_FLYING:
		enemy.dive_up = SimState.ticks(dive["up"])
		enemy.dive_down = SimState.ticks(dive["down"])
		enemy.dive_spout = roundi(dive["spout"] * SimState.TICK_RATE)


## Steam brings it back up, with a whole stay on the surface ahead. Not from the deep.
static func bring_up(s: SimState, enemy: Enemy) -> void:
	var leader: Enemy = enemy if enemy.serpent == null else enemy.serpent.head()
	if leader.under and not s.grid.is_deep(SimGrid.index_at(leader.pos)):
		_turn(s, leader, false)


## True for an enemy under water that this tower cannot reach, not even with the
## lightning and the shards of its runes.
static func escapes(enemy: Enemy, profile: ShotProfile) -> bool:
	return enemy.current_layer() == Enemy.LAYER_SUBMERGED and not profile.targets & Enemy.LAYER_SUBMERGED


static func _turn(s: SimState, leader: Enemy, under: bool) -> void:
	for piece: Enemy in SimWaves.pieces_of(leader):
		piece.under = under
	leader.dive_ticks = 0
	s.emit("dived" if under else "surfaced", {"enemy": leader.id, "pos": leader.pos})
