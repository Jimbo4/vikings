extends TestCase
## The tutorial that is played (G-14): hints in the first match, that nobody has to follow.

const PHONE := Vector2i(270, 585)

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


## The whole game from its title, with a new save.
func _open(size: Vector2i = PHONE) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen)
	_battle = _player.battle


func _begin(difficulty: String = Difficulty.EASY) -> void:
	_battle.start(Content.load_default(), "fjord_01", 3, difficulty)
	_battle.uncover()


func _close() -> void:
	_screen.free()


func _hint() -> String:
	return _battle.tutorial.gesture


## The gesture of the hand, done for real.
func _follow() -> void:
	var tutorial: Tutorial = _battle.tutorial
	if tutorial.piece == null:
		_player.tap(_battle.wave_place())
	else:
		_player.drag(_battle.place_of(tutorial.piece), _battle.layout.to_canvas(tutorial.target))
	_player.play(0.2)


## The wave going on ends without anybody at the shore.
func _end_wave() -> void:
	var s: SimState = _battle.simulation.state
	s.spawn_queue.clear()
	s.enemies.clear()
	s.wave_enemies.fill(0)
	s.phase = SimState.PHASE_INTERMISSION
	s.gold = 20
	_player.play(5.0)


func test_five_gestures_in_the_first_match() -> void:
	for size: Vector2i in [Vector2i(270, 480), PHONE, Vector2i(360, 480)]:
		_open(size)
		_begin()
		_battle.tell_story()
		_player.play(2.0)
		equal(_hint(), "", "%s: the story comes first" % size)
		_player.hear_story()
		_player.play(0.5)
		equal(_hint(), "", "a quiet moment")
		_player.play(0.6)
		equal(_hint(), Lessons.TOWER, "a tower")
		check(_player.has_text(tr("tutorial.tower")), "somebody says why")
		_follow()
		equal([_battle.simulation.state.towers.size(), _hint()], [1, ""], "built where the hand says")
		_player.play(3.0)
		equal(_hint(), "", "time to think")
		_player.play(1.5)
		equal(_hint(), Lessons.WAVE, "the button of the wave")
		_follow()
		equal([_battle.simulation.state.waves_started, _hint()], [1, ""], "called")
		_end_wave()
		equal(_hint(), Lessons.RAFT, "a raft")
		var before: int = _battle.simulation.routes()[0].size()
		_follow()
		equal(_battle.simulation.state.rafts_bought, 1, "placed where the hand says")
		check(_battle.simulation.routes()[0].size() > before, "the way is longer")
		_player.play(5.0)
		equal(_hint(), "", "nothing left to show without runes")
		var s: SimState = _battle.simulation.state
		s.runes.assign(["kenaz"])
		_player.play(1.5)
		equal(_hint(), Lessons.RUNE, "the first rune")
		_follow()
		equal(s.towers[0].runes, ["kenaz"] as Array[String], "inscribed")
		s.runes.assign(["uruz"])
		_player.play(3.0)
		equal(_hint(), "", "a rune that fuses with nothing")
		s.runes.assign(["uruz", "isa"])
		_player.play(1.5)
		equal([_hint(), _battle.tutorial.piece.rune], [Lessons.FUSION, "isa"], "the friend of the first")
		_follow()
		equal(s.towers[0].runes, ["kenaz", "isa"] as Array[String], "fused")
		for gesture: String in Lessons.ALL:
			check(_battle.save.lessons.knows(gesture), gesture)
		_close()


