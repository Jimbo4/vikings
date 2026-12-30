extends TestCase
## Spearman, Archer, Stone Idol and Storm Totem (D-038).

const CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)
const STILL: Dictionary = {"speed": 0.0, "hp": 1000.0, "armor": 0.0}


func _lab() -> Simulation:
	return Laboratory.create(content_with(), 1)


## G-23: no starting tower covers both altitudes.
func test_starting_towers_reach_one_altitude_each() -> void:
	for type: String in ["spearman", "archer"]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, type, CELL)
		var boat: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD, STILL)
		var raven: Enemy = Laboratory.add_enemy(lab, "hel_raven", AHEAD, STILL)
		lab.step(100)
		equal([boat.hp < 1000.0, raven.hp < 1000.0], [type == "spearman", type == "archer"], type + " strikes boat and raven")


func test_idol_slows_who_it_stares_at() -> void:
	var lab: Simulation = _lab()
	Laboratory.add_tower(lab, "stone_idol", CELL)
	var seen: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 4.5), {"hp": 1000.0})
	var free: Enemy = Laboratory.add_enemy(_lab(), "skiff", Vector2(4.5, 4.5), {"hp": 1000.0})
	lab.step(2)
	check(seen.has_status("slowed") and seen.hp < 1000.0, "at once")
	var start: Vector2 = seen.pos
	lab.step(10)
	var share: float = start.distance_to(seen.pos) / (seen.speed * 10.0)
	check(absf(share - 0.65) < 0.01, "speed kept: %.2f" % share)
	equal(free.slow_ticks, 0, "who is not seen")
	lab.apply({"type": "sell", "cell": CELL})
	lab.step(30)
	check(not seen.has_status("slowed") and seen.slow == 0.0, "then it is over")


## The bolt starts from a boat and reaches the fliers by jumping.
func test_totem_bolt_jumps_farther_with_grade_and_rune() -> void:
	for case: Array in [[1, [], 3], [2, [], 4], [1, ["thurisaz"], 4]]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, "storm_totem", CELL, case[1], case[0])
		var ravens: Array[Enemy] = []
		Laboratory.add_enemy(lab, "hel_raven", Vector2(4.5, 5.5), STILL)
		lab.step(40)
		equal(count_events(lab.take_events(), "shot_fired"), 0, "a lonely flier is out of its reach")
		lab.state.enemies.clear()
		for i: int in 7:
			ravens.append(Laboratory.add_enemy(lab, "hel_raven" if i > 0 else "skiff", Vector2(4.5, 5.0 - i * 0.7), STILL))
		lab.step(1)
		var struck: Array = ravens.filter(func(enemy: Enemy) -> bool: return enemy.hp < 1000.0)
		equal(struck.size(), case[2], "enemies struck at grade %d with %s" % [case[0], case[1]])
		equal(count_events(lab.take_events(), "lightning"), case[2], "bolts in sight, from the totem too")


## Runes add to every way of attacking.
func test_new_towers_carry_the_runes() -> void:
	for type: String in ["spearman", "stone_idol", "storm_totem"]:
		var lab: Simulation = _lab()
		Laboratory.add_tower(lab, type, CELL, ["kenaz", "isa"])
		var boat: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD, STILL)
		lab.step(20)
		check(boat.has_status("burning") and boat.has_status("chilled"), type)


## Six copies of the same tower: only the price grows.
func test_no_limit_of_copies() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	simulation.state.gold = 1000
	var cells: Array[Vector2i] = Placement.for_tower(simulation, "spearman").free_cells()
	for i: int in 6:
		equal(simulation.apply({"type": "build", "tower": "spearman", "cell": cells[i]}), "", "copy %d" % (i + 1))
	check(simulation.build_cost("spearman") > simulation.build_cost("archer") * 2, "the price")


## D-040: water costs, but from there towers reach farther.
func test_raft_gives_more_range() -> void:
	var lab: Simulation = _lab()
	var land: Tower = Laboratory.add_tower(lab, "spearman", CELL, ["raidho"])
	lab.state.grid.place_raft(0, [CELL + Vector2i(1, 0)] as Array[Vector2i])
	var raft: Tower = Laboratory.add_tower(lab, "spearman", CELL + Vector2i(1, 0), ["raidho"])
	check(is_equal_approx(raft.profile.attack_range / land.profile.attack_range, 1.0 + lab.state.content.rules["raft_reach"]), "range, also with a rune")


## The sum is seen at every grade, also where the bolt already jumps.
func test_thurisaz_strengthens_the_bolt_of_the_totem() -> void:
	for grade: int in [1, 2, 3]:
		var factors: Array[float] = []
		for copies: int in 3:
			var runes: Array[String] = []
			runes.resize(copies)
			runes.fill("thurisaz")
			factors.append(ShotProfile.build(content_with(), "storm_totem", grade, runes).chain_factor)
		check(factors[0] < factors[1] and factors[1] < factors[2] and factors[2] < 1.0, "grade %d: %s" % [grade, factors])
