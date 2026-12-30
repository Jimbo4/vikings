extends TestCase
## The bot foresees where the last bosses stop. Judged against the real rules, on the real
## maps with rafts anywhere.

const BossWalk := preload("res://tests/qa/boss_walk.gd")


## Seconds that the boss takes to the shore: {"real", "foreseen", "crowded"}, where the last
## is the share of the real time spent close to where the bot thinks.
func _trip(content: Content, boss: String, level: String, match_seed: int) -> Dictionary:
	var simulation := Simulation.new(content, level, match_seed)
	var s: SimState = simulation.state
	s.gold = 1000
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed
	var rocks: Array[Dictionary] = simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "build")
	simulation.apply(rocks[0])
	for i: int in match_seed % 5:
		var moves: Array[Dictionary] = simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "place_raft")
		if not moves.is_empty():
			simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
	var luck: float = rng.randf()
	s.towers.clear()
	s.phase = SimState.PHASE_LAB
	var enemy: Enemy = SimWaves.create_enemy(s, boss)
	SimWaves._choose_way(s, enemy, [luck, 0.0])
	var lane := PackedVector2Array(SimGrid.route(enemy.way, enemy.cell).map(func(cell: Vector2i) -> Vector2: return SimGrid.center(cell)))
	var data: Dictionary = content.enemies[boss]
	var foreseen: PackedVector2Array = BossWalk.new(simulation, data, lane).cells
	enemy.pos = SimGrid.center(enemy.cell) + Vector2.UP
	enemy.next = enemy.cell
	SimWaves.enter(s, enemy)
	var close: int = 0
	var ticks: int = 0
	while enemy.alive and ticks < 6000:
		simulation.step()
		ticks += 1
		close += int(Array(foreseen).any(func(pos: Vector2) -> bool: return pos.distance_to(enemy.pos) < 1.0))
	return {"real": float(ticks) / SimState.TICK_RATE, "foreseen": foreseen.size() / float(data["speed"]), "close": float(close) / ticks}


func _judge(boss: String, level: String) -> void:
	var content: Content = Content.load_default()
	for match_seed: int in 20:
		var trip: Dictionary = _trip(content, boss, level, match_seed)
		check(absf(trip["foreseen"] / trip["real"] - 1.0) < 0.15 and trip["close"] > 0.8, "%s, seed %d: %s" % [boss, match_seed, trip])


func test_the_beaver_and_its_meals() -> void:
	_judge("king_beaver", "fjord_01")


func test_the_walrus_and_its_crashes() -> void:
	_judge("great_walrus", "fjord_02")