## Any other touch hides everything for a while.
func test_corners_stay_while_the_piece_is_dragged() -> void:
	_open()
	_begin()
	_player.play(1.5)
	var tutorial: Tutorial = _battle.tutorial
	equal(tutorial.cells, [Vector2i(tutorial.target)] as Array[Vector2i], "around the cell")
	var card: Vector2 = _battle.place_of(tutorial.piece)
	_player.hold(card, card - Vector2(0.0, 150.0))
	equal([_hint(), tutorial.cells.size(), _battle._panels.tutorial._piece.piece], ["", 1, null], "no hand, but the corners")
	_player.press(card, false)
	_player.play(1.0)
	equal([_hint(), tutorial.cells.size()], ["", 0], "nothing after a touch")
	_player.play(4.0)
	equal(_hint(), Lessons.TOWER, "back after a few seconds")
	_player.tap(Vector2(135, 100))
	equal([_hint(), tutorial.cells.size()], ["", 0], "gone at the first touch")
	_close()


## The browser of a phone leaves a screen as short as this one. The hand is whole for the
## whole loop of each gesture, and the piece starts from the middle of its card.
func test_the_hand_stays_on_a_short_screen() -> void:
	_open(Vector2i(270, 480))
	_begin()
	_battle.tutorial.touched()
	for gesture: String in Lessons.ALL:
		var s: SimState = _battle.simulation.state
		if gesture == Lessons.RUNE:
			s.runes.assign(["raidho", "ansuz", "kenaz"])
		elif gesture == Lessons.FUSION:
			s.runes.assign(["uruz", "laguz", s.content.bindrunes.values().filter(func(data: Dictionary) -> bool: return data["runes"].has(s.towers[0].runes[0]))[0]["runes"].filter(func(rune: String) -> bool: return rune != s.towers[0].runes[0])[0]])
		_player.play(5.0)
		equal(_hint(), gesture, "the gesture to look at")
		var hint: TutorialHand = _battle._panels.tutorial
		var hand: SpriteSheet = SpriteSheet.find("ui/hand")
		for step: int in 26:
			hint._now = hint._since + step * 0.1
			var pose: Dictionary = hint._pose()
			if pose.is_empty():
				continue
			var seen: Rect2 = hand.visible_region(pose["frame"])
			seen.position += pose["tip"].round() - hand.pivot
			check(Rect2(0, 0, 270, 480).encloses(seen), "%s after %.1f s: %s" % [gesture, step * 0.1, seen])
		if _battle.tutorial.piece != null:
			hint._now = hint._since + TutorialHand.PRESSED
			hint._move_piece()
			var start: Vector2 = _battle.layout.field + _battle.tutorial.piece.held_at * BattleLayout.CELL
			check(start.distance_to(_battle.place_of(_battle.tutorial.piece)) < 0.5, "%s starts from its card" % gesture)
		_follow()
		if gesture == Lessons.WAVE:
			_end_wave()
	_close()


func test_sentences_fit_in_a_line() -> void:
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		for gesture: String in Lessons.ALL:
			check(UiKit.text_width(tr("tutorial." + gesture)) < TutorialHand.TEXT_WIDTH, "%s %s" % [language, gesture])
	TranslationServer.set_locale("it")


func test_hints_never_stop_anything() -> void:
	_open()
	_begin()
	_player.play(1.5)
	equal(_hint(), Lessons.TOWER, "shown")
	_player.tap(_battle.wave_place())
	equal(_battle.simulation.state.waves_started, 1, "the wave starts all the same")
	_player.play(0.1)
	equal(_hint(), "", "and the hint waits")
	_end_wave()
	equal(_hint(), Lessons.TOWER, "it comes back")
	_battle.simulation.state.waves_started = 2
	_battle.simulation.state.gold += 1
	_player.play(5.0)
	equal(_hint(), "", "after two pauses it gives up")
	_close()


func test_what_the_player_does_alone_is_not_explained() -> void:
	_open()
	_begin(Difficulty.MEDIUM)
	_player.play(6.0)
	equal(_hint(), "", "only at the gentlest difficulty")
	_battle.play({"type": "build", "tower": "spearman", "cell": Placement.for_tower(_battle.simulation, "spearman").free_cells()[0]})
	_begin()
	_player.play(1.5)
	check(_battle.simulation.state.tutorial and _hint() == "", "a tower is no news")
	_close()


