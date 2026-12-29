extends TestCase
## G-24 in real matches: random rafts, two serpents together, random pieces hurt
## or frozen. The unit tests cover each rule alone.

const MATCHES := 40
const LIMIT := 5 * 60 * SimState.TICK_RATE


func test_serpents_stay_whole_and_accounts_match() -> void:
	var content: Content = content_with({
		"levels.test.gold": 1000,
		"levels.test.rune_offers_after_waves": [],
		"levels.test.waves": [{"bonus": 7, "groups": [{"enemy": "sea_serpent", "count": 2, "interval": 3.0}]}],
	})
	var leaked: int = 0
	var killed: int = 0
	var tolls: Dictionary[int, bool] = {}
	for match_seed: int in MATCHES:
		var rng := RandomNumberGenerator.new()
		rng.seed = match_seed
		var game := Simulation.new(content, TEST_LEVEL, match_seed)
		_place_rafts(game, rng)
		var gold: int = game.state.gold
		game.apply({"type": "start_wave"})
		var profile: ShotProfile = ShotProfile.build(content, "lookout", 1, [])
		# Serpents not hurt enough reach the shore: both ends are needed.
		var fury: float = rng.randf_range(0.0, 0.12)
		while not game.is_over() and game.state.tick < LIMIT:
			game.step()
			_check_serpents(game, match_seed)
			if not game.state.enemies.is_empty() and rng.randf() < fury:
				var victim: Enemy = game.state.enemies[rng.randi_range(0, game.state.enemies.size() - 1)]
				if rng.randf() < 0.2:
					SimEffects.freeze(game.state, victim)
				else:
					SimEffects.deal_damage(game.state, victim, rng.randf_range(5.0, 80.0), "shot", profile)
		var lost: int = 0
		var escaped: int = 0
		var paid: int = 0
		for event: Dictionary in game.take_events():
			if event["type"] == "enemy_killed":
				paid += event["gold"]
			if event["type"] == "enemy_leaked":
				lost += event["vikings"].size()
				escaped += 1
				tolls[event["vikings"].size()] = true
		leaked += escaped
		killed += 2 - escaped
		check(game.is_won(), "seed %d: the wave never ends" % match_seed)
		equal(game.state.vikings.size(), 10 - lost, "seed %d: vikings" % match_seed)
		equal(game.state.wave_enemies, [0] as Array[int], "seed %d: enemies counted" % match_seed)
		# Each lost piece pays its share, a dead serpent the whole price.
		var price: int = content.enemies["sea_serpent"]["gold"]
		equal(game.state.gold - gold, 7 + paid, "seed %d: gold" % match_seed)
		check(paid >= (2 - escaped) * price and paid < 2 * price + (1 if escaped == 0 else 0),
				"seed %d: %d gold for %d dead serpents" % [match_seed, paid, 2 - escaped])
	var seen: Array[int] = tolls.keys()
	seen.sort()
	equal(seen, [1, 2] as Array[int], "vikings taken by a serpent, short or long (D-034)")
	check(leaked >= 10 and killed >= 10, "the test must see both ends: %d leaked, %d killed" % [leaked, killed])


func _place_rafts(game: Simulation, rng: RandomNumberGenerator) -> void:
	for attempt: int in 150:
		game.apply({
			"type": "place_raft", "raft": rng.randi_range(0, 2), "rotation": rng.randi_range(0, 3),
			"cell": Vector2i(rng.randi_range(0, game.state.grid.width - 1), rng.randi_range(0, game.state.grid.height - 1)),
		})


func _check_serpents(game: Simulation, match_seed: int) -> void:
	for enemy: Enemy in game.state.enemies:
		var pieces: Array[Enemy] = enemy.serpent.pieces
		check(pieces.has(enemy) and pieces[0].part == Serpent.HEAD, "seed %d: a piece without its head" % match_seed)
		var cell_index: int = SimGrid.index_at(enemy.pos)
		check(cell_index < 0 or game.state.grid.is_open_water(cell_index), "seed %d: a piece on land at %s" % [match_seed, enemy.pos])
		var place: int = pieces.find(enemy)
		if place > 0:
			# A gap is allowed while the pieces behind a lost one catch up.
			var gap: float = enemy.pos.distance_to(pieces[place - 1].pos)
			check(gap <= enemy.serpent.spacing * (enemy.serpent.length - pieces.size() + 1) + 0.01, "seed %d: a gap of %.2f" % [match_seed, gap])
