extends TestCase
## Bosses (D-054, G-33): a notch of health for each viking that they would take along.

const FAR := Vector2(4.5, 3.5)


## A skiff, then a boss alone.
func _changes(enemy: String, hp_factor: float = 1.0) -> Dictionary:
	return {"levels.test.waves": [
		{"bonus": 0, "hp_factor": 2.0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}], "guardian": {"enemy": enemy, "boss": true, "hp_factor": hp_factor}},
	]}


## The match when the boss comes in.
func _match(enemy: String, hp_factor: float = 1.0) -> Simulation:
	var simulation := Simulation.new(content_with(_changes(enemy, hp_factor)), TEST_LEVEL, 1)
	simulation.apply({"type": "start_wave"})
	for i: int in 4000:
		if _boss(simulation) != null:
			break
		simulation.step()
	simulation.take_events()
	return simulation


func _boss(simulation: Simulation) -> Enemy:
	for enemy: Enemy in simulation.state.enemies:
		if enemy.notches > 0:
			return enemy
	return null


func _hurt(simulation: Simulation, share: float) -> void:
	var boss: Enemy = _boss(simulation)
	SimEffects.deal_damage(simulation.state, boss, boss.max_hp * share, "shot", ShotProfile.new())


func test_its_health_is_the_one_of_the_wave_times_its_own() -> void:
	var boss: Enemy = _boss(_match("elder_drake", 3.0))
	equal(boss.max_hp, content_with().enemies["elder_drake"]["hp"] * 6.0, "health")
	equal([boss.notches, boss.vikings, boss.unlocks], [2, 2, ""], "a notch for each viking, and no tower")


## The same enemy keeps its pace when it is not a boss.
func test_a_common_enemy_is_slower_as_a_boss() -> void:
	var changes: Dictionary = _changes("shield_ship")
	changes["levels.test.waves"][0]["guardian"]["speed_factor"] = 0.5
	var simulation := Simulation.new(content_with(changes), TEST_LEVEL, 1)
	simulation.apply({"type": "start_wave"})
	while _boss(simulation) == null:
		simulation.step()
	var common: Enemy = Laboratory.add_enemy(simulation, "shield_ship", FAR)
	check(is_equal_approx(_boss(simulation).speed, common.speed * 0.5), "%s against %s" % [_boss(simulation).speed, common.speed])


## Every number of whole notches, on the shore.
func test_whole_notches_are_the_vikings_that_leave() -> void:
	for case: Array in [["raven_chief", 2], ["kraken", 5]]:
		for broken: int in case[1]:
			var simulation: Simulation = _match(case[0])
			var before: int = simulation.state.vikings.size()
			# One point of life more or less than the notch.
			var share: float = 1.0 / case[1]
			_hurt(simulation, broken * share + 0.001)
			equal(_boss(simulation).vikings, case[1] - broken, "%s, whole" % case[0])
			equal(count_events(simulation.take_events(), "notch_broken"), broken, "events")
			SimWaves.reach_shore(simulation.state, _boss(simulation))
			equal(before - simulation.state.vikings.size(), case[1] - broken, "%s with %d broken" % [case[0], broken])
			equal(simulation.summary()["bosses"], [{"enemy": case[0], "wave": 1, "notches": case[1], "broken": broken, "ashore": true}], "statistics")


func test_sinking_it_breaks_every_notch() -> void:
	var simulation: Simulation = _match("kraken")
	var before: int = simulation.state.vikings.size()
	_hurt(simulation, 0.5)
	equal(_boss(simulation).vikings, 3, "the third is chipped, not broken")
	_hurt(simulation, 1.0)
	equal(simulation.summary()["bosses"][0]["broken"], 5, "broken")
	simulation.step(2)
	equal([simulation.is_won(), simulation.state.vikings.size()], [true, before], "won")
	equal(simulation.summary()["left"], [10, before], "vikings at each wave and at the end")


func test_healing_never_mends_a_notch() -> void:
	var simulation: Simulation = _match("elder_drake")
	_hurt(simulation, 0.6)
	var boss: Enemy = _boss(simulation)
	var shaman: Enemy = Laboratory.add_enemy(simulation, "shaman_boat", boss.pos)
	for i: int in 100:
		SimAbilities._heal(simulation.state, shaman, {"range": 5.0, "share": 0.1})
	equal([boss.hp, boss.vikings], [boss.max_hp / 2.0, 1], "healed up to the notch")


func test_guardians_with_a_tower_have_no_notches() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	var guardian: Enemy = Laboratory.add_enemy(lab, "elder_drake", FAR)
	guardian.hp = 1.0
	SimWaves.reach_shore(lab.state, guardian)
	equal(lab.state.vikings.size(), 8, "two vikings, however hurt")