func test_who_has_won_sees_nothing_until_they_ask() -> void:
	_open()
	_battle.save.progress = Progress.from_data({"levels": {"fjord_01": {"easy": ["won"]}}})
	_begin()
	_player.play(6.0)
	check(not _battle.simulation.state.tutorial and _hint() == "", "nothing")
	_player.tap_button("pause")
	_player.play(0.1)
	check(_player.tap_button(tr("ui.tutorial")), "in the pause")
	check(not _battle.paused, "the match goes on")
	_player.play(5.0)
	equal(_hint(), Lessons.TOWER, "from the beginning")
	SimWaves._finish(_battle.simulation.state, SimState.PHASE_LOST)
	_battle._handle_events()
	check(not _battle.save.lessons.is_asked, "until the match ends")
	_close()


func test_lessons_in_the_file() -> void:
	var content: Content = Content.load_default()
	var lessons := Lessons.new()
	check(lessons.is_first_match(content, Progress.new(), "fjord_01", Difficulty.EASY), "a new player")
	check(not lessons.is_first_match(content, Progress.new(), "fjord_02", Difficulty.EASY), "only the first level")
	var simulation := Simulation.new(content, "fjord_01", 1, {"difficulty": Difficulty.EASY, "tutorial": true})
	check(lessons.learn({"type": "wave_started"}, simulation) and not lessons.learn({"type": "wave_started"}, simulation), "learned once")
	var copy: Lessons = Lessons.from_data(JSON.parse_string(JSON.stringify(lessons.to_data())))
	check(copy.knows(Lessons.WAVE) and not copy.knows(Lessons.RAFT) and copy.is_on(simulation), "the same after closing the game")
	copy.finish(simulation)
	copy = Lessons.from_data(JSON.parse_string(JSON.stringify(copy.to_data())))
	check(not copy.is_on(simulation) and not copy.is_first_match(content, Progress.new(), "fjord_01", Difficulty.EASY), "the first match is over")
	for wrong: Variant in [null, 3.0, [], {"learned": "wave", "over": 1.0, "asked": "yes"}, {"learned": [3.0, {}, "gold"]}]:
		equal(Lessons.from_data(wrong).to_data(), Lessons.new().to_data(), str(wrong))


## The waves with a rune do not change, only which runes they bring.
func test_a_fusion_by_the_eighth_wave() -> void:
	var content: Content = Content.load_default()
	for match_seed: int in 300:
		var usual := Simulation.new(content, "fjord_01", match_seed, {"difficulty": Difficulty.EASY})
		var first := Simulation.new(content, "fjord_01", match_seed, {"difficulty": Difficulty.EASY, "tutorial": true})
		var is_same_rhythm: bool = range(20).all(func(wave: int) -> bool: return (usual.state.planned_runes[wave] == "") == (first.state.planned_runes[wave] == ""))
		check(is_same_rhythm, "seed %d: same waves" % match_seed)
		var runes: Array[String] = first.state.planned_runes.slice(0, SimRunes.TUTORIAL_FUSION - 1).filter(func(rune: String) -> bool: return rune != "")
		check(runes.size() >= 2, "seed %d: %s" % [match_seed, runes])
		for i: int in range(1, runes.size()):
			check(not ShotProfile.bindrunes_of(content, [runes[i - 1], runes[i]] as Array[String]).is_empty(), "seed %d: %s" % [match_seed, runes])


func test_a_saved_tutorial_goes_on() -> void:
	var content: Content = Content.load_default()
	for match_seed: int in 5:
		var simulation := Simulation.new(content, "fjord_01", match_seed, {"difficulty": Difficulty.EASY, "tutorial": true})
		simulation.apply({"type": "start_wave"})
		simulation.step(200)
		var again: Simulation = SavedMatch.restore(content, JSON.parse_string(JSON.stringify(SavedMatch.pack(simulation))))
		check(again != null and again.state.tutorial, "continued")
		equal(again.state.planned_runes, simulation.state.planned_runes, "with the same runes")
