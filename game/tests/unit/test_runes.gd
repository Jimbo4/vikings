extends TestCase

const TOWER_CELL := Vector2i(4, 6)
const AHEAD := Vector2(4.5, 5.0)
const STILL: Dictionary = {"speed": 0.0, "hp": 100000.0, "armor": 0.0}


## Total damage, enemies struck and movement prevented, on motionless enemies.
func _measure(content: Content, tower: String, runes: Array, positions: Array, seconds: int = 20) -> Dictionary:
	var lab: Simulation = Laboratory.create(content, 1)
	Laboratory.add_tower(lab, tower, TOWER_CELL, runes)
	for pos: Vector2 in positions:
		Laboratory.add_enemy(lab, "skiff", pos, STILL)
	var struck: Dictionary = {}
	var control: float = 0.0
	for i: int in seconds * SimState.TICK_RATE:
		lab.step()
		for enemy: Enemy in lab.state.enemies:
			control += 1.0 if enemy.has_status("frozen") else enemy.chill_slow
	var events: Array[Dictionary] = lab.take_events()
	var damage: float = 0.0
	for event: Dictionary in events:
		if event["type"] == "damage":
			damage += event["amount"]
			struck[event["enemy"]] = true
	return {"damage": damage, "struck": struck.size(), "control": control, "events": events, "state": lab.state}


func _group() -> Array:
	return [AHEAD, AHEAD + Vector2(0.7, 0.2), AHEAD + Vector2(-0.8, 0.1), AHEAD + Vector2(0.2, -0.9)]


func _row() -> Array:
	return range(8).map(func(i: int) -> Vector2: return AHEAD + Vector2(0.9 * (i - 3), 0.0))


func test_each_rune_does_what_it_says() -> void:
	var content: Content = content_with()
	var kenaz: Dictionary = _measure(content, "lookout", ["kenaz"], [AHEAD])
	check(count_events(kenaz["events"], "status_applied", {"status": "burning"}) > 0, "kenaz does not burn")
	var isa: Dictionary = _measure(content, "lookout", ["isa"], [AHEAD])
	check(count_events(isa["events"], "status_applied", {"status": "frozen"}) > 0, "isa does not freeze")
	var thurisaz: Dictionary = _measure(content, "lookout", ["thurisaz"], _group())
	check(count_events(thurisaz["events"], "lightning") > 0, "thurisaz does not jump")
	var hagalaz: Dictionary = _measure(content, "lookout", ["hagalaz"], _group())
	check(count_events(hagalaz["events"], "impact", {"kind": "shard"}) > 0, "hagalaz does not split")
	var berkano: Dictionary = _measure(content, "lookout", ["berkano"], [AHEAD])
	equal(count_events(berkano["events"], "impact"), 3 * count_events(berkano["events"], "shot_fired"), "berkano shots")


## Where a boat that keeps sailing is after some seconds: only pushes and ice hold it.
func _sailed(content: Content, tower: String, runes: Array) -> float:
	var lab: Simulation = Laboratory.create(content, 1)
	Laboratory.add_tower(lab, tower, TOWER_CELL, runes)
	var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 4.5), {"speed": 0.3, "hp": 100000.0})
	lab.step(100)
	return enemy.pos.y


## G-05: no pair is worse than one of its runes, and it differs from both.
func test_pairs_add_up() -> void:
	var content: Content = content_with()
	var scenes: Array[Array] = [[AHEAD], _group(), _row()]
	for tower: String in ["lookout", "catapult", "brazier", "eagle_peak"]:
		var single: Dictionary = {}
		for rune: String in content.runes:
			single[rune] = scenes.map(func(scene: Array) -> Dictionary: return _measure(content, tower, [rune], scene))
		for first: String in content.runes:
			for second: String in content.runes:
				if first > second:
					continue
				var different: Dictionary = {}
				for i: int in scenes.size():
					var both: Dictionary = _measure(content, tower, [first, second], scenes[i])
					for rune: String in [first, second]:
						var alone: Dictionary = single[rune][i]
						for measure: String in ["damage", "struck", "control"]:
							check(both[measure] >= alone[measure] * 0.95, "%s %s+%s scene %d: %s %s, %s alone %s"
									% [tower, first, second, i, measure, both[measure], rune, alone[measure]])
							if absf(both[measure] - alone[measure]) > 0.1 * alone[measure]:
								different[rune] = true
				if second == "laguz" or first == "laguz":
					var other: String = first if second == "laguz" else second
					if _sailed(content, tower, [first, second]) < _sailed(content, tower, [other]) - 0.1:
						different["laguz"] = true
					different[other] = different.has(other) or other == "laguz"
				check(different.has(first) and different.has(second), "%s: %s+%s is like a single rune" % [tower, first, second])


