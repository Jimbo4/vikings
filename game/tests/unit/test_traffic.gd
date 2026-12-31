extends TestCase
## Rafts and towers in the water while the enemies are on the field (D-067).

## Coins for anything.
const RICH := 100000


## Whatever is placed, sold and eaten during a wave, every boat still arrives. The last waves
## have the beaver, who eats rafts, the walrus, who slides, and the Kraken.
func test_nobody_is_left_without_a_way() -> void:
	var content: Content = Content.load_default()
	var placed: int = 0
	for level: String in ["fjord_01", "fjord_02", "fjord_03"]:
		for wave: int in [4, 9, 12, 16, 19]:
			for match_seed: int in 2:
				placed += _storm(content, level, wave, match_seed)
	check(placed > 300, "%d things placed among the boats" % placed)


func _storm(content: Content, level: String, wave: int, match_seed: int) -> int:
	var where: String = "%s, wave %d, seed %d" % [level, wave + 1, match_seed]
	var simulation := Simulation.new(content, level, match_seed)
	var s: SimState = simulation.state
	s.hand = ["spearman", "little_kraken"] as Array[String]
	s.unlocked = s.hand.duplicate()
	s.waves_started = wave
	s.wave_enemies.resize(wave)
	s.phase = SimState.PHASE_INTERMISSION
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed * 100 + wave
	simulation.apply({"type": "start_wave"})
	var placed: int = 0
	var ticks: int = 0
	while s.has_enemies() and not s.is_over() and ticks < 12000:
		simulation.step(5)
		ticks += 5
		s.gold = RICH
		s.vikings.assign(content.vikings)
		# Later they must be let through.
		if ticks > 2000:
			continue
		for attempt: int in 3:
			if s.rafts.has(SimBazaar.EMPTY):
				SimBazaar.fill(s)
			var cell := Vector2i(rng.randi_range(0, s.grid.width - 1), rng.randi_range(0, s.grid.height - 1))
			var moves: Array[Dictionary] = [
				{"type": "place_raft", "raft": rng.randi_range(0, 2), "cell": cell, "rotation": rng.randi_range(0, 3)},
				{"type": "build", "tower": s.hand[rng.randi_range(0, 1)], "cell": cell}, {"type": "sell", "cell": cell},
			]
			var move: Dictionary = moves[rng.randi_range(0, 2)]
			if simulation.apply(move) == "" and move["type"] != "sell":
				placed += 1
		_check_boats(s, where)
	check(not s.has_enemies(), "%s: %d still here" % [where, s.enemies.size()])
	return placed


func _check_boats(s: SimState, where: String) -> void:
	for boat: Enemy in s.enemies:
		if boat.layer == Enemy.LAYER_FLYING or boat.holds != null or (boat.serpent != null and boat.part != Serpent.HEAD):
			continue
		var eats: bool = s.content.enemies[boat.type]["gnaws"] > 0.0
		if not s.grid.is_open_water(SimGrid.index(boat.cell)):
			check(false, "%s: %s stands on something at %s" % [where, boat.type, boat.cell])
		if boat.act == SimActs.SLIDE:
			continue
		var cells: Array[Vector2i] = SimGrid.route(boat.way, boat.next)
		if cells.is_empty() or not s.grid.shore.has(cells[-1]):
			check(false, "%s: %s has no way from %s" % [where, boat.type, boat.next])
		if not eats and cells.any(func(cell: Vector2i) -> bool: return not s.grid.is_open_water(SimGrid.index(cell))):
			check(false, "%s: the way of %s is shut" % [where, boat.type])


func _lab(map_boat: Vector2, type: String = "skiff") -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	lab.state.gold = RICH
	lab.state.rafts.assign(["single", "duo", "bend"])
	return [lab, Laboratory.add_enemy(lab, type, map_boat)]


func test_not_on_top_of_a_boat() -> void:
	var scene: Array = _lab(Vector2(4.5, 3.5))
	var lab: Simulation = scene[0]
	lab.step(3)
	var boat: Enemy = scene[1]
	for cell: Vector2i in [boat.cell, boat.next]:
		equal(lab.check({"type": "place_raft", "raft": 0, "cell": cell, "rotation": 0}), "enemy_in_the_way", "at %s" % cell)
	equal(lab.check({"type": "place_raft", "raft": 0, "cell": boat.next + Vector2i(0, 2), "rotation": 0}), "", "further on")


