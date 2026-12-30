class_name SimVisitor
extends RefCounted
## A rare flier that some matches meet, once (D-056): it crosses the fjord from one side to
## the other ("crosses") and leaves, without hurting anybody. Whoever brings it down has its
## "gift": a fallen viking stands up again, or some gold when nobody is missing. The forecast
## announces it, and the towers that reach fliers aim at it first. It never comes with a
## boss: it would call them away from the duel.

## It starts and ends this far out of the map, in tiles, beyond the edges of a wide screen.
const OUTSIDE := 2.5
## Rows at the top and at the bottom that it never crosses.
const ROWS_ABOVE := 3
const ROWS_BELOW := 4
## Seconds after the start of the wave: at least the first, up to both together.
const DELAYS := Vector2(4.0, 6.0)


## The wave of the visitor depends only on the seed.
static func plan(s: SimState) -> void:
	var visitor: Dictionary = s.level["visitor"]
	if visitor.is_empty():
		return
	var luck: RandomNumberGenerator = SimWaves.luck_of(s, 0, "visitor")
	var waves: Array = range(visitor["first_wave"] - 1, visitor["last_wave"]).filter(func(wave: int) -> bool:
		return wave < s.level["waves"].size() and not s.level["waves"][wave]["guardian"].get("boss", false))
	if not waves.is_empty() and luck.randf() < visitor["chance"]:
		s.visitor_wave = waves[luck.randi_range(0, waves.size() - 1)]


## Joins the queue of its wave. Returns how many come.
static func enlist(s: SimState, wave: int) -> int:
	if wave != s.visitor_wave:
		return 0
	var luck: RandomNumberGenerator = SimWaves.luck_of(s, wave, "visitor")
	s.spawn_queue.append({
		"tick": s.tick + SimState.ticks(DELAYS.x + luck.randf() * DELAYS.y), "enemy": s.level["visitor"]["enemy"], "wave": wave,
		"luck": [luck.randf(), luck.randf(), luck.randf()], "order": s.spawn_queue.size(),
	})
	return 1


## From a side to the other. `luck` are three numbers from 0 to 1.
static func place(s: SimState, enemy: Enemy, luck: Array) -> void:
	var rows: int = s.grid.height - ROWS_ABOVE - ROWS_BELOW
	var left := Vector2(-OUTSIDE, ROWS_ABOVE + luck[0] * rows)
	var right := Vector2(s.grid.width + OUTSIDE, ROWS_ABOVE + luck[1] * rows)
	var goes_right: bool = luck[2] < 0.5
	enemy.pos = left if goes_right else right
	enemy.landing = right if goes_right else left
	enemy.heading = Vector2i.RIGHT if goes_right else Vector2i.LEFT
	enemy.cell = Vector2i(enemy.pos.floor())
	enemy.next = enemy.cell


## Over the map, where the player sees it.
static func is_in_sight(s: SimState) -> bool:
	return s.visitor.pos.x >= 0.0 and s.visitor.pos.x <= s.grid.width


## On the other side: it is gone, and nothing has happened.
static func leave(s: SimState, enemy: Enemy) -> void:
	s.emit("visitor_left", {"enemy": enemy.id, "enemy_type": enemy.type, "pos": enemy.pos})
	SimWaves.enemy_gone(s, enemy)


static func fallen(s: SimState, enemy: Enemy) -> void:
	var gift: Dictionary = s.content.enemies[enemy.type]["gift"]
	if gift.is_empty():
		return
	var missing: Array = s.content.vikings.filter(func(viking: String) -> bool: return not s.vikings.has(viking))
	if missing.is_empty():
		s.gold += gift["gold"]
		s.stats.gold_earned += gift["gold"]
		s.emit("gift_gold", {"pos": enemy.pos, "gold": gift["gold"]})
		return
	var viking: String = missing[s.rng.randi_range(0, missing.size() - 1)]
	s.vikings.append(viking)
	s.stats.vikings_back += 1
	s.emit("viking_back", {"viking": viking, "pos": enemy.pos, "left": s.vikings.size()})
