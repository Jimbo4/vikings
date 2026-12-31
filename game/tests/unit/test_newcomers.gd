extends TestCase
## Werewolf, whale and phoenix (D-056).

const BESIDE := Vector2i(3, 5)
const PHOENIX: Dictionary = {"enemy": "phoenix", "chance": 1.0, "first_wave": 2, "last_wave": 2}


func _wolf(tower: Vector2i = BESIDE) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var near: Tower = Laboratory.add_tower(lab, "spearman", tower)
	return [lab, near, Laboratory.add_enemy(lab, "werewolf", Vector2(4.5, 5.5), {"speed": 0.0, "hp": 100000.0})]


func test_the_pose_warns_and_then_towers_go_out() -> void:
	var scene: Array = _wolf()
	var lab: Simulation = scene[0]
	var far: Tower = Laboratory.add_tower(lab, "spearman", Vector2i(4, 9))
	lab.step(59)
	equal(scene[2].act, "", "not yet")
	lab.step()
	equal(scene[2].act, SimActs.POSE, "three seconds")
	lab.step(29)
	equal(scene[1].disabled_ticks, 0, "time to react")
	lab.step()
	equal([scene[1].disabled_ticks, far.disabled_ticks, scene[2].act], [80, 0, ""], "only who is close, for four seconds")
	equal(count_events(lab.take_events(), "flex"), 1, "one wave")
	lab.step(80)
	equal(scene[1].disabled_ticks, 0, "it starts again")
	equal(lab.state.towers.size(), 2, "nothing is destroyed")
	lab.step(79)
	equal(scene[2].act, "", "a longer wait")
	lab.step()
	equal(scene[2].act, SimActs.POSE, "eight seconds after the first")


func test_ice_and_pushes_spoil_the_pose() -> void:
	for how: String in ["ice", "push"]:
		var scene: Array = _wolf()
		var lab: Simulation = scene[0]
		lab.step(70)
		equal(scene[2].act, SimActs.POSE, "posing")
		if how == "ice":
			SimEffects.freeze(lab.state, scene[2])
		else:
			scene[2].push_left = 0.5
		lab.step(60)
		equal([scene[2].act, scene[1].disabled_ticks], ["", 0], how)
		var events: Array[Dictionary] = lab.take_events()
		equal([count_events(events, "pose_broken"), count_events(events, "flex")], [1, 0], how)


func test_it_stands_still_and_only_for_a_tower() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var wolf: Enemy = Laboratory.add_enemy(lab, "werewolf", Vector2(4.5, 1.5), {"speed": 0.2})
	lab.step(300)
	equal(wolf.act, "", "nobody to impress")
	Laboratory.add_tower(lab, "spearman", Vector2i(3, 5))
	wolf.hp = 1.0e9
	lab.step()
	equal(wolf.act, SimActs.POSE, "it was ready")
	var where: Vector2 = wolf.pos
	lab.step(20)
	equal(wolf.pos, where, "it stops")
	lab.step(20)
	check(wolf.pos.y > where.y, "then it goes on")


## The cub, about to fall at the first hit, and two towers: one close, one far.
func _cub() -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var near: Tower = Laboratory.add_tower(lab, "spearman", BESIDE)
	var far: Tower = Laboratory.add_tower(lab, "spearman", Vector2i(4, 8))
	return [lab, near, Laboratory.add_enemy(lab, "wolf_cub", Vector2(4.5, 5.5), {"speed": 0.0, "hp": 1.0}), far]


func _strike(scene: Array) -> void:
	SimEffects.deal_damage(scene[0].state, scene[2], 10.0, "direct", ShotProfile.new())


## D-062: its last howl reaches who is close to where it falls, a second later.
func test_the_cub_howls_when_it_falls() -> void:
	var scene: Array = _cub()
	var lab: Simulation = scene[0]
	_strike(scene)
	check(not scene[2].alive, "down")
	lab.step(19)
	equal(scene[1].disabled_ticks, 0, "a second of warning")
	lab.step(2)
	check(scene[1].disabled_ticks >= 58, "three seconds")
	equal(scene[3].disabled_ticks, 0, "only who is close")
	lab.step(100)
	var events: Array[Dictionary] = lab.take_events()
	equal([count_events(events, "howl"), count_events(events, "enemy_killed", {"howls": true})], [1, 1], "once")