func test_a_flier_does_not_mind() -> void:
	var scene: Array = _lab(Vector2(4.5, 3.5), "hel_raven")
	equal(scene[0].check({"type": "place_raft", "raft": 0, "cell": Vector2i(4, 3), "rotation": 0}), "", "under it")


func test_a_boat_goes_around_a_new_raft() -> void:
	var scene: Array = _lab(Vector2(4.5, 3.5))
	var lab: Simulation = scene[0]
	var boat: Enemy = scene[1]
	lab.step(3)
	var ahead: Vector2i = SimGrid.route(boat.way, boat.next)[2]
	var left: float = boat.remaining
	equal(lab.apply({"type": "place_raft", "raft": 0, "cell": ahead, "rotation": 0}), "", "placed")
	check(not SimGrid.route(boat.way, boat.next).has(ahead) and boat.remaining >= left, "a longer way around")
	equal(lab.check({"type": "undo"}), "nothing_to_undo", "it stays")


## The wave going on is a gift: a slab lasts as many whole waves as the others.
func test_a_slab_placed_during_a_wave() -> void:
	var simulation := Simulation.new(Content.load_default(), "fjord_02", 1)
	var s: SimState = simulation.state
	s.gold = RICH
	simulation.apply({"type": "start_wave"})
	simulation.step(5)
	for move: Dictionary in simulation.legal_moves():
		if move["type"] == "place_raft":
			simulation.apply(move)
			break
	equal(s.slabs.get(0, 0), s.level["raft_waves"] + 1, "waves left")
	SimIce.wave_over(s)
	equal(s.slabs[0], s.level["raft_waves"], "after this one")


func test_the_beaver_stops_eating_a_raft_that_goes_away() -> void:
	var simulation := Simulation.new(Content.load_default(), "fjord_01", 1, {"loadout": Loadout.from_data({"nodes": {"njords_beard": 1}})})
	var s: SimState = simulation.state
	s.boons.raft_refund = 0.5
	s.phase = SimState.PHASE_LAB
	s.gold = RICH
	s.rafts.assign(["single", "single", "single"])
	var beaver: Enemy = SimWaves.create_enemy(s, "king_beaver")
	beaver.cell = s.grid.entries[0]
	beaver.next = beaver.cell
	beaver.pos = SimGrid.center(beaver.cell)
	SimWaves.enter(s, beaver)
	simulation.step(3)
	var ahead: Vector2i = SimGrid.NO_CELL
	for cell: Vector2i in SimGrid.route(beaver.way, beaver.next).slice(2):
		if simulation.apply({"type": "place_raft", "raft": 0, "cell": cell, "rotation": 0}) == "":
			ahead = cell
			break
	check(ahead != SimGrid.NO_CELL, "a bait on its way")
	for i: int in 2000:
		simulation.step()
		if beaver.act == SimActs.GNAW:
			break
	equal(beaver.act, SimActs.GNAW, "it eats")
	equal(simulation.apply({"type": "remove_raft", "cell": ahead}), "", "taken away")
	var left: float = beaver.remaining
	simulation.step(60)
	check(beaver.act == "" and beaver.remaining < left, "it goes on")


## The entry still has a way, the boat in the bay would not.
func test_a_boat_is_never_shut_in() -> void:
	var map: Array = ["....E....", "XXX......", "..X......", "X.X......", "X.X......", "X.X......", ".........", ".........", "SSSSSSSSS"]
	var lab: Simulation = Laboratory.create(content_with(), 1, map)
	lab.state.gold = RICH
	lab.state.rafts.assign(["single", "duo", "bend"])
	var raft: Dictionary = {"type": "place_raft", "raft": 0, "cell": Vector2i(1, 5), "rotation": 0}
	equal(lab.check(raft), "", "nobody inside")
	var boat: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(1.5, 2.5))
	equal(lab.check(raft), "raft_blocks_path", "somebody inside")
	while boat.cell.y < 7:
		lab.step()
	equal(lab.check(raft), "", "gone out")
