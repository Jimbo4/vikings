extends TestCase

const DIAGONAL: Array[String] = [
	"XXX.E.XXX", "X.......X", "X.......X", "X.......X", "X.......X", "X.......X",
	"X.......X", "X.......X", "X.......X", "X.......X", "X.......X", "XXX.S.XXX",
]


## G-02: compares the route with an independent search on random maps.
func test_routes_are_the_shortest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for round_index: int in 60:
		var map: Array[String] = []
		for y: int in SimGrid.HEIGHT:
			var row: String = ""
			for x: int in SimGrid.WIDTH:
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
	for y: int in SimGrid.HEIGHT - size + 1:
		for x: int in SimGrid.WIDTH - size + 1:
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
		var simulation := Simulation.new(content, "fjord_01", match_index)
		simulation.state.gold = 100000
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
	var content: Content = content_with({"rules.raft_costs": [10, 20, 30, 40], "rules.raft_cost_growth": 0.5})
	var simulation := Simulation.new(content, "fjord_01", 5)
	var s: SimState = simulation.state
	equal(s.rafts, Simulation.new(content, "fjord_01", 5).state.rafts, "same seed, same shapes")
	s.rafts.assign(["duo", "single", "bend"])
	equal([simulation.raft_cost(0), simulation.raft_cost(1), simulation.raft_cost(2)], [20, 10, 30], "prices")
	equal(simulation.apply({"type": "place_raft", "raft": 1, "cell": [4, 0], "rotation": 0}), "raft_reserved_cell", "refused")
	equal(s.gold, 150, "gold after a refusal")
	equal(simulation.apply({"type": "place_raft", "raft": 1, "cell": [4, 4], "rotation": 0}), "", "bought")
	equal(s.gold, 140, "gold after the purchase")
	equal([s.rafts.size(), s.rafts[0], s.rafts[2]], [3, "duo", "bend"], "only the bought shape changes")
	equal(simulation.raft_cost(0), 30, "the next one costs more")
	s.gold = 29
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [2, 4], "rotation": 0}), "not_enough_gold", "too expensive")


func test_hand_never_has_three_equal_shapes() -> void:
	var content: Content = content_with({"levels.fjord_01.rafts": ["single", "duo"]})
	for match_seed: int in 50:
		var simulation := Simulation.new(content, "fjord_01", match_seed)
		simulation.state.gold = 100000
		for cell: Array in [[4, 4], [2, 4], [6, 4], [4, 9]]:
			simulation.apply({"type": "place_raft", "raft": 0, "cell": cell, "rotation": 0})
			equal(simulation.state.rafts.size(), 3, "hand")
			check(simulation.state.rafts.count("single") in [1, 2], "hand %s" % [simulation.state.rafts])


## G-19: boats never slip between two rafts that touch by a corner.
func test_corner_contact_closes_the_passage() -> void:
	var grid := SimGrid.new(DIAGONAL)
	var wall: Array[Vector2i] = []
	for x: int in range(1, 8):
		wall.append(Vector2i(x, 5 if x < 4 else 6))
	check(not grid.has_route(1, grid.with_raft(wall)), "a boat moved diagonally")


func test_rafts_need_an_empty_field() -> void:
	var simulation := Simulation.new(content_with(), "fjord_01", 1)
	var raft: Dictionary = {"type": "place_raft", "raft": 0, "cell": [4, 4], "rotation": 0}
	equal(simulation.check(raft), "", "before the first wave")
	simulation.apply({"type": "start_wave"})
	equal(simulation.check(raft), "enemies_on_field", "wave called, nobody in sight yet")
	simulation.step(40)
	equal(simulation.check(raft), "enemies_on_field", "enemies in sight")


func test_boats_follow_the_route_and_fliers_go_straight() -> void:
	var content: Content = content_with({"levels.fjord_01.waves": [{"bonus": 0, "groups": [
		{"enemy": "skiff", "count": 1, "interval": 1.0}, {"enemy": "hel_raven", "count": 1, "interval": 1.0},
	]}], "levels.fjord_01.rune_offers_after_waves": []})
	var simulation := Simulation.new(content, "fjord_01", 1)
	var route: Array = simulation.routes()[0]
	simulation.apply({"type": "start_wave"})
	var visited: Array[Vector2i] = []
	while not simulation.is_over():
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			if enemy.type == "skiff" and (visited.is_empty() or visited[-1] != enemy.cell):
				visited.append(enemy.cell)
			elif enemy.type == "hel_raven":
				check(absf(enemy.pos.x - 4.5) < 0.001, "the raven left the straight line")
	equal(visited, route.slice(0, visited.size()), "cells crossed")
	check(visited.size() >= route.size() - 1, "the boat stopped early")
