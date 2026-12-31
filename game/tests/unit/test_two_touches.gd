extends TestCase
## U-04: a touch on a card and one on the field, instead of a drag.

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i = SIZES[1]) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, content_with())
	_battle = _player.battle
	_battle.simulation.state.gold = 100
	_player.play(0.5)


func _close() -> void:
	_screen.free()


func _tap_button(mark: String) -> void:
	check(_player.tap_button(mark), "no visible button for " + mark)


func _tap_card(piece: Placement) -> void:
	_player.tap(_battle.place_of(piece))


func test_a_tower_a_rune_and_a_potion() -> void:
	for size: Vector2i in SIZES:
		_open(size)
		var s: SimState = _battle.simulation.state
		_tap_button("towers/spearman")
		_player.play(0.3)
		var open: Array[Vector2i] = _battle._field.planning.open_cells
		var free: Array[Vector2i] = _battle.chosen.free_cells()
		check(not free.is_empty() and open.size() == free.size() and open.all(free.has), "%s: the places are shown" % size)
		_player.tap_cell(free[0])
		equal([s.towers.size(), s.towers[0].cell, s.gold], [1, free[0], 96], "built on that cell")
		check(_battle.chosen == null and _battle._panels.home.visible, "one touch, one tower")
		_player.tap_cell(free[1])
		equal(s.towers.size(), 1, "the next touch builds nothing")
		s.runes.assign(["isa"])
		_player.play(0.3)
		_tap_button("runes/isa")
		_player.tap_cell(free[0])
		equal(s.towers[0].runes, ["isa"] as Array[String], "inscribed")
		s.potion = {"id": s.content.potions.keys()[0], "rune": ""}
		s.rafts[-1] = SimBazaar.EMPTY
		_player.play(0.3)
		_tap_card(Placement.for_potion(_battle.simulation))
		check(_battle._panels.info.visible, "a potion is explained")
		_player.tap_cell(free[0])
		check(s.potion.is_empty() and not s.towers[0].potion.is_empty(), "poured")
		_close()


func test_a_raft_turns_from_the_second_touch() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.rafts.assign(["trio", "single", "square"])
	_player.play(0.3)
	_tap_card(Placement.for_raft(_battle.simulation, 0))
	equal([_battle.chosen.raft, _battle.raft_turns.size()], [0, 0], "chosen as it is")
	_player.play(0.1)
	equal(_signs(), [[true, true], [false, false], [false, false]], "a frame, and what says that it turns")
	_tap_card(Placement.for_raft(_battle.simulation, 0))
	equal([_battle.chosen.rotation, _battle.raft_turns[0]], [1, 1], "then turned")
	_player.play(0.3)
	var open: Array[Vector2i] = _battle._field.planning.open_cells
	check(not open.is_empty(), "the places are shown")
	for cell: Vector2i in open:
		check(Placement.for_raft(_battle.simulation, 0, 1).land(SimGrid.center(cell)), "a touch on %s finds a place" % cell)
	_player.tap_cell(open[0])
	equal(s.rafts_bought, 1, "placed")
	check(s.grid.raft_at(open[0]) >= 0, "over the cell that was touched")
	for place: int in [1, 2]:
		_tap_card(Placement.for_raft(_battle.simulation, place))
		check(_battle.chosen != null, "chosen")
		_player.play(0.1)
		equal(_signs()[place], [true, false], "a frame, but it does not turn")
		_tap_card(Placement.for_raft(_battle.simulation, place))
		check(_battle.chosen == null, "nothing to turn: the second touch gives up")
	_close()


