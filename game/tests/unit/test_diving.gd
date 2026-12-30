extends TestCase
## G-30: enemies that dive are hit only by the towers that reach them.

const CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)


func _diver(tower: String, runes: Array = [], under: bool = true) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	if tower != "":
		Laboratory.add_tower(lab, tower, CELL, runes)
	var enemy: Enemy = Laboratory.add_enemy(lab, "eel", AHEAD, {"speed": 0.0, "hp": 1000.0})
	enemy.under = under
	return [lab, enemy]


## Ticks in a row under water, and on the surface, during a minute.
func _longest_stays(lab: Simulation, enemy: Enemy) -> Array[int]:
	var longest: Array[int] = [0, 0]
	var now: Array[int] = [0, 0]
	for i: int in 1200:
		lab.step()
		var side: int = 0 if enemy.current_layer() == Enemy.LAYER_SUBMERGED else 1
		now[side] += 1
		now[1 - side] = 0
		longest[side] = maxi(longest[side], now[side])
	return longest


func test_every_tower_respects_the_water() -> void:
	var content: Content = Content.load_default()
	for tower: String in content.towers:
		var attack: Dictionary = content.towers[tower]["attack"]
		for under: bool in [true, false]:
			var scene: Array = _diver(tower, ["thurisaz", "hagalaz"], under)
			scene[1].dive_down = 0
			scene[0].state.towers[0].charge = 0.9
			scene[0].step(100)
			var reached: bool = attack["targets"].has("submerged" if under else "floating")
			equal(scene[1].hp < 1000.0, reached, "%s, under water %s" % [tower, under])


func test_runes_do_not_reach_under_water() -> void:
	for tower: String in ["spearman", "catapult"]:
		var scene: Array = _diver(tower, ["thurisaz", "hagalaz"])
		scene[1].dive_down = 0
		scene[1].pos.x += 1.2
		Laboratory.add_enemy(scene[0], "skiff", AHEAD, {"speed": 0.0, "hp": 1000.0})
		scene[0].step(100)
		equal(scene[1].hp < 1000.0, tower == "catapult", tower)


func test_nobody_stays_under_for_ever() -> void:
	for type: String in ["eel", "sea_serpent"]:
		var lab: Simulation = Laboratory.create(content_with(), 1)
		var enemy: Enemy = Laboratory.add_enemy(lab, type, AHEAD, {"speed": 0.0})
		var stays: Array[int] = _longest_stays(lab, enemy)
		check(stays[0] > 20 and stays[0] <= 80, "%s under for %d ticks" % [type, stays[0]])
		check(stays[1] >= stays[0], "%s: more time on the surface than under" % type)
	var scene: Array = _diver("", [], false)
	scene[1].dive_down = 0
	SimElites.crown(scene[0].state, scene[1], "laguz")
	check(_longest_stays(scene[0], scene[1])[0] > 0, "the sunken elite dives")


func test_a_serpent_dives_all_together() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var head: Enemy = Laboratory.add_enemy(lab, "sea_serpent", AHEAD, {"speed": 0.1})
	for i: int in 400:
		lab.step()
		check(head.serpent.pieces.all(func(piece: Enemy) -> bool: return piece.under == head.under), "tick %d" % i)
	check(count_events(lab.take_events(), "dived") > 0, "it dives")


func test_steam_brings_them_up_and_ice_holds_them() -> void:
	var scene: Array = _diver("")
	SimZones.add(scene[0].state, "steam", SimGrid.index_at(AHEAD), ShotProfile.new())
	scene[0].step(10)
	check(not scene[1].under, "up")
	equal(count_events(scene[0].take_events(), "surfaced"), 1, "once")
	scene = _diver("", [], false)
	scene[1].frozen_ticks = 200
	scene[0].step(150)
	check(not scene[1].under, "frozen on the surface")


## A strip of deep water between two of shallow water.
func _basin() -> Simulation:
	var map: Array = Laboratory.OPEN_SEA.duplicate()
	for y: int in range(4, 8):
		map[y] = "PPPPPPPPP"
	return Laboratory.create(content_with(), 1, map)


func test_divers_never_come_up_in_the_deep() -> void:
	for type: String in ["eel", "sea_serpent"]:
		var lab: Simulation = _basin()
		var enemy: Enemy = Laboratory.add_enemy(lab, type, Vector2(4.5, 3.5), {"speed": 0.4})
		SimZones.add(lab.state, "steam", SimGrid.index(Vector2i(4, 5)), ShotProfile.new())
		var crossed: int = 0
		while enemy.pos.y < 8.2 and enemy.alive:
			lab.step()
			if enemy.pos.y > 4.05 and enemy.pos.y < 8.0:
				crossed += 1
				check(enemy.under, "%s up at %s" % [type, enemy.pos])
			if not failures.is_empty():
				return
		check(crossed > 100, "a long way: %d" % crossed)
		check(not enemy.under, type + " comes up as soon as it is out")
		check(count_events(lab.take_events(), "surfaced") <= 3, "without going up and down all the time")


func test_boats_and_fliers_ignore_the_deep() -> void:
	var lab: Simulation = _basin()
	var boat: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 3.5))
	var flier: Enemy = Laboratory.add_enemy(lab, "hel_raven", Vector2(3.5, 3.5))
	for i: int in 60:
		lab.step()
		check(not boat.under and not flier.under, "tick %d" % i)
	check(boat.pos.y > 5.0, "the boat goes through")


func test_no_raft_on_the_deep() -> void:
	var simulation := Simulation.new(Content.load_default(), "fjord_03", 1)
	simulation.state.gold = 100
	simulation.apply({"type": "build", "tower": "spearman", "cell": [5, 12]})
	simulation.state.rafts.assign(["single", "duo", "trio"])
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [5, 7], "rotation": 0}), "raft_on_deep", "in the middle")
	equal(simulation.check({"type": "place_raft", "raft": 1, "cell": [2, 7], "rotation": 0}), "raft_on_deep", "half of it")
	equal(simulation.check({"type": "place_raft", "raft": 0, "cell": [2, 7], "rotation": 0}), "", "on the shallow water")
	var preview: Dictionary = simulation.preview_raft(1, Vector2i(2, 7))
	equal(preview["blocked"], [Vector2i(3, 7)] as Array[Vector2i], "only the deep cell is crossed out")
