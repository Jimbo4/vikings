extends TestCase
## The final boss of the first level (D-056): empty rafts are a bait, those with a tower a wall.

## Two passages: the left one is on the shortest way.
const CHANNELS: Array[String] = [
	"XXXE..XXX", "X.......X", "X.......X", "XXX.XXX.X", "XXX.XXX.X", "X.......X", "X.......X", "XXXS..XXX",
]
const STRAIT: Array[Vector2i] = [Vector2i(3, 3), Vector2i(3, 4)]


func _lab(rafts: Array[Array]) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1, CHANNELS)
	for i: int in rafts.size():
		var cells: Array[Vector2i] = []
		cells.assign(rafts[i])
		lab.state.grid.place_raft(i, cells)
	return [lab, Laboratory.add_enemy(lab, "king_beaver", Vector2(3.5, 0.5), {"speed": 1.0, "hp": 1.0e9})]


## Ticks to the shore, and the events on the way.
func _travel(lab: Simulation, beaver: Enemy, meanwhile: Callable = func() -> void: pass) -> Array:
	var events: Array[Dictionary] = []
	for i: int in 2000:
		lab.step()
		meanwhile.call()
		events.append_array(lab.take_events())
		if not beaver.alive:
			return [i, events]
	check(false, "it never arrives")
	return [0, events]


func test_it_stops_four_seconds_for_a_raft_and_goes_on() -> void:
	var free: Array = _lab([])
	var alone: int = _travel(free[0], free[1])[0]
	var scene: Array = _lab([STRAIT])
	var lab: Simulation = scene[0]
	var trip: Array = _travel(lab, scene[1])
	check(trip[0] - alone in range(80, 83), "four seconds more, and the same way: %d" % (trip[0] - alone))
	equal([count_events(trip[1], "gnawing"), count_events(trip[1], "raft_eaten", {"cells": STRAIT})], [1, 1], "one meal, whole")
	check(lab.state.grid.is_open_water(SimGrid.index(STRAIT[0])), "the passage is open for everybody")


func test_ice_makes_the_meal_longer() -> void:
	var scene: Array = _lab([STRAIT])
	while scene[1].act != SimActs.GNAW:
		scene[0].step()
	scene[0].step(20)
	SimEffects.freeze(scene[0].state, scene[1])
	var left: int = scene[1].act_ticks
	scene[0].step(10)
	equal(scene[1].act_ticks, left, "frozen, it does not chew")


func test_it_leaves_rafts_with_a_tower_alone() -> void:
	var scene: Array = _lab([STRAIT])
	var lab: Simulation = scene[0]
	Laboratory.add_tower(lab, "spearman", STRAIT[1])
	var beaver: Enemy = SimWaves.create_enemy(lab.state, "king_beaver")
	SimWaves._choose_way(lab.state, beaver, [0.0, 0.0])
	check(not SimGrid.route(beaver.way, beaver.cell).has(STRAIT[0]) and SimGrid.route(beaver.way, beaver.cell).has(Vector2i(7, 3)), "it takes the long way")


func test_a_tower_built_at_the_last_moment_sends_it_round() -> void:
	var scene: Array = _lab([STRAIT])
	var lab: Simulation = scene[0]
	var beaver: Enemy = scene[1]
	var build: Callable = func() -> void:
		if beaver.act == SimActs.GNAW and lab.state.towers.is_empty():
			Laboratory.add_tower(lab, "spearman", STRAIT[1])
	var trip: Array = _travel(lab, beaver, build)
	equal([count_events(trip[1], "gnawing"), count_events(trip[1], "raft_eaten")], [1, 0], "the meal is over")
	check(lab.state.grid.has_raft(STRAIT[0]), "the raft is still there")


## In the real level, with rafts anywhere: it always arrives.
func test_it_always_finds_a_way_in_its_level() -> void:
	var content: Content = Content.load_default()
	var eaten: int = 0
	for match_seed: int in 12:
		var simulation := Simulation.new(content, "fjord_01", match_seed)
		var s: SimState = simulation.state
		s.gold = 1000
		var rng := RandomNumberGenerator.new()
		rng.seed = match_seed
		simulation.apply(simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "build")[0])
		check(s.towers.size() == 1, "rafts come after the first tower")
		for i: int in 14:
			var moves: Array[Dictionary] = simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "place_raft")
			if moves.is_empty():
				break
			simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
			if i % 3 == 0:
				var cells: Array[Vector2i] = s.grid.raft_cells(s.rafts_bought - 1)
				simulation.apply({"type": "build", "tower": "spearman", "cell": cells[0]})
		s.phase = SimState.PHASE_LAB
		var beaver: Enemy = SimWaves.create_enemy(s, "king_beaver")
		SimWaves._choose_way(s, beaver, [0.0, 0.0])
		beaver.pos = SimGrid.center(beaver.cell)
		beaver.next = beaver.cell
		beaver.hp = 1.0e9
		SimWaves.enter(s, beaver)
		eaten += count_events(_travel(simulation, beaver)[1], "raft_eaten")
	check(eaten > 0, "some raft is on its way")
