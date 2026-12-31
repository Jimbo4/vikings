extends TestCase

const Straits := preload("res://tools/straits.gd")

const SPEARMAN_REACH := 2.5
const DIAGONAL: Array[String] = [
	"XXX.E.XXX", "X.......X", "X.......X", "X.......X", "X.......X", "X.......X",
	"X.......X", "X.......X", "X.......X", "X.......X", "X.......X", "XXX.S.XXX",
]

## Two islands, one below the other, each with a passage on both sides.
const ISLANDS: Array[String] = [
	"XXXX.E.XXXX", "XXXX...XXXX", "XXX.....XXX", "XR.......RX", "X...XXX...X", "R..RXXXR..R", "R...RRR...R", "RR.......RR",
	"RRRR....RRR", "XRRRR....RR", "RRR.......R", "RR...RR...R", "R...RRR..RR", "XRR.....RRX", "XXXR.S.RXXX",
]


## G-02: compares the route with an independent search on random maps.
func test_routes_are_the_shortest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for round_index: int in 60:
		var map: Array[String] = []
		for y: int in 12:
			var row: String = ""
			for x: int in 9:
				row += "X" if rng.randf() < 0.25 else "."
			map.append(row)
		map[0][4] = "E"
		map[11][4] = "S"
		var grid := SimGrid.new(map)
		for size: int in [1, 2]:
			var expected: int = _slow_distance(map, Vector2i(4, 0), size)
			var route: Array[Vector2i] = SimGrid.route(grid.field(size), Vector2i(4, 0))
			equal(route.size() - 1, expected, "map %d size %d" % [round_index, size])
			for i: int in range(1, route.size()):
				var gap: Vector2i = (route[i] - route[i - 1]).abs()
				equal(gap.x + gap.y, 1, "step length")


## Repeated relaxation, on purpose different from the search used by the game.
func _slow_distance(map: Array[String], start: Vector2i, size: int) -> int:
	var distance: Dictionary[Vector2i, int] = {}
	for y: int in map.size() - size + 1:
		for x: int in map[0].length() - size + 1:
			var symbols: String = ""
			for dy: int in size:
				symbols += map[y + dy].substr(x, size)
			if not symbols.contains("X"):
				distance[Vector2i(x, y)] = 0 if symbols.contains("S") else 9999
	var changed := true
	while changed:
		changed = false
		for cell: Vector2i in distance:
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if distance.get(cell + side, 9999) + 1 < distance[cell]:
					distance[cell] = distance[cell + side] + 1
					changed = true
	return distance[start] if distance.get(start, 9999) < 9999 else -1


## G-03: whatever is placed, boats keep a route and the preview tells the truth.
func test_random_rafts_never_close_the_route() -> void:
	var content: Content = content_with()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var refused: int = 0
	for match_index: int in 80:
		var simulation := Simulation.new(content, TEST_LEVEL, match_index)
		simulation.state.gold = 100000
		simulation.apply({"type": "build", "tower": "spearman", "cell": [1, 1]})
		for attempt: int in 25:
			var command: Dictionary = {
				"type": "place_raft", "raft": rng.randi_range(0, 2), "rotation": rng.randi_range(0, 3),
				"cell": Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 11)),
			}
			var preview: Dictionary = simulation.preview_raft(command["raft"], command["cell"], command["rotation"])
			var before: int = simulation.state_hash()
			equal(simulation.apply(command), preview["error"], "preview error")
			if preview["error"] == "":
				equal(simulation.routes(), preview["routes"], "preview route")
			else:
				refused += 1 if preview["error"] == "raft_blocks_path" else 0
				equal(simulation.state_hash(), before, "a refused raft changed the match")
			check(simulation.routes()[0].size() > 0, "no route")
	check(refused > 0, "the test never tried to close the route")


