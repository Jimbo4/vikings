extends TestCase
## The Kraken and its tentacles (D-047): what they do comes from "limbs" and "grips".

const NEAR: Array[Vector2i] = [Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(4, 7)]
const PREVIEW: Array = [
	{"bonus": 2, "groups": [{"enemy": "tentacle", "count": 1, "interval": 1.0, "delay": 1.0}]},
	{"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}], "guardian": {"enemy": "kraken", "boss": true}},
]


## `cells` get a spearman each.
func _lab(cells: Array[Vector2i], kraken: Dictionary = {}) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	for cell: Vector2i in cells:
		Laboratory.add_tower(lab, "spearman", cell)
	var enemy: Enemy = Laboratory.add_enemy(lab, "kraken", Vector2(4.0, 4.0), {"speed": 0.0, "hp": 100000.0}.merged(kraken, true))
	return [lab, enemy]


func _tentacles(lab: Simulation) -> Array:
	return lab.state.enemies.filter(func(enemy: Enemy) -> bool: return enemy.holds != null)


func _cut(lab: Simulation, tentacle: Enemy) -> void:
	for i: int in 2000:
		if not tentacle.alive:
			return
		lab.step()
	check(false, "never cut")


func _harden(lab: Simulation) -> void:
	for enemy: Enemy in _tentacles(lab):
		enemy.hp = 1.0e9


func test_a_tentacle_every_eight_seconds_and_three_at_most() -> void:
	var scene: Array = _lab(NEAR + ([Vector2i(5, 7), Vector2i(3, 7)] as Array[Vector2i]))
	var lab: Simulation = scene[0]
	lab.step(159)
	equal(_tentacles(lab).size(), 0, "not yet")
	for expected: int in [1, 2, 3, 3, 3]:
		lab.step(1 if expected == 1 else 160)
		_harden(lab)
		equal(_tentacles(lab).size(), expected, "at tick %d" % lab.state.tick)
	var held: Array = _tentacles(lab).map(func(enemy: Enemy) -> int: return enemy.holds.id)
	check(held[0] != held[1] and held[1] != held[2] and held[0] != held[2], "one tower each")
	equal(lab.state.towers.filter(func(tower: Tower) -> bool: return tower.is_off()).size(), 3, "the others still work")


func test_the_last_tower_that_can_cut_stays_free() -> void:
	for case: Array in [[1, 0], [2, 1], [3, 2]]:
		var lab: Simulation = _lab(NEAR.slice(0, case[0]))[0]
		for i: int in 5:
			lab.step(160)
			_harden(lab)
		equal(_tentacles(lab).size(), case[1], "with %d towers" % case[0])
	var content: Content = content_with()
	var alone: Simulation = Laboratory.create(content, 1)
	Laboratory.add_tower(alone, "spearman", NEAR[0])
	Laboratory.add_tower(alone, "archer", NEAR[1])
	Laboratory.add_tower(alone, "spearman", Vector2i(8, 11))
	var tentacle: Enemy = SimWaves.create_enemy(alone.state, "tentacle")
	check(SimTentacles.rise(alone.state, tentacle, Vector2(3.5, 4.0), 4.0), "somebody can cut it")
	equal(tentacle.holds.type, "archer", "not the spearman, though it is closer")


func test_wrapped_towers_stop_until_it_is_cut() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var near: Tower = Laboratory.add_tower(lab, "spearman", NEAR[0])
	var other: Tower = Laboratory.add_tower(lab, "spearman", NEAR[3])
	var boat: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 6.5), {"speed": 0.0, "hp": 1000.0})
	var tentacle: Enemy = SimWaves.create_enemy(lab.state, "tentacle")
	check(SimTentacles.rise(lab.state, tentacle, Vector2(3.5, 5.0), 4.0), "it comes up")
	equal(tentacle.holds, near, "beside the closest one")
	check(near.is_off() and not other.is_off(), "only that one is off")
	lab.step(60)
	check(tentacle.hp < tentacle.max_hp and boat.hp == 1000.0, "the tentacle comes before the boats")
	equal(lab.take_events().filter(func(event: Dictionary) -> bool: return event["type"] == "shot_fired" and event["tower"] == near.id).size(), 0, "no shots")
	_cut(lab, tentacle)
	equal([near.held_by, count_events(lab.take_events(), "tower_freed")], [0, 1], "free again")
	lab.step(40)
	check(boat.hp < 1000.0, "and they go on")


func test_rafts_come_first() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	for cell: Vector2i in NEAR:
		Laboratory.add_tower(lab, "spearman", cell)
	lab.state.grid.place_raft(0, [NEAR[3]] as Array[Vector2i])
	var tentacle: Enemy = SimWaves.create_enemy(lab.state, "tentacle")
	SimTentacles.rise(lab.state, tentacle, Vector2(4.5, 5.0), 4.0)
	equal(tentacle.holds.cell, NEAR[3], "also when it is not the closest")


func test_cutting_costs_the_kraken_a_share_of_its_life() -> void:
	var scene: Array = _lab(NEAR, {"hp": 1000.0})
	var kraken: Enemy = scene[1]
	# Under water nobody here can strike it.
	kraken.under = true
	kraken.dive_down = 100000
	scene[0].step(160)
	var tentacle: Enemy = _tentacles(scene[0])[0]
	equal(kraken.hp, 1000.0, "whole")
	_cut(scene[0], tentacle)
	check(absf(kraken.hp - 920.0) < 0.01, "8%% less, also from under water: %.1f" % kraken.hp)


