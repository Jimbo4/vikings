extends TestCase
## G-30: enemies that dive are hit only by the towers that reach them.

const CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)


func _diver(tower: String, runes: Array = [], under: bool = true) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	if tower != "":
		Laboratory.add_tower(lab, tower, CELL, runes)
	var enemy: Enemy = Laboratory.add_enemy(lab, "draugr", AHEAD, {"speed": 0.0, "hp": 1000.0})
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
	for type: String in ["draugr", "sea_serpent"]:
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
