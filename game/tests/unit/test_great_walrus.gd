extends TestCase
## The final boss of the second level (D-056): straight water helps him, bends stop him.

const POOL: Array[String] = [
	"XXXXEXXXX", "X.......X", "X.......X", "X.......X", "X.......X", "X.......X", "X.......X", "XXX....SX",
]


func _lab(map: Array = POOL, rafts: Array[Array] = []) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1, map)
	for i: int in rafts.size():
		var cells: Array[Vector2i] = []
		cells.assign(rafts[i])
		lab.state.grid.place_raft(i, cells)
		lab.state.slabs[i] = 4
	return [lab, Laboratory.add_enemy(lab, "great_walrus", Vector2(4.5, 0.5), {"speed": 1.0, "hp": 1.0e9})]


## What it does until it arrives, one after the other, and all the events.
func _travel(lab: Simulation, walrus: Enemy) -> Array:
	var acts: Array[String] = []
	var events: Array[Dictionary] = []
	for i: int in 6000:
		lab.step()
		events.append_array(lab.take_events())
		if not walrus.alive:
			return [acts, events]
		if walrus.act != "" and (acts.is_empty() or acts[-1] != walrus.act):
			acts.append(walrus.act)
		check(lab.state.grid.is_open_water(SimGrid.index_at(walrus.pos)) or walrus.pos.y < 0.0, "on land at %s" % walrus.pos)
	check(false, "it never arrives")
	return [acts, events]


func test_it_aims_slides_and_stays_stunned() -> void:
	var scene: Array = _lab()
	var walrus: Enemy = scene[1]
	var since: Dictionary[String, int] = {}
	for i: int in 400:
		scene[0].step()
		if walrus.act != "" and not since.has(walrus.act):
			since[walrus.act] = scene[0].state.tick
		if since.has(SimActs.STUN) and walrus.act == "":
			since["done"] = scene[0].state.tick
			break
	equal([since[SimActs.SLIDE] - since[SimActs.AIM], since["done"] - since[SimActs.STUN]], [20, 60], "a second to aim, three stunned")
	check(since[SimActs.STUN] - since[SimActs.SLIDE] < 30, "fast")


func test_a_slab_stops_it_and_cracks() -> void:
	var slab: Array = [Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5)]
	var scene: Array = _lab(POOL, [slab])
	var lab: Simulation = scene[0]
	var walrus: Enemy = scene[1]
	walrus.act_wait = 1000
	while walrus.act != SimActs.STUN:
		lab.step()
	equal([walrus.cell, lab.state.slabs[0]], [Vector2i(4, 4), 1], "stopped before it, and it cracks")
	equal(count_events(lab.take_events(), "crashed", {"slab": true}), 1, "with a bang")
	lab.step(60)
	check(walrus.alive and walrus.act == "", "and it goes on")


func test_ice_holds_the_aim() -> void:
	var scene: Array = _lab()
	scene[1].act_wait = 1000
	while scene[1].act != SimActs.AIM:
		scene[0].step()
	SimEffects.freeze(scene[0].state, scene[1])
	var left: int = scene[1].act_ticks
	scene[0].step(10)
	equal([scene[1].act, scene[1].act_ticks], [SimActs.AIM, left], "frozen, it cannot start")


## In the real level, with slabs anywhere and from every way: it always arrives.
func test_it_always_reaches_the_shore_of_its_level() -> void:
	var content: Content = Content.load_default()
	var crashes: int = 0
	for match_seed: int in 12:
		var simulation := Simulation.new(content, "fjord_02", match_seed)
		var s: SimState = simulation.state
		s.gold = 1000
		var rng := RandomNumberGenerator.new()
		rng.seed = match_seed
		simulation.apply({"type": "build", "tower": "spearman", "cell": Vector2i(1, 5)})
		for i: int in match_seed:
			var moves: Array[Dictionary] = simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "place_raft")
			if moves.is_empty():
				break
			simulation.apply(moves[rng.randi_range(0, moves.size() - 1)])
		s.towers.clear()
		s.phase = SimState.PHASE_LAB
		var walrus: Enemy = SimWaves.create_enemy(s, "great_walrus")
		SimWaves._choose_way(s, walrus, [rng.randf(), 0.0])
		walrus.pos = SimGrid.center(walrus.cell)
		walrus.next = walrus.cell
		SimWaves.enter(s, walrus)
		var trip: Array = _travel(simulation, walrus)
		crashes += count_events(trip[1], "crashed")
		equal(count_events(trip[1], "enemy_leaked"), 1, "seed %d" % match_seed)
	check(crashes >= 12, "%d crashes in 12 trips" % crashes)