## D-068: hard is made for a person, but its last boss is never weaker than at medium.
func test_the_last_boss_grows_with_the_difficulty() -> void:
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var before: float = 0.0
		for difficulty: String in Difficulty.ALL:
			var wave: Dictionary = Difficulty.apply(content.levels[level], difficulty, content.shapes)["waves"][-1]
			var health: float = wave["hp_factor"] * wave["guardian"]["hp_factor"]
			check(health > before, "%s %s: %.2f after %.2f" % [level, difficulty, health, before])
			before = health


func test_a_serpent_cannot_be_a_boss() -> void:
	check(not content_with(_changes("sea_serpent")).is_valid(), "accepted")


## What each boss does is told in the announcement and in the Edda.
func test_bosses_have_their_texts() -> void:
	var content: Content = Content.load_default()
	var bosses: Dictionary[String, bool] = {}
	for level: String in ["fjord_01", "fjord_02", "fjord_03"]:
		for difficulty: String in Difficulty.ALL:
			for wave: Dictionary in content.level(level, difficulty)["waves"]:
				if wave["guardian"].get("boss", false):
					bosses[wave["guardian"]["enemy"]] = true
	check(bosses.size() >= 5, "ships too: %s" % [bosses.keys()])
	for id: String in bosses:
		for language: String in ["en", "it"]:
			var strings: Translation = load("res://locale/strings.%s.translation" % language)
			var book: Translation = load("res://locale/encyclopedia.%s.translation" % language)
			check(strings.get_message("enemy.%s.coming" % id) != &"" and book.get_message("enemy.%s.bad.02" % id) != &"", "%s: %s" % [language, id])
	check(content.is_valid(), "content")


## D-057: a ship with the health of a boss is not taken for the others of its kind.
func test_a_ship_that_is_a_boss_has_its_own_name_and_place() -> void:
	var changes: Dictionary = _changes("shield_ship")
	changes["levels.test.waves"][0]["groups"].append({"enemy": "shield_ship", "count": 2, "interval": 1.0})
	var simulation := Simulation.new(content_with(changes), TEST_LEVEL, 1)
	var ships: Array = Hud.coming(simulation).filter(func(item: Dictionary) -> bool: return item["enemy"] == "shield_ship")
	equal(ships.map(func(item: Dictionary) -> Array: return [item["boss"], item["count"]]), [[true, 1], [false, 2]], "two portraits, the boss first")
	check(UiKit.enemy_name("shield_ship", true) != UiKit.enemy_name("shield_ship", false), "two names")
	equal(UiKit.enemy_name("elder_drake", true), UiKit.enemy_name("elder_drake", false), "who has one name keeps it")
	equal(EventSounds.id_for({"type": "guardian_coming", "enemy_type": "shield_ship", "tower_type": ""}, simulation), "wave_started", "a sound that exists")


func test_the_bar_shows_the_notches_and_goes_away() -> void:
	for is_sunk: bool in [true, false]:
		var screen := SubViewport.new()
		screen.size = Vector2i(270, 480)
		(Engine.get_main_loop() as SceneTree).root.add_child(screen)
		var player := ScreenPlayer.new(screen, content_with(_changes("raven_chief")), 1, TEST_LEVEL)
		var battle: Battle = player.battle
		var bar: BossBar = battle._panels.boss
		player.play(0.1)
		check(not bar.visible, "no boss, no bar")
		battle.play({"type": "start_wave"})
		for i: int in 600:
			if bar.visible:
				break
			player.play(0.2)
		check(bar.visible and player.has_text(tr("enemy.raven_chief.name")), "it is there with its name")
		equal(bar._broken.size(), 0, "whole")
		# The farewell for the skiff comes first.
		player.play(3.0)
		_hurt(battle.simulation, 0.6)
		player.play(0.1)
		equal(bar._broken.keys(), [1], "the last one first")
		check(battle.voices.cheering != "" and battle._panels.shouts.talking == battle.voices.cheering, "somebody is happy")
		if is_sunk:
			_hurt(battle.simulation, 1.0)
			player.play(0.2)
			equal(bar._broken.keys(), [1, 0], "both")
			check(bar.visible, "time to see it")
			player.play(BossBar.FAREWELL_SECONDS)
		else:
			SimWaves.reach_shore(battle.simulation.state, _boss(battle.simulation))
			player.play(0.1)
			check(bar.visible, "while they jump")
			player.play(3.0)
		check(not bar.visible, "then it goes")
		equal(bar.position.y, BossBar.TOP, "at the top")
		bar.arrange(BattleLayout.new(Vector2(270, 585), Vector2i(11, 15), 41.0))
		equal(bar.position.y, 41.0 + BossBar.TOP, "below the notch, also where the field is under it")
		screen.free()