func test_a_frozen_cub_does_not_howl() -> void:
	var scene: Array = _cub()
	SimEffects.freeze(scene[0].state, scene[2])
	_strike(scene)
	scene[0].step(60)
	equal([scene[2].alive, count_events(scene[0].take_events(), "howl"), scene[1].disabled_ticks], [false, 0, 0], "quiet")


func test_the_cub_that_arrives_does_not_howl() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	Laboratory.add_enemy(lab, "wolf_cub", Vector2(4.5, 10.5))
	lab.step(100)
	var events: Array[Dictionary] = lab.take_events()
	equal([count_events(events, "enemy_leaked"), count_events(events, "howl")], [1, 0], "ashore")


## D-062: nobody puts out a tower twice in a row.
func test_a_tower_that_is_back_stays_on_for_a_while() -> void:
	var lab: Simulation = _cub()[0]
	var tower: Tower = lab.state.towers[0]
	var put_out := func() -> int: return SimAbilities.switch_off(lab.state, tower.pos, 0.5, 1.0).size()
	equal(put_out.call(), 1, "out")
	lab.step(10)
	equal([put_out.call(), tower.disabled_ticks], [0, 10], "not for longer")
	lab.step(10)
	equal([tower.is_off(), put_out.call()], [false, 0], "just back")
	lab.step(59)
	equal(put_out.call(), 0, "still safe")
	lab.step()
	equal(put_out.call(), 1, "three seconds later")


func test_the_spout_comes_a_second_before_the_whale() -> void:
	for deep: bool in [false, true]:
		var map: Array[String] = Laboratory.OPEN_SEA.duplicate()
		if deep:
			map[3] = "PPPPPPPPP"
		var lab: Simulation = Laboratory.create(content_with(), 1, map)
		var whale: Enemy = Laboratory.add_enemy(lab, "whale", Vector2(4.5, 1.5), {"speed": 0.4 if deep else 0.0})
		var spouts: Array[int] = []
		var rises: Array[int] = []
		for i: int in 400:
			lab.step()
			for event: Dictionary in lab.take_events():
				if event["type"] in ["spout", "surfaced"]:
					(spouts if event["type"] == "spout" else rises).append(lab.state.tick)
		check(rises.size() >= 2 and spouts.size() >= rises.size(), "deep %s: %s, %s" % [deep, spouts, rises])
		for i: int in rises.size():
			equal(rises[i] - spouts[i], 20, "deep %s: a second" % deep)
		check(whale.alive, "still there")