func test_order_does_not_matter() -> void:
	var content: Content = content_with()
	for tower: String in ["lookout", "catapult"]:
		var first: Dictionary = _measure(content, tower, ["kenaz", "isa", "hagalaz"], _group(), 10)
		var second: Dictionary = _measure(content, tower, ["hagalaz", "kenaz", "isa"], _group(), 10)
		equal(first["damage"], second["damage"], tower)


func test_kenaz_and_berkano_throw_three_burning_shots() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "catapult", TOWER_CELL, ["kenaz", "berkano"])
	for x: float in [3.5, 4.5, 5.5]:
		Laboratory.add_enemy(lab, "skiff", Vector2(x, 3.5), STILL)
	lab.step(1)
	equal(lab.state.projectiles.size(), 3, "shots")
	for shot: Projectile in lab.state.projectiles:
		check(shot.profile.burn_dps > 0.0, "a shot does not burn")
	lab.step(25)
	for enemy: Enemy in lab.state.enemies:
		check(enemy.has_status("burning"), "an enemy is not burning")


func test_bindrunes_add_their_touch() -> void:
	var content: Content = content_with()
	var plain: Dictionary = _measure(content, "catapult", ["kenaz"], [AHEAD], 5)
	var fan: Dictionary = _measure(content, "catapult", ["kenaz", "berkano"], [AHEAD], 5)
	check(fan["state"].zones.size() > plain["state"].zones.size() + 2, "muspell_fan: no large patch")
	var rain: Dictionary = _measure(content, "lookout", ["kenaz", "hagalaz"], [AHEAD])
	var drops: Dictionary = {}
	for event: Dictionary in rain["events"]:
		if event["type"] == "zone_added":
			drops[event["cell"]] = true
	check(drops.size() > 2, "surtr_rain: shards leave no flames")
	var steam: Dictionary = _measure(content, "lookout", ["kenaz", "isa"], [AHEAD])
	check(steam["state"].stats.damage_by_source.get("boiling_steam", 0.0) > 0.0, "loyly: no boiling steam")


func test_skadi_bursts_frozen_enemies() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "lookout", TOWER_CELL, ["isa", "hagalaz"])
	Laboratory.add_enemy(lab, "skiff", AHEAD, {"speed": 0.0, "hp": 18.0, "freeze_threshold": 1})
	Laboratory.add_enemy(lab, "skiff", AHEAD + Vector2(1.0, 0.0), {"speed": 0.0, "hp": 45.0, "freeze_threshold": 1})
	lab.step(400)
	check(count_events(lab.take_events(), "frozen_burst") > 0, "no burst")


func test_aurora_jumps_farther_between_frozen_enemies() -> void:
	for runes: Array in [["thurisaz"], ["thurisaz", "isa"]]:
		var lab: Simulation = Laboratory.create(content_with(), 1)
		Laboratory.add_tower(lab, "lookout", TOWER_CELL, runes)
		var far: Enemy = Laboratory.add_enemy(lab, "skiff", AHEAD + Vector2(3.0, -1.5), STILL)
		Laboratory.add_enemy(lab, "skiff", AHEAD, STILL)
		for i: int in 200:
			for enemy: Enemy in lab.state.enemies:
				enemy.frozen_ticks = 10
			lab.step()
		equal(far.hp < far.max_hp, runes.size() == 2, "far enemy struck with %s" % [runes])


func test_bindrune_is_discovered_once() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1, {"known_bindrunes": ["loyly"]})
	simulation.state.gold = 1000
	simulation.state.runes.assign(["kenaz", "isa", "berkano"])
	_build_top(simulation, Vector2i(3, 2))
	for rune: String in ["kenaz", "isa", "berkano"]:
		equal(simulation.apply({"type": "inscribe", "rune": rune, "cell": [3, 2]}), "", rune)
	var events: Array[Dictionary] = simulation.take_events()
	equal(count_events(events, "bindrune_discovered"), 1, "discoveries")
	equal(count_events(events, "bindrune_discovered", {"bindrune": "muspell_fan"}), 1, "muspell_fan")


## A tower of the last grade, with its three slots.
func _build_top(simulation: Simulation, cell: Vector2i) -> void:
	simulation.apply({"type": "build", "tower": "lookout", "cell": cell})
	for grade: int in 2:
		simulation.apply({"type": "upgrade", "cell": cell})