## G-03: bought shapes are paid and replaced; refused ones cost nothing.
func test_rafts_are_bought_and_drawn_again() -> void:
	var content: Content = content_with()
	var simulation := Simulation.new(content, TEST_LEVEL, 5)
	var s: SimState = simulation.state
	equal(s.rafts, Simulation.new(content, TEST_LEVEL, 5).state.rafts, "same seed, same shapes")
	s.rafts.assign(["duo", "single", "bend"])
	equal([simulation.raft_cost(0), simulation.raft_cost(1), simulation.raft_cost(2)], [3, 2, 4], "prices")
	s.gold = 15
	equal(simulation.apply({"type": "place_raft", "raft": 1, "cell": [4, 0], "rotation": 0}), "raft_reserved_cell", "refused")
	equal(s.gold, 15, "gold after a refusal")
	equal(simulation.apply({"type": "place_raft", "raft": 1, "cell": [4, 4], "rotation": 0}), "", "bought")
	equal(s.gold, 13, "gold after the purchase")
	equal(s.rafts, ["duo", "", "bend"] as Array[String], "only the bought shape goes")
	equal(simulation.raft_cost(0), 3, "the next one costs the same")
	s.gold = 1
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [2, 4], "rotation": 0}), "not_enough_gold", "too expensive")


## The first move is free (D-066): who spends it all on rafts takes the last one back, and
## can call the wave anyway.
func test_a_raft_as_the_first_move() -> void:
	var content: Content = Content.load_default()
	for level: String in ["fjord_01", "fjord_02", "fjord_03"]:
		for difficulty: String in content.levels[level]["difficulties"]:
			var where: String = "%s %s" % [level, difficulty]
			var simulation := Simulation.new(content, level, 3, {"difficulty": difficulty})
			var s: SimState = simulation.state
			var before: int = 0
			while true:
				var moves: Array[Dictionary] = simulation.legal_moves().filter(func(move: Dictionary) -> bool: return move["type"] == "place_raft")
				if moves.is_empty():
					break
				before = s.gold
				equal(simulation.apply(moves[0]), "", where)
			check(s.rafts_bought > 0 and s.towers.is_empty(), where + ": rafts without a tower")
			equal(simulation.apply({"type": "undo"}), "", where + ": taken back")
			equal(s.gold, before, where + ": coins back")
			equal(simulation.apply({"type": "start_wave"}), "", where + ": the wave starts")


func test_hand_never_has_three_equal_shapes() -> void:
	var content: Content = content_with({"levels.test.rafts": ["single", "duo"]})
	for match_seed: int in 50:
		var simulation := Simulation.new(content, TEST_LEVEL, match_seed)
		for wave: int in 4:
			simulation.state.rafts.clear()
			SimBazaar.fill(simulation.state)
			equal(simulation.state.rafts.size(), 3, "hand")
			check(simulation.state.rafts.count("single") in [1, 2], "hand %s" % [simulation.state.rafts])


## G-19: boats never slip between two rafts that touch by a corner.
func test_corner_contact_closes_the_passage() -> void:
	var grid := SimGrid.new(DIAGONAL)
	var wall: Array[Vector2i] = []
	for x: int in range(1, 8):
		wall.append(Vector2i(x, 5 if x < 4 else 6))
	check(not grid.has_route(1, grid.with_raft(wall)), "a boat moved diagonally")


## Whatever the seed, also after every purchase and with a longer hand.
func test_a_small_raft_is_always_in_hand() -> void:
	var content: Content = content_with()
	var shapes: Dictionary = {}
	for match_seed: int in 500:
		for nodes: Dictionary in [{}, {"carpenters_eye": 1}]:
			var simulation := Simulation.new(content, TEST_LEVEL, match_seed, {"loadout": Loadout.from_data({"nodes": nodes})})
			var s: SimState = simulation.state
			for turn: int in 12:
				var small: int = s.rafts.filter(func(type: String) -> bool: return content.rafts[type]["cells"].size() <= 2).size()
				if small == 0 or s.rafts.size() != 3 + nodes.size():
					check(false, "seed %d, turn %d: %s" % [match_seed, turn, s.rafts])
				for type: String in s.rafts:
					shapes[type] = true
				# The small one goes first: the worst case.
				var bought: int = s.rafts.find_custom(func(type: String) -> bool: return content.rafts[type]["cells"].size() <= 2) if turn % 2 == 0 else turn % s.rafts.size()
				s.rafts.remove_at(bought)
				SimBazaar.fill(s)
	equal(shapes.size(), content.rafts.size(), "every shape still comes")