func test_a_sold_tower_or_a_dead_kraken_takes_the_tentacle_away() -> void:
	var scene: Array = _lab(NEAR, {"hp": 1000.0})
	var lab: Simulation = scene[0]
	lab.step(160)
	lab.apply({"type": "sell", "cell": _tentacles(lab)[0].holds.cell})
	var before: float = scene[1].hp
	lab.state.projectiles.clear()
	lab.step(1)
	equal([_tentacles(lab).size(), scene[1].hp], [0, before], "gone, for free")
	lab.step(160)
	equal(_tentacles(lab).size(), 1, "another one")
	SimEffects.deal_damage(lab.state, scene[1], 1.0e9, "shot", ShotProfile.new())
	lab.step(1)
	equal([lab.state.enemies.size(), lab.state.towers.filter(func(tower: Tower) -> bool: return tower.is_off()).size()], [0, 0], "all of it")


func test_pushes_do_nothing_and_ice_only_slows() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var kraken: Enemy = Laboratory.add_enemy(lab, "kraken", Vector2(4.0, 3.0))
	SimMovement.push(lab.state, kraken, 2.0, true)
	equal(kraken.push_count, 0, "no push")
	lab.step(5)
	var start: float = kraken.pos.y
	lab.step(20)
	var free: float = kraken.pos.y - start
	SimEffects.freeze(lab.state, kraken)
	start = kraken.pos.y
	lab.step(20)
	check(absf((kraken.pos.y - start) / free - 0.5) < 0.01, "half the way: %.3f of %.3f" % [kraken.pos.y - start, free])


## The way on the right is two cells wide everywhere; the others are taken when a raft narrows it.
func test_kraken_takes_the_wide_passages_while_there_are() -> void:
	var waves: Array = [{"bonus": 0, "groups": [{"enemy": "kraken", "count": 1, "interval": 1.0}]}]
	var right: int = SimGrid.index(Vector2i(7, 10))
	for is_closed: bool in [false, true]:
		var seen: Dictionary = {}
		for match_seed: int in 20:
			var simulation := Simulation.new(content_with({"levels.fjord_03.waves": waves, "levels.fjord_03.difficulties": {},
					"levels.fjord_03.visitor": {"enemy": "phoenix", "chance": 0.0, "first_wave": 1, "last_wave": 1}}), "fjord_03", match_seed)
			if is_closed:
				simulation.state.grid.place_raft(0, [Vector2i(7, 10)] as Array[Vector2i])
			simulation.apply({"type": "start_wave"})
			simulation.step(2)
			var way: PackedInt32Array = simulation.state.enemies[0].way
			check(way[SimGrid.index(simulation.state.enemies[0].cell)] > 0, "it has a way to the shore")
			seen[way[right] >= 0] = true
		equal(seen.keys(), [not is_closed], "on the right, with a raft there: %s" % is_closed)


## D-061: of the three mouths only the one in the middle is wide enough.
func test_kraken_always_comes_from_the_wide_mouth() -> void:
	for match_seed: int in 20:
		var s: SimState = Simulation.new(content_with(), "fjord_03", match_seed).state
		equal(s.grid.entries[SimEntries.of_guardian(s, 19)], Vector2i(5, 0), "seed %d" % match_seed)


func _match() -> Simulation:
	var simulation := Simulation.new(content_with({"levels.test.waves": PREVIEW}), TEST_LEVEL, 1)
	simulation.state.gold = 100
	return simulation


func test_a_preview_ends_when_it_is_cut() -> void:
	var simulation: Simulation = _match()
	var s: SimState = simulation.state
	for cell: Array in [[4, 2], [3, 2]]:
		equal(simulation.apply({"type": "build", "tower": "spearman", "cell": cell}), "", "build")
	simulation.apply({"type": "start_wave"})
	simulation.step(25)
	equal(_tentacles(simulation).size(), 1, "it is there")
	equal(s.phase, SimState.PHASE_CLEARING, "the wave goes on")
	simulation.step(20 * 60)
	equal([s.phase, s.vikings.size()], [SimState.PHASE_INTERMISSION, 10], "cut, nobody left")


func test_a_preview_without_towers_does_not_stop_the_match() -> void:
	var simulation: Simulation = _match()
	simulation.apply({"type": "start_wave"})
	simulation.step(60)
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "it stays away")


## Beaten or on the shore, the boss closes the match and comes only once.
func test_the_boss_ends_the_match() -> void:
	for is_beaten: bool in [true, false]:
		var simulation: Simulation = _match()
		var s: SimState = simulation.state
		equal(s.hand, ["spearman", "catapult", "brazier", "eagle_peak", "archer"], "it brings no tower")
		simulation.apply({"type": "start_wave"})
		simulation.step(60)
		simulation.apply({"type": "start_wave"})
		if is_beaten:
			for cell: Array in [[4, 2], [3, 2], [6, 3], [4, 4]]:
				simulation.apply({"type": "build", "tower": "spearman", "cell": cell})
		var bosses: Dictionary = {}
		for i: int in 20 * 200:
			simulation.step()
			for enemy: Enemy in s.enemies:
				if enemy.type == "kraken":
					bosses[enemy.id] = true
					if is_beaten and enemy.pos.y > 5.0 and enemy.hp > 1.0:
						enemy.hp = 1.0
			if simulation.is_over():
				break
		equal([simulation.is_won(), bosses.size()], [true, 1], "beaten %s" % is_beaten)
		check(s.vikings.size() <= 5 if not is_beaten else s.vikings.size() >= 9, "vikings left: %d" % s.vikings.size())
		equal(s.enemies.size(), 0, "nobody left on the field")