func test_third_copy_and_replacement() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	simulation.state.gold = 1000
	simulation.state.runes.assign(["isa", "isa", "isa", "kenaz", "berkano"])
	_build_top(simulation, Vector2i(3, 2))
	var inscribe: Dictionary = {"type": "inscribe", "rune": "isa", "cell": [3, 2]}
	simulation.apply(inscribe)
	simulation.apply(inscribe)
	equal(simulation.apply(inscribe), "rune_at_max", "third copy")
	inscribe["slot"] = 1
	equal(simulation.apply(inscribe), "", "same rune over itself")
	simulation.apply({"type": "inscribe", "rune": "kenaz", "cell": [3, 2]})
	equal(simulation.apply({"type": "inscribe", "rune": "berkano", "cell": [3, 2]}), "no_free_slot", "full")
	equal(simulation.apply({"type": "inscribe", "rune": "berkano", "cell": [3, 2], "slot": 0}), "", "replace")
	equal(simulation.state.towers[0].runes, ["berkano", "isa", "kenaz"] as Array[String], "runes")
	equal(simulation.state.runes, [] as Array[String], "the old rune is lost")


## G-06: one rune for each grade, to the 8 cells around, without adding up.
func test_menhir_sends_one_rune_per_grade() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var near: Tower = Laboratory.add_tower(lab, "lookout", Vector2i(4, 4), ["isa", "isa"])
	var far: Tower = Laboratory.add_tower(lab, "lookout", Vector2i(4, 6))
	var menhir: Tower = Laboratory.add_tower(lab, "menhir", Vector2i(3, 3), ["kenaz", "berkano", "isa"])
	var expected: Array = [["kenaz"], ["kenaz", "berkano"], ["kenaz", "berkano", "isa"]]
	for grade: int in [1, 2, 3]:
		menhir.grade = grade
		SimCommands.refresh_profiles(lab.state)
		equal(near.received_runes, Array(expected[grade - 1], TYPE_STRING, "", null), "grade %d" % grade)
	equal(near.ignored_runes, ["isa"] as Array[String], "third copy from the menhir")
	equal(near.profile.runes, {"isa": 2, "kenaz": 1, "berkano": 1}, "runes in effect")
	check(near.profile.bindrunes.has("muspell_fan") and near.profile.bindrunes.has("loyly"), "bindrunes with received runes")
	equal(far.received_runes, [] as Array[String], "two cells away")
	Laboratory.add_tower(lab, "menhir", Vector2i(5, 5), ["thurisaz"])
	equal(near.received_runes.size(), 3, "two menhirs do not add up")
	equal(near.linked_from.size(), 2, "links")
	lab.apply({"type": "sell", "cell": [3, 3]})
	equal(near.received_runes, ["thurisaz"] as Array[String], "after selling the first menhir")
	lab.apply({"type": "sell", "cell": [5, 5]})
	equal(near.profile.runes, {"isa": 2}, "after selling both")


## D-038: two equal towers with different runes, one slot for each grade.
func test_runes_on_single_towers() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	simulation.state.gold = 1000
	simulation.state.runes.assign(["kenaz", "isa", "berkano"])
	simulation.apply({"type": "build", "tower": "lookout", "cell": [3, 2]})
	simulation.apply({"type": "build", "tower": "lookout", "cell": [1, 1]})
	equal(simulation.apply({"type": "inscribe", "rune": "kenaz", "cell": [4, 4]}), "no_tower", "on the water")
	equal(simulation.apply({"type": "inscribe", "rune": "kenaz", "cell": [3, 2]}), "", "first tower")
	equal(simulation.apply({"type": "inscribe", "rune": "isa", "cell": [1, 1]}), "", "second tower")
	equal(simulation.state.towers[0].profile.runes, {"kenaz": 1}, "runes of the first")
	equal(simulation.state.towers[1].profile.runes, {"isa": 1}, "runes of the second")
	equal(simulation.apply({"type": "inscribe", "rune": "berkano", "cell": [3, 2]}), "no_free_slot", "one slot at the first grade")
	simulation.apply({"type": "upgrade", "cell": [3, 2]})
	equal(simulation.apply({"type": "inscribe", "rune": "berkano", "cell": [3, 2]}), "", "two at the second")
	simulation.apply({"type": "sell", "cell": [3, 2]})
	equal(simulation.state.runes, ["kenaz", "berkano"] as Array[String], "the runes come back with the sale")
	equal(simulation.apply({"type": "undo"}), "", "the last tower is taken back")
	equal(simulation.state.runes, ["kenaz", "berkano", "isa"] as Array[String], "and gives its rune back too")