func test_rafts_need_an_empty_field() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	var raft: Dictionary = {"type": "place_raft", "raft": 0, "cell": [4, 4], "rotation": 0}
	simulation.apply({"type": "build", "tower": "spearman", "cell": [1, 1]})
	equal(simulation.check(raft), "", "before the first wave")
	simulation.apply({"type": "start_wave"})
	equal(simulation.check(raft), "enemies_on_field", "wave called, nobody in sight yet")
	simulation.step(40)
	equal(simulation.check(raft), "enemies_on_field", "enemies in sight")


## G-02: boats keep to the route they chose, fliers to their line.
func test_boats_follow_their_route_and_fliers_go_straight() -> void:
	var content: Content = content_with({"levels.test.waves": [{"bonus": 0, "groups": [
		{"enemy": "skiff", "count": 5, "interval": 1.0}, {"enemy": "hel_raven", "count": 4, "interval": 1.0},
	]}]})
	var simulation := Simulation.new(content, TEST_LEVEL, 1)
	var routes: Array[Array] = simulation.routes()
	simulation.apply({"type": "start_wave"})
	var visited: Dictionary[int, Array] = {}
	var starts: Dictionary[int, Vector2] = {}
	while not simulation.is_over():
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			if enemy.type == "hel_raven":
				var line: Vector2 = enemy.landing - starts.get_or_add(enemy.id, enemy.pos)
				check(absf(line.normalized().cross(enemy.pos - starts[enemy.id])) < 0.01, "a raven left its line")
			elif visited.get_or_add(enemy.id, []).is_empty() or visited[enemy.id][-1] != enemy.cell:
				visited[enemy.id].append(enemy.cell)
	equal([visited.size(), starts.size()], [5, 4], "enemies")
	for crossed: Array in visited.values():
		check(routes.any(func(route: Array) -> bool: return crossed.size() >= route.size() - 1 and crossed == route.slice(0, crossed.size())), "cells crossed: %s" % [crossed])


## G-02: on the real maps every side of every island is used by a quarter of the boats,
## and no route is much longer than the shortest.
func test_every_passage_is_used() -> void:
	var content: Content = Content.load_default()
	for id: String in content.levels:
		var simulation := Simulation.new(content, id, 1)
		var grid: SimGrid = simulation.state.grid
		var routes: Array[Array] = simulation.routes()
		check(routes.size() >= 2 and routes[-1].size() - 1 <= 1.5 * (routes[0].size() - 1), "%s: lengths %s" % [id, routes.map(func(route: Array) -> int: return route.size())])
		var used: Dictionary[Vector2i, int] = {}
		for i: int in 400:
			var boat: Enemy = SimWaves.create_enemy(simulation.state, "skiff")
			# Every chance once, and not a draw: some passages are used by a quarter exactly.
			SimWaves._choose_way(simulation.state, boat, [(i + 0.5) / 400.0, 0.0])
			for cell: Vector2i in SimGrid.route(boat.way, boat.cell):
				used[cell] = used.get(cell, 0) + 1
		# In a row with land in the middle, each stretch of water that leads somewhere.
		for y: int in grid.height:
			var sides: Array[int] = [0]
			for x: int in grid.width:
				if not grid.is_open_water(SimGrid.index(Vector2i(x, y))):
					sides.append(0)
				sides[-1] = maxi(sides[-1], used.get(Vector2i(x, y), 0))
			for count: int in sides:
				check(count == 0 or count >= 100, "%s, row %d: %s boats of 400" % [id, y, sides])


