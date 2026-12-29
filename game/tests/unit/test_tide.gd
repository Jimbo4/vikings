extends TestCase
## Sacred Oak, War Horn, Laguz and the Tide of Thor.

const TOWER_CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)


func _lab() -> Simulation:
	return Laboratory.create(content_with(), 1)


func test_towers_and_rune_come_only_with_their_nodes() -> void:
	var content: Content = Content.load_default()
	var plain := Loadout.new()
	equal([plain.owned(content, "tower").size(), plain.owned(content, "rune").size()], [7, 7], "without nodes")
	var grown: Loadout = Loadout.from_data({"nodes": {"sacred_oak": 1, "war_horn": 1, "laguz": 1}, "hand": ["sacred_oak", "war_horn", "catapult", "eagle_peak"]})
	equal([grown.owned(content, "tower").size(), grown.owned(content, "rune").size()], [9, 8], "with nodes")
	var simulation := Simulation.new(content, "fjord_01", 1, {"loadout": grown})
	equal(simulation.state.hand.slice(2, 4), ["sacred_oak", "war_horn"], "on the guardians")
	check(simulation.state.rune_pool.has("laguz"), "laguz can be offered")
	equal(simulation.check({"type": "build", "tower": "storm_totem", "cell": [3, 7]}), "unknown_tower", "left at home")


func test_oak_strikes_only_fliers() -> void:
	var lab: Simulation = _lab()
	Laboratory.add_tower(lab, "sacred_oak", TOWER_CELL)
	var boat: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0, "hp": 1000.0})
	var raven: Enemy = Laboratory.add_enemy(lab, "hel_raven", AHEAD, {"speed": 0.0, "hp": 1000.0})
	lab.step(80)
	check(raven.hp < 960.0 and boat.hp == 1000.0, "raven %s, boat %s" % [raven.hp, boat.hp])


func test_horn_strikes_and_pushes_everyone_in_range() -> void:
	var lab: Simulation = _lab()
	Laboratory.add_tower(lab, "war_horn", TOWER_CELL)
	var near: Array[Enemy] = []
	for x: float in [3.5, 4.5, 5.5]:
		near.append(Laboratory.add_enemy(lab, "skiff", Vector2(x, 5.5), {"speed": 0.1, "hp": 100.0}))
	var far: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 2.5), {"speed": 0.1, "hp": 100.0})
	var raven: Enemy = Laboratory.add_enemy(lab, "hel_raven", AHEAD, {"speed": 0.0, "hp": 100.0})
	lab.step(20)
	for enemy: Enemy in near:
		equal(enemy.hp, 90.0, "struck once")
		check(enemy.pos.y < 5.2, "pushed back: %s" % enemy.pos)
	equal([far.hp, raven.hp], [100.0, 100.0], "too far and too high")


func test_pushes_go_back_along_the_route_and_get_shorter() -> void:
	var simulation := Simulation.new(content_with(), "fjord_01", 1)
	simulation.apply({"type": "start_wave"})
	simulation.step(160)
	var enemy: Enemy = simulation.state.enemies[0]
	var lengths: Array[float] = []
	for i: int in 3:
		var before: float = enemy.remaining
		SimMovement.push(simulation.state, enemy, 1.0, true)
		SimMovement.push(simulation.state, enemy, 1.0, true)
		while enemy.push_left > 0.0:
			simulation.step()
		lengths.append(enemy.remaining - before)
		check(simulation.state.grid.is_open_water(SimGrid.index_at(enemy.pos)), "still on the water")
		enemy.push_rest = 0
	check(is_equal_approx(lengths[0], 1.0) and is_equal_approx(lengths[1], 0.75) and lengths[2] < 0.6, "lengths %s" % [lengths])
	var left: float = enemy.remaining
	simulation.step(20)
	check(enemy.remaining < left, "it sails on")


func test_nobody_is_held_back_for_ever() -> void:
	var content: Content = content_with()
	for type: String in ["shield_ship", "hel_raven"]:
		var lab: Simulation = Laboratory.create(content, 1)
		for cell: Vector2i in [Vector2i(3, 6), Vector2i(5, 6), Vector2i(3, 8), Vector2i(5, 8)]:
			Laboratory.add_tower(lab, "war_horn" if type == "shield_ship" else "spearman", cell, ["laguz", "laguz"], 3)
		var enemy: Enemy = Laboratory.add_enemy(lab, type, Vector2(4.5, 1.5), {"hp": 1000000.0})
		lab.step(1600)
		check(not enemy.alive, "%s is still at %s" % [type, enemy.pos])


func test_laguz_wets_for_the_next_hit() -> void:
	var lab: Simulation = _lab()
	Laboratory.add_tower(lab, "spearman", TOWER_CELL, ["laguz", "isa"])
	var enemy: Enemy = Laboratory.add_enemy(lab, "shield_ship", AHEAD, {"speed": 0.0, "hp": 1000.0})
	while enemy.chill_ticks == 0:
		lab.step()
	check(enemy.wet_ticks > 0 and enemy.frozen_ticks == 0, "the first hit wets and chills")
	lab.step(20)
	check(count_events(lab.take_events(), "reaction", {"reaction": "flash_freeze"}) > 0, "the second one freezes")


func test_tide_of_thor_runs_farther_on_water() -> void:
	var struck: Array[int] = []
	for runes: Array in [["thurisaz"], ["thurisaz", "laguz"]]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, "spearman", TOWER_CELL, runes)
		Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0, "hp": 1000.0})
		for x: float in [2.4, 6.6]:
			Laboratory.add_enemy(lab, "skiff", Vector2(x, 4.7), {"speed": 0.0, "hp": 1000.0})
		lab.step(20)
		struck.append(count_events(lab.take_events(), "damage", {"source": "conduct"}))
	check(struck[0] == 0 and struck[1] > 0, "boats reached: %s" % [struck])