## The bazaar can change under the finger: nobody pays for what they have not chosen.
func test_a_new_bazaar_takes_away_what_is_in_the_hand() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	var gold: int = s.gold
	for step: String in ["pressed", "dragged", "chosen"]:
		s.rafts.assign(["trio", "single", "square"])
		s.potion = {}
		_player.play(0.5)
		var card: Vector2 = _battle.place_of(Placement.for_raft(_battle.simulation, 0))
		var goal: Vector2 = _battle.layout.to_canvas(SimGrid.center(Placement.for_raft(_battle.simulation, 0).open_cells()[0]))
		match step:
			"pressed":
				_player.press(card, true)
			"dragged":
				_player.hold(card, goal)
				check(_battle.placement != null, "in the hand")
			"chosen":
				_player.tap(card)
				check(_battle.chosen != null, "chosen")
		s.rafts.assign(["", "duo", "square"])
		s.emit("bazaar_changed")
		_battle._handle_events()
		_player.play(0.1)
		if step != "chosen":
			_player.press(goal if step == "dragged" else card, false)
			_player.play(0.1)
		check(_battle.placement == null and _battle.chosen == null, step + ": let go")
		equal([s.rafts_bought, s.gold], [0, gold], step + ": nothing is paid")
	_close()


## Frame and turn of each place of the bazaar.
func _signs() -> Array:
	return _battle._panels.home._places.map(func(place: BazaarPlace) -> Array: return [place._frame.visible, place._turn.visible])


## Everything that is not a place for the piece costs nothing.
func test_a_wrong_touch_spends_nothing() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.rafts.assign(["trio", "single", "duo"])
	s.runes.assign(["isa"])
	_battle.simulation.apply({"type": "build", "tower": "spearman", "cell": Placement.for_tower(_battle.simulation, "spearman").free_cells()[0]})
	_battle._handle_events()
	# The button that undoes covers a corner of the field.
	s.last_placement = {}
	_battle.advance(0.0)
	var gold: int = s.gold
	for piece: Placement in [Placement.for_tower(_battle.simulation, "spearman"), Placement.for_raft(_battle.simulation, 0), Placement.for_raft(_battle.simulation, 1), Placement.for_rune(_battle.simulation, "isa")]:
		var open: Array[Vector2i] = piece.open_cells()
		for y: int in s.grid.height:
			for x: int in s.grid.width:
				if open.has(Vector2i(x, y)):
					continue
				_battle.touch_card(piece)
				_player.tap_cell(Vector2i(x, y))
				check(_battle.chosen == null and _battle.placement == null, "a touch on (%d, %d) gives up" % [x, y])
				_battle.cancel()
	equal([s.gold, s.towers.size(), s.rafts_bought, s.runes], [gold, 1, 0, ["isa"] as Array[String]], "nothing spent")
	_battle.touch_card(Placement.for_tower(_battle.simulation, "spearman"))
	_player.tap(_battle.layout.shore.get_center())
	check(_battle.chosen == null, "nor on the shore")
	s.gold = 1
	_battle.touch_card(Placement.for_tower(_battle.simulation, "spearman"))
	_player.play(0.3)
	check(_battle._field.planning.open_cells.is_empty() and _battle._panels.info.visible, "too expensive: only explained")
	_player.tap_cell(Placement.for_tower(_battle.simulation, "spearman").free_cells()[0])
	equal([s.gold, s.towers.size()], [1, 1], "and not built")
	_close()


func test_the_finger_can_slide_away() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	_tap_button("towers/spearman")
	var cell: Vector2i = _battle.chosen.free_cells()[0]
	var at: Vector2 = _battle.layout.to_canvas(SimGrid.center(cell))
	_player.press(at, true)
	_battle.advance(0.0)
	check(_battle.placement != null and _battle.placement.cell == cell, "seen before the release")
	_player.move(_battle.layout.panel.get_center())
	_player.press(_battle.layout.panel.get_center(), false)
	_battle.advance(0.0)
	equal([s.towers.size(), s.gold], [0, 100], "let go away from the field")
	check(_battle.chosen == null, "and given up")
	_close()


func test_a_choice_ends_with_its_card() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	_battle.touch_card(Placement.for_raft(_battle.simulation, 0))
	SimBazaar.wave_over(s)
	_battle._handle_events()
	check(_battle.chosen == null, "other rafts, nothing chosen")
	_battle.touch_card(Placement.for_raft(_battle.simulation, 0))
	_tap_button("play")
	check(_battle.chosen == null and s.waves_started == 1, "the wave starts, nothing chosen")
	_close()