func test_routes_change_with_the_seed_and_with_the_rafts() -> void:
	var content: Content = content_with({"levels.fjord_01.map": ISLANDS, "levels.fjord_01.entry_waves": []})
	var chosen: Array = [1, 1, 2].map(func(match_seed: int) -> Array:
		var simulation := Simulation.new(content, "fjord_01", match_seed)
		return range(20).map(func(wave: int) -> float: return SimWaves.luck_of(simulation.state, wave, "groups").randf()))
	check(chosen[0] == chosen[1] and chosen[0] != chosen[2], "same seed, same routes")
	var simulation := Simulation.new(content, "fjord_01", 1)
	var s: SimState = simulation.state
	equal(simulation.routes().size(), 4, "two islands, two sides each")
	s.grid.place_raft(0, [Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6)] as Array[Vector2i])
	equal(simulation.routes().size(), 2, "the left side of the first one is closed")
	for i: int in 40:
		var boat: Enemy = SimWaves.create_enemy(s, "skiff")
		SimWaves._choose_way(s, boat, [i / 40.0, 0.0])
		check(not SimGrid.route(boat.way, boat.cell).any(func(cell: Vector2i) -> bool: return cell.y == 6 and cell.x < 4), "nobody goes there")
	s.grid.place_raft(1, [Vector2i(6, 9)] as Array[Vector2i])
	check(simulation.routes().size() > 2, "a raft in the middle of the water is an island too")


## G-29: in the first two levels one small raft in the right place sends the boats of an
## entry a long way round.
func test_small_rafts_close_straits() -> void:
	var content: Content = Content.load_default()
	for level: String in ["fjord_01", "fjord_02"]:
		var found: Array[Dictionary] = Straits.straits(SimGrid.new(content.levels[level]["map"]), 0.4)
		check(found.any(func(strait: Dictionary) -> bool: return strait["cells"].size() == 1), "%s: no strait" % level)


## D-061: no group of towers of the first grade covers every way of two entries, not even
## where they come together: whatever the spot, without the water around it only one entry
## at most is cut off from the shore.
func test_no_spot_covers_every_way() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var grid := SimGrid.new(content.levels[level]["map"])
		check(grid.entries.size() >= 2 and grid._landings(grid.shore).size() == 2, "%s: entries and landings" % level)
		for y: int in grid.height:
			for x: int in grid.width:
				var spot := Vector2i(x, y)
				if not grid.is_buildable(spot) and (grid.is_deep(SimGrid.index(spot)) or not grid.is_open_water(SimGrid.index(spot))):
					continue
				var covered: Array[Vector2i] = []
				for i: int in SimGrid.CELLS:
					if Vector2(SimGrid.cell_of(i)).distance_to(Vector2(spot)) <= SPEARMAN_REACH:
						covered.append(SimGrid.cell_of(i))
				var distance: PackedInt32Array = grid.compute_field(1, grid.with_raft(covered))
				var cut: Array = grid.entries.filter(func(entry: Vector2i) -> bool: return distance[SimGrid.index(entry)] < 0)
				check(cut.size() <= 1, "%s: from %s nobody passes unseen" % [level, spot])


## Two landings far apart: each has ways of its own.
func test_boats_use_every_landing() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var grid := SimGrid.new(content.levels[level]["map"])
		for entry: int in grid.entries.size():
			var sides: Dictionary[bool, bool] = {}
			for way: PackedInt32Array in grid.ways(1, entry):
				for cell: Vector2i in grid.shore:
					if way[SimGrid.index(cell)] == 0:
						sides[cell.x > 5] = true
			equal(sides.size(), 2, "%s, entry %d" % [level, entry])
