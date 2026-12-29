extends TestCase
## G-08: the worst combinations stay within the limits and always end.

const COMBINATIONS: Array[Array] = [
	["berkano", "berkano", "hagalaz", "hagalaz", "thurisaz", "thurisaz"],
	["isa", "isa", "hagalaz", "hagalaz", "berkano", "berkano"],
	["kenaz", "isa", "thurisaz", "hagalaz", "berkano", "berkano"],
]


func _crowd(runes: Array, hp: float) -> Simulation:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	for x: int in range(1, 8):
		for type: String in ["spearman", "catapult"]:
			Laboratory.add_tower(lab, type, Vector2i(x, 5 if type == "spearman" else 6), runes, 3)
	for i: int in 80:
		@warning_ignore("integer_division")
		Laboratory.add_enemy(lab, "skiff", Vector2(1.0 + 0.7 * (i % 10), 2.6 + 0.25 * (i / 10)), {"speed": 0.0, "hp": hp, "freeze_threshold": 2})
	return lab


func test_limits_with_enemies_that_do_not_die() -> void:
	for runes: Array in COMBINATIONS:
		var lab: Simulation = _crowd(runes, 1.0e9)
		for i: int in 400:
			lab.step()
			check(lab.state.projectiles.size() <= 300, "%d shots" % lab.state.projectiles.size())
		check(lab.state.stats.highest_generation <= 3, "highest generation %d" % lab.state.stats.highest_generation)
		lab.state.towers.clear()
		lab.step(10 * SimState.TICK_RATE)
		equal(lab.state.projectiles.size(), 0, "shots left 10 s after the last attack")


func test_chain_of_frozen_deaths_ends() -> void:
	for runes: Array in COMBINATIONS:
		var lab: Simulation = _crowd(runes, 60.0)
		lab.step(600)
		equal(lab.state.enemies.size(), 0, "enemies left with %s" % [runes])
		check(lab.state.stats.highest_generation <= 3, "a fourth generation")


func test_an_enemy_is_struck_once_per_generation_and_effect() -> void:
	var chain := HitChain.new()
	var enemy := Enemy.new()
	enemy.id = 12
	check(chain.claim(enemy, 1, "shot"), "first")
	check(not chain.claim(enemy, 1, "shot"), "second")
	check(chain.claim(enemy, 2, "shard"), "next generation")
	check(chain.claim(enemy, 2, "lightning"), "another effect of the same generation")
	check(not chain.claim(enemy, 2, "shard"), "the same effect again")


## D-020: whoever gets the jump of Thurisaz also gets the shard of Hagalaz.
func test_jumps_and_shards_do_not_compete() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_tower(lab, "spearman", Vector2i(4, 6), ["thurisaz", "hagalaz"])
	Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 5.0), {"speed": 0.0, "hp": 1000.0})
	var other: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(5.2, 5.0), {"speed": 0.0, "hp": 1000.0})
	while lab.state.projectiles.is_empty():
		lab.step()
	lab.state.towers.clear()
	lab.step(40)
	var events: Array[Dictionary] = lab.take_events()
	for source: String in ["lightning", "shard"]:
		check(count_events(events, "damage", {"enemy": other.id, "source": source}) > 0, "no %s on the second enemy" % source)