func _with_visitor(visitor: Dictionary) -> Content:
	var wave: Dictionary = {"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]}
	return content_with({"levels.test": LEVEL_DATA.merged({"waves": [wave, wave, wave], "visitor": PHOENIX.merged(visitor, true)}, true)})


func _match(chance: float = 1.0, match_seed: int = 1) -> Simulation:
	return Simulation.new(_with_visitor({"chance": chance}), TEST_LEVEL, match_seed)


func _phoenix(simulation: Simulation) -> Enemy:
	simulation.state.waves_started = 1
	simulation.state.wave_enemies.append(0)
	simulation.apply({"type": "start_wave"})
	for i: int in 400:
		simulation.step()
		for enemy: Enemy in simulation.state.enemies:
			if enemy.type == "phoenix":
				return enemy
	return null


func test_a_phoenix_crosses_and_hurts_nobody() -> void:
	var simulation: Simulation = _match()
	var phoenix: Enemy = _phoenix(simulation)
	var from: float = phoenix.pos.x
	simulation.take_events()
	simulation.step(20 * 60)
	var events: Array[Dictionary] = simulation.take_events()
	equal([count_events(events, "visitor_left"), count_events(events, "enemy_leaked", {"enemy_type": "phoenix"})], [1, 0], "it only leaves")
	check(absf(phoenix.pos.x - from) > simulation.state.grid.width, "from side to side")
	equal(simulation.state.phase, SimState.PHASE_INTERMISSION, "the wave is over")


func test_its_tail_brings_a_viking_back_or_gold() -> void:
	for missing: int in [0, 3]:
		var simulation: Simulation = _match()
		var s: SimState = simulation.state
		s.vikings.resize(10 - missing)
		var phoenix: Enemy = _phoenix(simulation)
		var gold: int = s.gold
		SimEffects.deal_damage(s, phoenix, 1.0e6, "shot", ShotProfile.new())
		equal([s.vikings.size(), s.gold - gold], [10, 5] if missing == 0 else [8, 0], "with %d missing" % missing)
		var once: Dictionary = {}
		for viking: String in s.vikings:
			once[viking] = true
		equal(once.size(), s.vikings.size(), "nobody twice")


func test_it_comes_in_about_as_many_matches_as_it_should() -> void:
	var count: int = 0
	var content: Content = _with_visitor({"chance": 0.5})
	for match_seed: int in 200:
		var simulation := Simulation.new(content, TEST_LEVEL, match_seed)
		check(simulation.state.visitor_wave in [-1, 1], "wave %d" % simulation.state.visitor_wave)
		count += int(simulation.state.visitor_wave == 1)
	check(count in range(75, 126), "%d of 200" % count)
	equal(_match(0.5, 7).state.visitor_wave, _match(0.5, 7).state.visitor_wave, "it depends on the seed")


func test_a_feather_announces_it() -> void:
	var simulation: Simulation = _match()
	var is_announced: Callable = func() -> Array: return Hud.coming(simulation).map(func(item: Dictionary) -> bool: return item["visitor"])
	equal(is_announced.call(), [false], "not the first wave")
	simulation.state.waves_started = 1
	equal(is_announced.call(), [true, false], "first of all in its own")
	simulation.state.waves_started = 2
	equal(is_announced.call(), [false], "nor the last")


## Only who reaches fliers, and only once the player can see it.
func test_towers_aim_at_it_first() -> void:
	for type: String in ["archer", "catapult"]:
		var lab: Simulation = Laboratory.create(content_with(), 1)
		var s: SimState = lab.state
		var tower: Tower = Laboratory.add_tower(lab, type, Vector2i(1, 7))
		var skiff: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(2.5, 8.5), {"speed": 0.0, "hp": 100000.0})
		var raven: Enemy = Laboratory.add_enemy(lab, "hel_raven", Vector2(2.5, 8.0), {"speed": 0.0, "hp": 100000.0})
		var phoenix: Enemy = SimWaves.create_enemy(s, "phoenix")
		SimVisitor.place(s, phoenix, [0.4, 0.4, 0.0])
		SimWaves.enter(s, phoenix)
		var target: Callable = func() -> Enemy: return SimCombat.pick_target(s, tower.pos, 6.0, tower.profile.targets, tower.profile.prefers)
		check(target.call() in [skiff, raven], type + ": not yet over the map")
		phoenix.pos = Vector2(0.5, 6.5)
		equal(target.call() == phoenix, bool(tower.profile.targets & Enemy.LAYER_FLYING), type)
		phoenix.alive = false
		check(target.call() in [skiff, raven], type + ": then the others")


func test_it_never_comes_with_a_boss() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var count: int = 0
		for match_seed: int in 100:
			var s: SimState = Simulation.new(content, level, match_seed, {"difficulty": Difficulty.MEDIUM}).state
			if s.visitor_wave >= 0:
				count += 1
				check(s.visitor_wave in range(7, 18) and not s.level["waves"][s.visitor_wave]["guardian"].get("boss", false), "%s: wave %d" % [level, s.visitor_wave + 1])
		check(count in range(35, 66), "%s: %d of 100" % [level, count])


func test_wrong_visitors_are_refused() -> void:
	for change: Dictionary in [{"enemy": "hel_raven"}, {"first_wave": 3}, {"last_wave": 9}]:
		check(not _with_visitor(change).is_valid(), "accepted %s" % change)
