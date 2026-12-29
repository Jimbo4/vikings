extends TestCase

const CELL := Vector2i(4, 6)
const STILL: Dictionary = {"speed": 0.0, "hp": 100000.0}


func _lab(runes: Array = [], enemies: Array = [["skiff", Vector2(4.5, 4.5)]], changes: Dictionary = {}) -> Simulation:
	var lab: Simulation = Laboratory.create(content_with(changes), 1)
	Laboratory.add_tower(lab, "eagle_peak", CELL, runes)
	for enemy: Array in enemies:
		Laboratory.add_enemy(lab, enemy[0], enemy[1], STILL)
	return lab


func _bleeding(lab: Simulation) -> float:
	var total: float = 0.0
	for event: Dictionary in lab.take_events():
		if event["type"] == "damage" and event["source"] == "bleeding":
			total += event["amount"]
	return total


func test_eagle_circles_dives_and_returns() -> void:
	var lab: Simulation = _lab([], [])
	lab.step(40)
	var tower: Tower = lab.state.towers[0]
	equal(tower.eagles.size(), 1, "eagles")
	var eagle: Eagle = tower.eagles[0]
	check(absf(eagle.pos.distance_to(tower.pos) - tower.profile.orbit) < 0.01, "it circles around the peak")
	var before: Vector2 = eagle.pos
	lab.step(5)
	check(eagle.pos != before, "it moves")
	Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 4.0), STILL)
	lab.step(2)
	check(eagle.dive != null, "it dives")
	var strikes: int = 0
	for i: int in 200:
		lab.step()
		check(lab.state.projectiles.size() <= 1, "one dive at a time")
		if eagle.returning:
			strikes += 1
			check(eagle.dive == null, "it comes back before the next dive")
	check(strikes > 0, "it never came back")


func test_fliers_come_first() -> void:
	var lab: Simulation = _lab([], [["skiff", Vector2(4.5, 7.5)], ["hel_raven", Vector2(4.5, 4.5)]])
	while lab.state.projectiles.is_empty():
		lab.step()
	equal(lab.state.projectiles[0].target.type, "hel_raven", "prey")


func test_bleeding_ignores_armor_and_has_a_ceiling() -> void:
	var amounts: Array[float] = []
	for armor: float in [0.0, 1000.0]:
		var lab: Simulation = _lab([], [])
		Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 4.5), {"speed": 0.0, "hp": 1.0e6, "armor": armor})
		lab.step(600)
		amounts.append(_bleeding(lab))
		var enemy: Enemy = lab.state.enemies[0]
		var profile: ShotProfile = lab.state.towers[0].profile
		check(enemy.bleed_dps <= profile.damage * profile.bleed_ratio * 3.0 + 0.001, "wounds without a ceiling")
	check(amounts[0] > 0.0 and is_equal_approx(amounts[0], amounts[1]), "bleeding %s" % [amounts])
	var quiet: Simulation = _lab()
	quiet.step(100)
	quiet.state.towers.clear()
	quiet.step(100)
	check(not quiet.state.enemies[0].has_status("bleeding"), "wounds close")


## G-25: the sum rule holds for the eagle too.
func test_runes_add_up_on_the_eagle() -> void:
	var fire: Simulation = _lab(["kenaz"])
	fire.step(60)
	check(fire.state.enemies[0].has_status("burning") and fire.state.enemies[0].has_status("bleeding"), "burning eagle")
	var three: Simulation = _lab(["berkano"])
	three.step(60)
	equal(three.state.towers[0].eagles.size(), 3, "eagles with berkano")
	equal(count_events(three.take_events(), "impact") % 3, 0, "every eagle strikes")
	var ice: Simulation = _lab(["isa"])
	ice.step(400)
	check(count_events(ice.take_events(), "status_applied", {"status": "frozen"}) > 0, "freezing claws")
	var hail: Simulation = _lab(["hagalaz"])
	hail.step(60)
	check(count_events(hail.take_events(), "impact", {"kind": "shard"}) > 0, "shards")


func test_selling_during_a_dive() -> void:
	var lab: Simulation = _lab()
	while lab.state.projectiles.is_empty():
		lab.step()
	lab.apply({"type": "sell", "cell": CELL})
	lab.step(100)
	equal(lab.state.projectiles.size(), 0, "the last dive ends")
