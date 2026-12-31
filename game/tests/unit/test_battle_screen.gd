extends TestCase
## Plays the real game screen with simulated touches.

const PHONE := Vector2i(270, 585)
const ROCK := Vector2i(4, 2)
const SEA := Vector2i(2, 9)

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i = PHONE) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, content_with(ELITES_ALWAYS), 1, TEST_LEVEL)
	_battle = _player.battle


func _close() -> void:
	_screen.free()


## A first tower, out of the way.
func _settle() -> void:
	Laboratory.add_tower(_battle.simulation, "spearman", Vector2i(1, 1))
	_battle.advance(0.0)


func _cell(cell: Vector2i) -> Vector2:
	return _battle.layout.to_canvas(SimGrid.center(cell))


func _card(mark: String) -> Vector2:
	return ScreenPlayer._find_button(_battle, mark).get_global_rect().get_center()


func _tap_cell(cell: Vector2i) -> void:
	_player.tap_cell(cell)


func _tap_button(mark: String) -> void:
	check(_player.tap_button(mark), "no visible button for " + mark)


func _play(seconds: float) -> void:
	_player.play(seconds)


func test_tower_dragged_from_its_card() -> void:
	_open()
	var card: Vector2 = _card("towers/spearman")
	_player.hold(card, _cell(ROCK) + Vector2(20, 9))
	equal(_battle.placement.cell, ROCK, "it snaps to the closest rock")
	check(_battle.simulation.state.towers.is_empty(), "nothing is built before the release")
	_player.press(_cell(ROCK), false)
	equal(_battle.simulation.state.towers.size(), 1, "towers")
	equal(_battle.simulation.state.gold, 11, "gold")
	check(_battle.placement == null, "the drag ends")
	_player.drag(card, _cell(Vector2i(0, 3)))
	_player.drag(card, _battle.layout.panel.get_center())
	equal(_battle.simulation.state.gold, 11, "dropping far from any rock or on the panel costs nothing")
	_battle.simulation.state.gold = 0
	_player.hold(card, _cell(ROCK))
	check(_battle.placement == null and _player.has_text(tr("error.not_enough_gold")), "too expensive to pick up")
	_close()


## Moves a finger that is already down.
func _slide(pos: Vector2) -> void:
	var touch := InputEventMouseMotion.new()
	touch.device = InputEvent.DEVICE_ID_EMULATION
	touch.button_mask = MOUSE_BUTTON_MASK_LEFT
	touch.position = pos
	_screen.push_input(touch, true)
	_battle.advance(ScreenPlayer.FRAME)


## D-032: the piece is always in sight, one cell above the finger, wherever it goes.
func test_piece_follows_the_finger_everywhere() -> void:
	_open()
	_battle.simulation.state.rafts.assign(["single", "duo", "square"])
	_settle()
	var panel: Rect2 = _battle.layout.panel
	# Panel, shore, rock, open water, between two cells, cliff, above the field.
	var places: Array[Vector2] = [
		panel.position + Vector2(100, 50), panel.position + Vector2(200, 20), panel.position - Vector2(-90, 10), _cell(ROCK), _cell(Vector2i(4, 6)),
		_cell(Vector2i(4, 6)) + Vector2(7, 11), _cell(Vector2i(0, 4)), Vector2(3, 3), panel.position + Vector2(20, 90),
	]
	for card: String in ["towers/spearman", "raft_duo", "raft_square"]:
		_player.press(_card(card), true)
		for place: Vector2 in places:
			_slide(place)
			check(_battle.dragged.piece != null and _battle.dragged.is_visible_in_tree(), "%s in sight at %s" % [card, place])
			var above: float = BattleLayout.CELL * (1.5 if card == "raft_square" else 1.0)
			check((_battle.dragged.point * BattleLayout.FIELD_SCALE).distance_to(place - Vector2(0, above)) < 0.01, "%s at %s, finger at %s" % [card, _battle.dragged.point, place])
		check(ScreenPlayer._find_button(_battle, card).find_children("*", "", true, false).any(func(child: Node) -> bool: return child is Icon and child.symbol.ends_with(card) and not child.visible), "empty card")
		_player.press(places[-1], false)
		_play(0.3)
		check(_battle.dragged.piece == null, "back on its card")
	equal(_battle.simulation.state.gold, 15, "nothing spent")
	_close()


func test_light_shows_where_the_piece_falls() -> void:
	_open()
	var finger := Vector2(0, BattleLayout.CELL)
	_player.press(_card("towers/spearman"), true)
	_slide(_cell(ROCK) + finger + Vector2(9, 6))
	equal(_battle.placement.cell, ROCK, "the closest rock")
	check(_battle.placement.can_confirm(), "green")
	_slide(_cell(Vector2i(4, 5)) + finger)
	equal(_battle.placement.cell, Vector2i(4, 5), "far from the rocks, the cell below")
	check(not _battle.placement.can_confirm(), "red")
	_player.press(_cell(Vector2i(4, 5)) + finger, false)
	equal(_battle.simulation.state.gold, 15, "a wrong drop costs nothing")
	check(_battle.simulation.state.towers.is_empty() and _battle.placement == null, "nothing is built")
	check(_battle.dragged.piece != null, "it flies back")
	_play(0.3)
	check(_battle.dragged.piece == null and ScreenPlayer._find_button(_battle, "towers/spearman").get_child(0).visible, "to its card")
	_player.press(_card("towers/spearman"), true)
	_slide(_cell(ROCK) + finger + Vector2(9, 6))
	_player.press(_cell(ROCK) + finger, false)
	equal(_battle.simulation.state.towers.size(), 1, "built")
	equal(_battle.dragged.falling_cell(), ROCK, "it falls into its cell")
	_play(0.2)
	check(_battle.dragged.piece == null, "and stays there")
	_close()


## The bottom panel hides pause, speed and next wave: any touch out of a card gives them back,
## and so does its cross.
func test_every_card_closes_with_a_touch() -> void:
	for size: Vector2i in [Vector2i(270, 585), Vector2i(270, 480), Vector2i(360, 480)]:
		_open(size)
		_battle.start(content_with(), "fjord_02", 1)
		var s: SimState = _battle.simulation.state
		s.gold = 1000
		s.runes.assign(["isa"])
		var rock: Vector2i = _spot("build")
		_battle.play({"type": "build", "tower": "spearman", "cell": rock})
		s.rafts.assign(["single", "single", "single"])
		var sea: Vector2i = _spot("place_raft")
		_battle.play({"type": "place_raft", "raft": 0, "cell": sea, "rotation": 0})
		s.tower_at[rock].runes.assign(["kenaz", "isa", "hagalaz"])
		SimCommands.refresh_profiles(s)
		_battle.simulation.take_events()
		_play(1.0)
		var panel: Rect2 = _battle.layout.panel
		var shore: Rect2 = _battle.layout.shore
		var viking: Vector2 = _battle.voices.head_of("viking_09") + Vector2(0, 6)
		var cards: Dictionary[String, Callable] = {
			"tower": _tap_cell.bind(rock), "slab": _tap_cell.bind(sea),
			"tower of the shop": _tap_button.bind("towers/spearman"), "rune": _tap_button.bind("runes/isa"),
		}
		for card: String in cards:
			var out: Array[Vector2] = [Vector2(panel.position.x + 135, 5), Vector2(panel.position.x + 200, shore.position.y + 1), _cell(_spot("place_raft")), viking]
			for pos: Vector2 in out:
				cards[card].call()
				_battle.advance(0.0)
				check(_battle.has_card() and not _battle._panels.hud.visible, "%s opens at %s" % [card, size])
				_check_close(card)
				if _battle.is_on_panel(pos):
					_battle.cancel()
					continue
				_player.tap(pos)
				check(not _battle.has_card() and _battle._panels.hud.visible, "%s closed by a touch at %s of %s" % [card, pos, size])
			cards[card].call()
			_battle.advance(0.0)
			_player.tap(Vector2(panel.position.x + 60, panel.end.y - 1))
			check(_battle.has_card(), card + ": a touch on the card itself")
			_tap_button("close")
			check(not _battle.has_card(), card + ": the cross")
		_close()


## The cross can be touched, in the corner, and no text is under its sign.
func _check_close(card: String) -> void:
	for panel: Control in [_battle._panels.tower, _battle._panels.raft, _battle._panels.info]:
		if not panel.visible:
			continue
		var close: Button = panel.get_node("close")
		check(minf(close.size.x, close.size.y) >= UiKit.TOUCH and close.get_global_rect().end.x == _battle.layout.panel.end.x, card + ": the cross is in the corner")
		var mark := Rect2(close.global_position + Vector2(11, 6), Vector2(12, 12))
		for label: Label in panel.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and label.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER:
				var width: float = minf(UiKit.text_width(label.text, label.get_theme_font("font")), 246.0)
				var from: float = label.global_position.x if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else label.get_global_rect().end.x - width
				check(not mark.intersects(Rect2(from, label.global_position.y, width, 8.0)), "%s: \"%s\" under the cross" % [card, label.text])


## G-32: a touch explains and buys nothing, a drag buys and explains nothing.
func test_touch_explains_and_drag_buys() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	_battle.start(content_with(), "fjord_01", 1)
	s = _battle.simulation.state
	s.runes.assign(["isa"])
	s.gold = 100
	_battle.advance(0.0)
	var before: int = _battle.simulation.state_hash()
	for card: Array in [["towers/spearman", tr("tower.spearman.desc")], ["runes/isa", tr("rune.isa.desc")], ["?", tr("ui.tower_to_come")]]:
		_tap_button(card[0])
		check(_battle._panels.info.visible and not _battle._panels.home.visible, card[0] + ": the explanation takes the place of the shop")
		check(_player.has_text(card[1]), card[0])
		_tap_button("close")
		check(_battle.explained == null and _battle._panels.home.visible, "back to the shop")
	equal(_battle.simulation.state_hash(), before, "nothing changes")
	_player.drag_card("towers/spearman", _spot("build"))
	check(_battle.explained == null, "no explanation after a drag")
	equal(s.towers.size(), 1, "built")
	_tap_button("towers/spearman")
	_player.tap_cell(Vector2i(5, 6))
	check(_battle.explained == null, "a touch on the field closes it")
	_close()


func test_explanations_fit_the_panel() -> void:
	_open()
	for language: String in ["en", "it"]:
		TranslationServer.set_locale(language)
		_battle.start(content_with(), "fjord_01", 1)
		var content: Content = _battle.simulation.state.content
		var pieces: Array = content.runes.keys().map(func(id: String) -> Placement: return Placement.for_rune(_battle.simulation, id))
		pieces.append_array(_battle.simulation.state.hand.slice(1).map(func(id: String) -> Placement: return Placement.for_tower(_battle.simulation, id)))
		for type: String in content.towers:
			_battle.simulation.state.unlocked.append(type)
			pieces.append(Placement.for_tower(_battle.simulation, type))
		for piece: Placement in pieces:
			_battle.explained = piece
			_battle.advance(0.0)
			for part: Control in _battle._panels.info._page.get_children():
				if part is Label:
					var place: String = "%s %s%s: %s" % [language, piece.tower_type, piece.rune, part.text]
					check(part.position.y + part.size.y <= BattleLayout.PANEL_HEIGHT, "too low, " + place)
					check(not part.text.contains("{") and part.text != "", "blanks, " + place)
					var room: float = BattleLayout.WIDTH - part.position.x
					check(part.autowrap_mode != TextServer.AUTOWRAP_OFF or part.horizontal_alignment != UiKit.LEFT or UiKit.text_width(part.text) <= room, "too wide, " + place)
	TranslationServer.set_locale("it")
	_close()


## The clock of the player, not the one of the match.
func test_numbers_in_real_time() -> void:
	var content: Content = content_with({"rules.pace": 0.5})
	equal([RealTime.of(content, "cooldown", 1.2), RealTime.of(content, "speed", 1.2), RealTime.of(content, "damage", 1.2)], [2.4, 0.6, 1.2], "seconds, speed and the rest")
	var numbers: String = RealTime.fill("{dps} {duration} {damage_ratio}", {"dps": 2.0, "duration": 2.5, "damage_ratio": 0.2}, content)
	equal(numbers, "1 5 10%", "a rune: its share of the hit is each second too")


func test_a_raft_as_the_first_move() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.rafts.assign(["single", "duo", "bend"])
	_battle.advance(0.0)
	equal(ScreenPlayer._find_button(_battle, "raft_bend").modulate, Color.WHITE, "the card is lit")
	check(_player.drag_card("raft_bend", Vector2i(4, 4)), "raft card")
	check(s.rafts_bought == 1 and s.towers.is_empty(), "bought without towers")
	_tap_button("play")
	equal(s.waves_started, 1, "the wave starts")


## D-067: the check follows the boats while the finger stays still.
func test_a_raft_dragged_during_a_wave() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.rafts.assign(["single", "duo", "bend"])
	var boat: Enemy = Laboratory.add_enemy(_battle.simulation, "skiff", SimGrid.center(s.grid.entries[0]))
	_battle.advance(0.0)
	var ahead := SimGrid.NO_CELL
	for cell: Vector2i in SimGrid.route(boat.way, boat.next).slice(2):
		if ahead == SimGrid.NO_CELL and _battle.simulation.check({"type": "place_raft", "raft": 0, "cell": cell, "rotation": 0}) == "":
			ahead = cell
	_player.hold(_card("raft_single"), _cell(ahead))
	check(_battle.placement.can_confirm() and _battle.placement.cell == ahead, "free")
	for i: int in 200:
		if boat.next == ahead:
			break
		_play(0.05)
	equal(_battle.placement.error, "enemy_in_the_way", "a boat has come")
	for i: int in 200:
		if boat.cell != ahead and boat.next != ahead:
			break
		_play(0.05)
	check(_battle.placement.can_confirm(), "gone: " + _battle.placement.error)
	_player.press(_cell(ahead), false)
	equal(s.rafts_bought, 1, "bought")
	check(not _player.tap_button("undo"), "it stays")
	_close()


func test_undo_the_last_placement() -> void:
	_open()
	var before: int = _battle.simulation.state_hash()
	_settle()
	check(not _player.tap_button("undo"), "nothing to undo yet")
	_battle.simulation.state.rafts.assign(["single", "duo", "bend"])
	_battle.advance(0.0)
	before = _battle.simulation.state_hash()
	check(_player.drag_card("raft_bend", Vector2i(4, 4)), "raft card")
	equal(_battle.simulation.state.rafts_bought, 1, "raft bought")
	_tap_button("undo")
	equal(_battle.simulation.state_hash(), before, "as before the raft")
	_player.drag_card("towers/spearman", ROCK)
	_tap_button("undo")
	equal(_battle.simulation.state.gold, 15, "gold")
	check(_battle.simulation.state.towers.size() == 1 and not _player.tap_button("undo"), "only one step")
	_player.drag_card("towers/spearman", ROCK)
	_battle.call_wave()
	_battle.advance(0.0)
	check(not _player.tap_button("undo"), "too late when the wave starts")
	_close()


func test_upgrade_and_sell() -> void:
	_open()
	_battle.simulation.state.gold = 1000
	_battle.play({"type": "build", "tower": "catapult", "cell": ROCK})
	_tap_cell(ROCK)
	_tap_button("up")
	equal(_battle.simulation.state.towers[0].grade, 2, "grade")
	_tap_button(_battle.tr("ui.sell"))
	check(_battle.simulation.state.towers.is_empty(), "sold")
	check(_battle.selected == null, "nothing stays selected")
	_close()


func test_wave_pause_and_speed() -> void:
	_open()
	_battle.play({"type": "build", "tower": "spearman", "cell": ROCK})
	_battle.call_wave()
	_play(8.0)
	check(_battle.simulation.state.has_enemies(), "enemies arrive")
	_tap_button("pause")
	var tick: int = _battle.simulation.state.tick
	_play(1.0)
	equal(_battle.simulation.state.tick, tick, "paused")
	_tap_button("play")
	_tap_button("speed")
	_play(1.0)
	check(absi(_battle.simulation.state.tick - tick - 30) <= 1, "double speed")
	_close()


func test_layout_fits_every_shape() -> void:
	for size: Vector2 in [Vector2(270, 480), Vector2(270, 585), Vector2(270, 625), Vector2(360, 480), Vector2(640, 480)]:
		for margins: Vector2 in [Vector2.ZERO, Vector2(31, 19)]:
			var layout := BattleLayout.new(size, Vector2i(11, 15), margins.x, margins.y)
			check(layout.field_size.x <= BattleLayout.WIDTH, "%s: field inside the column" % size)
			check(layout.field.y >= 0.0 and layout.left >= 0.0, "%s: field inside" % size)
			check(layout.shore.size.y >= BattleLayout.SHORE_MIN, "%s: shore visible" % size)
			check(layout.panel.size.y >= BattleLayout.PANEL_HEIGHT, "%s: panel complete" % size)


func test_raft_turned_and_dragged() -> void:
	_open()
	_battle.simulation.state.rafts.assign(["single", "duo", "bend"])
	_battle.advance(0.0)
	_tap_button("raft_duo")
	equal(_battle.raft_turns.size(), 0, "a touch chooses it")
	_tap_button("raft_duo")
	equal(_battle.raft_turns, {1: 1} as Dictionary[int, int], "the next one turns it")
	_player.hold(_card("raft_duo"), _cell(Vector2i(5, 4)))
	check(_battle.placement.can_confirm(), "the raft fits: " + _battle.placement.error)
	equal(_battle.placement.cells[0].x, _battle.placement.cells[1].x, "upright")
	_player.press(_cell(Vector2i(5, 4)), false)
	equal(_battle.simulation.state.rafts_bought, 1, "rafts bought")
	equal(_battle.simulation.state.gold, 12, "gold")
	equal(_battle.raft_turns.size(), 0, "the next one starts straight")
	_close()


func test_locked_tower_opens_with_a_party() -> void:
	_open()
	_battle.start(content_with(), "fjord_01", 1)
	var s: SimState = _battle.simulation.state
	s.gold = 100
	var type: String = s.hand[1]
	# As many coins as the number of its wave: the price must still take the place of it.
	s.content.towers[type]["cost"] = 4
	_battle.advance(0.0)
	check(_player.tap_button("?"), "nobody knows which one")
	check(_player.has_text(tr("ui.guardian_brings").format({"guardian": tr("enemy.smuggler.name"), "wave": 4})), "who brings it, and when")
	_tap_button("close")
	_player.hold(_card("?"), _cell(Vector2i(5, 5)))
	check(_battle.placement == null, "it cannot be picked up")
	_player.press(Vector2.ZERO, false)
	s.unlocked.append(type)
	s.emit("tower_unlocked", {"tower_type": type, "pos": Vector2(4, 4)})
	_battle._handle_events()
	_play(0.3)
	check(not _player.tap_button("towers/" + type), "the party comes first")
	_play(1.0)
	var row: Array[Node] = _battle._panels.home._prices[1].get_children()
	check(not row.any(func(node: Node) -> bool: return node is Icon and node.symbol == "wave"), "price instead of the wave")
	check(_player.drag_card("towers/" + type, _spot("build")), "its card")
	equal(s.towers.size(), 1, "built")
	_close()


func test_only_the_cells_in_the_way_are_crossed() -> void:
	var simulation := Simulation.new(content_with(), TEST_LEVEL, 1)
	simulation.state.rafts.assign(["duo", "single", "bend"])
	equal(simulation.preview_raft(0, Vector2i(2, 2))["blocked"], [Vector2i(3, 2)] as Array[Vector2i], "a rock on the right")
	equal(simulation.preview_raft(0, Vector2i(4, 4))["blocked"].size(), 0, "free water")


## D-042: a second of the match lasts longer than a real one, and twice as fast is
## twice as fast.
func test_pace() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	_play(4.0)
	equal(s.tick, 60, "ticks in four seconds")
	_battle.toggle_speed()
	_play(4.0)
	equal(s.tick, 180, "and in four fast ones")
	_close()


## D-038: from the bag onto one tower, and nowhere else.
func test_rune_dragged_onto_a_tower() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.gold = 100
	_battle.play({"type": "build", "tower": "spearman", "cell": ROCK})
	s.runes.assign(["kenaz", "isa"])
	# The forecast shows the next one with the same icon.
	s.planned_runes[0] = "thurisaz"
	_play(0.2)
	_tap_button("runes/isa")
	check(_player.has_text(tr("rune.isa.desc")), "a touch explains it")
	_tap_button("close")
	_player.drag(_card("runes/kenaz"), _cell(Vector2i(4, 5)))
	equal(s.runes.size(), 2, "on the water it goes back to the bag")
	_play(0.3)
	_player.drag(_card("runes/kenaz"), _cell(ROCK))
	equal(s.tower_at[ROCK].runes, ["kenaz"] as Array[String], "inscribed")
	equal(s.runes, ["isa"] as Array[String], "left in the bag")
	_close()


func test_full_tower_asks_which_rune_goes() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.gold = 100
	_battle.play({"type": "build", "tower": "spearman", "cell": ROCK})
	s.tower_at[ROCK].runes.assign(["kenaz", "isa", "uruz"])
	s.runes.assign(["berkano", "isa"])
	s.planned_runes[0] = "thurisaz"
	_play(0.2)
	_player.drag(_card("runes/berkano"), _cell(ROCK))
	_battle.advance(0.0)
	check(_player.has_text(tr("ui.replace")), "the question")
	_tap_cell(Vector2i(4, 5))
	equal(s.runes.size(), 2, "closing keeps the rune")
	_play(0.3)
	_player.drag(_card("runes/berkano"), _cell(ROCK))
	_battle.advance(0.0)
	_tap_button("runes_large/isa")
	equal(s.tower_at[ROCK].runes, ["kenaz", "berkano", "uruz"] as Array[String], "the second rune is replaced")
	equal(s.runes, ["isa"] as Array[String], "the old one is lost")
	check(_player.open_window() is DiscoveryWindow, "new bindrunes are announced")
	_close()


func test_bag_with_many_runes() -> void:
	_open()
	var s: SimState = _battle.simulation.state
	s.runes.assign(["kenaz", "isa", "isa", "berkano", "hagalaz", "thurisaz"])
	s.planned_runes[0] = "laguz"
	_battle.advance(0.0)
	check(_player.has_text("2"), "copies are counted")
	for page: Array in [["kenaz", "+3"], ["berkano", "+3"], ["thurisaz", "+4"]]:
		_tap_button("runes/" + page[0])
		_tap_button("close")
		_tap_button(page[1])
		_battle.advance(0.0)
	_tap_button("runes/kenaz")
	_close()


func test_eye_of_odin_asks_to_choose() -> void:
	_open()
	_battle.save.tree.loadout.nodes.assign({"odins_eye": 1})
	_battle.start(content_with(), TEST_LEVEL, 1)
	var s: SimState = _battle.simulation.state
	SimRunes.fall(s, 0, Vector2.ZERO)
	var rune: String = s.offers[0][1]
	_battle._handle_events()
	_play(0.5)
	equal(s.tick, 0, "the battle waits for the choice")
	_tap_button("runes_large/" + rune)
	equal(s.runes, [rune] as Array[String], "the bag")
	check(_player.open_window() == null, "the window closes")
	_close()


## D-042: everything is below the field; who comes next is explained by a touch.
func test_next_wave_is_explained_in_the_panel() -> void:
	_open(Vector2i(270, 480))
	_battle.start(content_with(ELITES_ALWAYS), "fjord_01", 1)
	var s: SimState = _battle.simulation.state
	for wave: int in s.level["waves"].size():
		s.waves_started = wave
		_battle.advance(0.0)
		_tap_button("forecast")
		check(_battle._panels.info.visible, "wave %d is explained" % (wave + 1))
		var rune: String = _battle.simulation.next_rune()
		check(rune == "" or _player.has_text("%s: %s" % [tr("elite.%s.name" % rune), tr("elite.%s.desc" % rune)]), "its elite")
		var seen: int = 0
		for part: Node in _battle._panels.info._page.get_children():
			if part is LayerMarks:
				seen += 1
			elif part is Label:
				check(part.position.y + part.size.y <= BattleLayout.PANEL_HEIGHT, "wave %d, too low: %s" % [wave + 1, part.text])
		equal(seen, Hud.coming(_battle.simulation).size(), "every type")
		_tap_button("close")
	for button: Button in _battle._panels.find_children("*", "Button", true, false):
		check(not button.is_visible_in_tree() or button.get_global_rect().position.y > _battle.layout.shore.position.y, "a button over the field")
	_close()


func test_pause_has_words_and_asks_before_starting_over() -> void:
	_open()
	_battle.play({"type": "build", "tower": "spearman", "cell": ROCK})
	_tap_button("pause")
	_battle.advance(0.0)
	var first: Simulation = _battle.simulation
	check(_player.has_text(tr("ui.shake")) and _player.has_text(tr("ui.yes")), "words")
	_tap_button("shake_on")
	_battle.advance(0.0)
	check(_player.has_text(tr("ui.no")), "switched off")
	_tap_cell(ROCK)
	check(_battle.selected == null, "nothing else can be touched")
	_tap_button(tr("ui.restart"))
	_battle.advance(0.0)
	check(_battle.simulation == first, "it asks first")
	_tap_button(tr("ui.sure"))
	check(_battle.simulation != first and not _battle.paused, "a new match")
	_close()


func test_windows_stay_inside_the_smallest_screen() -> void:
	_open(Vector2i(270, 480))
	_battle.simulation.state.offers.append(["kenaz", "isa"])
	_battle._panels.runes.open_next()
	var window: Rect2 = _player.open_window().body.get_global_rect()
	check(Rect2(Vector2.ZERO, _screen.size).encloses(window), str(window))
	_close()


## G-21: touching a viking makes him talk, without stopping the game.
func test_touched_viking_answers() -> void:
	_open()
	var shore: ShoreView = _battle._field.shore
	var place: Vector2 = shore.place_of("viking_04") - Vector2(0, 8)
	_player.tap(place)
	equal(shore.talking, "viking_04", "who talks")
	check(not _battle.is_stopped(), "the game goes on")
	_player.tap(shore.place_of("viking_05") - Vector2(0, 8))
	equal(shore.talking, "viking_05", "the next one replaces him")
	_battle.voices.jump({"enemy": 0, "enemy_type": "skiff", "vikings": ["viking_01"], "pos": Vector2(4, 11), "left": 9})
	_battle.advance(0.0)
	equal(shore.talking, "", "who jumps goes first")
	_player.tap(place)
	equal(shore.talking, "", "and is not interrupted")
	_play(10.0)
	check(_battle._panels.shouts._bubble == null, "bubbles end")
	_close()


func test_defeat_and_new_match() -> void:
	_open()
	_player.play_with(IdleBot.new(), 400.0)
	check(_battle.simulation.is_over() and not _battle.simulation.is_won(), "nobody defends the shore")
	check(_player.open_window() is EndWindow, "the result is shown")
	_play(0.5)
	_tap_button(_battle.tr("ui.again"))
	equal(_battle.simulation.state.vikings.size(), 10, "vikings of the new match")
	check(_player.open_window() == null, "the window closes")
	_close()


func test_full_match_through_the_screen() -> void:
	_open()
	_battle.simulation.state.gold = 100
	var bot: Bot = load("res://tools/example_bot.gd").new()
	bot.start(_battle.simulation)
	_player.play_with(bot, 600.0)
	check(_battle.simulation.is_over(), "the match ends")
	equal(_battle.simulation.state.waves_started, 3, "waves")
	check(_player.open_window() is EndWindow, "the result is shown")
	_close()


func test_mountains_cover_each_cliff_once() -> void:
	var map: Array = content_with().levels[TEST_LEVEL]["map"]
	var is_cliff: Callable = func(cell: Vector2i) -> bool: return map[maxi(cell.y, 0)][clampi(cell.x, 0, map[0].length() - 1)] == "X"
	var covered: Dictionary[Vector2i, bool] = {}
	for mountain: Mountains in Mountains.arrange(is_cliff, Vector2i(map[0].length(), map.size())):
		for cell: Vector2i in mountain.cells:
			check(is_cliff.call(cell) and not covered.has(cell), "cell %s" % cell)
			covered[cell] = true
	for y: int in map.size():
		for x: int in map[0].length():
			equal(covered.has(Vector2i(x, y)), is_cliff.call(Vector2i(x, y)), "cell %d, %d" % [x, y])


## No wave of any level goes out of its button, and no picture covers a number.
func test_forecast_fits_whoever_comes() -> void:
	_open()
	var content: Content = Content.load_default()
	for level: String in content.levels:
		var simulation := Simulation.new(content, level, 1, {"difficulty": "hard"})
		for wave: int in simulation.state.level["waves"].size():
			simulation.state.waves_started = wave
			_battle._panels.hud._show_forecast(Hud.coming(simulation))
			var last: float = 0.0
			for part: Control in _battle._panels.hud._next.get_children().filter(func(child: Node) -> bool: return child is Label or child.clip_contents):
				check(part.position.x >= last - Hud.NUMBER_OVERLAP, "%s, wave %d: one over the other" % [level, wave + 1])
				last = part.position.x + (UiKit.text_width(part.text, UiKit.SAGA) if part is Label else part.size.x)
			check(last > 0.0 and last <= Hud.FORECAST_WIDTH + 1.0, "%s, wave %d: up to %s" % [level, wave + 1, last])
	_close()


## Peaks, trees and smoke never cover a cell where a tower or a raft can be.
func test_nothing_rises_over_a_cell_to_build_on() -> void:
	var levels: Dictionary = Content.load_default().levels
	for level: String in levels:
		var map: Array = levels[level]["map"]
		var symbol: Callable = func(cell: Vector2i) -> String: return map[maxi(cell.y, 0)][clampi(cell.x, 0, map[0].length() - 1)]
		for mountain: Mountains in Mountains.arrange(func(cell: Vector2i) -> bool: return symbol.call(cell) == "X", Vector2i(map[0].length(), map.size())):
			var top: int = mountain.cells.map(func(cell: Vector2i) -> int: return cell.y).min()
			for cell: Vector2i in mountain.cells:
				if cell.y == top and symbol.call(cell + Vector2i.UP) != "X":
					check(not mountain.is_tall, "%s: a peak over %s" % [level, cell + Vector2i.UP])
				if cell.y == top and symbol.call(cell + Vector2i.UP * 2) != "X":
					check(not mountain.smokes, "%s: smoke over %s" % [level, cell + Vector2i.UP * 2])


## Calls every wave and builds nothing.
class IdleBot extends Bot:
	func act(simulation: Simulation) -> void:
		simulation.apply({"type": "start_wave"})


## Press, move to `to`, release.
func _touch(pos: Vector2, to: Vector2) -> void:
	for step: int in 3:
		var event: InputEventMouse = InputEventMouseMotion.new() if step == 1 else InputEventMouseButton.new()
		if event is InputEventMouseButton:
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = step == 0
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if step < 2 else 0
		event.position = pos if step == 0 else to
		event.global_position = event.position
		_screen.push_input(event, true)


## The other tests open the battle alone: here touches cross the real main scene.
func test_touches_reach_the_field_in_the_main_scene() -> void:
	_screen = SubViewport.new()
	_screen.size = PHONE
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	var battle: Battle = ScreenPlayer.new(_screen).battle
	battle.advance(0.5)
	check(battle.is_stopped() and not battle._panels.visible, "the title screen waits")
	var field: Vector2 = battle.layout.to_canvas(SimGrid.center(ROCK))
	var rock: Vector2i = Placement.for_tower(battle.simulation, "spearman").free_cells()[0]
	_touch(field, field)
	check(battle.selected == null, "the field cannot be used yet")
	var start: Vector2 = battle.layout.panel.position + TitleScreen.MAIN.get_center()
	_touch(start, start)
	battle.advance(0.0)
	check(battle._cover is LevelsScreen, "the levels")
	_touch(field, field)
	battle.advance(0.2)
	battle.advance(0.2)
	var easy: Vector2 = ScreenPlayer._find_button(battle, "level_easy").get_global_rect().get_center()
	_touch(easy, easy)
	battle.advance(0.0)
	check(not battle.is_stopped() and battle._panels.visible, "the match starts")
	while battle._panels.story.visible:
		_touch(field, field)
	var card: Vector2 = ScreenPlayer._find_button(battle, "towers/spearman").get_global_rect().get_center()
	_touch(card, battle.layout.to_canvas(SimGrid.center(rock)))
	equal(battle.simulation.state.towers.size(), 1, "a tower built by dragging")
	_close()


func test_empty_raft_is_removed_with_its_node() -> void:
	_open()
	_battle.save.tree.loadout.nodes["njords_beard"] = 1
	_battle.start(content_with(), "fjord_01", 1)
	var s: SimState = _battle.simulation.state
	_settle()
	s.rafts[0] = "single"
	for index: int in s.grid.width * s.grid.height:
		@warning_ignore("integer_division")
		var place := Vector2i(index % s.grid.width, index / s.grid.width)
		if s.grid.raft.find(0) < 0 and _battle.simulation.check({"type": "place_raft", "raft": 0, "cell": place, "rotation": 0}) == "":
			_battle.play({"type": "place_raft", "raft": 0, "cell": place, "rotation": 0})
	var cell: Vector2i = SimGrid.cell_of(s.grid.raft.find(0))
	var gold: int = s.gold
	_player.tap_cell(cell)
	check(_player.tap_button(tr("ui.remove")), "a panel for the raft")
	check(s.grid.raft.find(0) < 0 and s.gold >= gold, "water again")
	check(_battle.selected_raft == SimGrid.NO_CELL and _battle._panels.home.visible, "the panel closes")
	_close()


func test_next_rune_can_be_changed_with_its_node() -> void:
	_open()
	_battle.advance(0.0)
	_tap_button("forecast")
	check(not _player.tap_button("retry"), "not without the node")
	_battle.save.tree.loadout.nodes.assign({"second_thoughts": 1})
	_battle.start(content_with(ELITES_ALWAYS), "fjord_01", 1)
	_play(0.1)
	var before: String = _battle.simulation.next_rune()
	_tap_button("forecast")
	_tap_button("retry")
	check(_battle.simulation.next_rune() != before, "changed")
	_battle.advance(0.0)
	check(not _player.tap_button("retry"), "only once")
	_close()


## It was born without a width and wrapped at every letter.
func test_first_notice_is_as_large_as_its_text() -> void:
	_open()
	_battle.notify(tr("error.not_enough_gold"))
	_battle.advance(0.1)
	check(_battle._panels.notice.size.y < 3.0 * UiKit.FONT_SIZE, "height %s" % _battle._panels.notice.size)
	_close()


func test_wave_button_is_gold_when_it_can_be_pressed() -> void:
	_open()
	var style: StyleBox = ScreenPlayer._find_button(_battle, "play").get_theme_stylebox("normal")
	check(style is StyleBoxTexture and style.modulate_color == Palette.GOLD, "the wave button is not gold")
	_close()


## D-045: off until nobody is left, also who is still in sight on the shore.
func test_wave_button_waits_for_the_last_enemy_in_sight() -> void:
	_open()
	var button: Button = ScreenPlayer._find_button(_battle, "play")
	_tap_button("play")
	var s: SimState = _battle.simulation.state
	var only_in_sight: int = 0
	for i: int in 4000:
		_battle.advance(0.05)
		var in_sight: bool = _battle._field.actors.arrivals.is_before_impact()
		if s.phase == SimState.PHASE_INTERMISSION and not in_sight:
			break
		only_in_sight += int(in_sight and not s.has_enemies())
		check(button.disabled, "pressed with an enemy at tick %d" % s.tick)
		_battle.call_wave()
		equal(s.waves_started, 1, "waves")
		if not failures.is_empty():
			break
	check(only_in_sight > 0, "the last one was seen on the shore")
	check(not button.disabled, "gold again")
	_tap_button("play")
	equal(s.waves_started, 2, "the next wave")
	_close()


## D-048: numbers with those of the next grade, a line for each rune, the fusion, and
## nothing out of the screen on the lowest one.
func test_tower_panel_tells_everything() -> void:
	for language: String in ["it", "en"]:
		TranslationServer.set_locale(language)
		_open(Vector2i(270, 480))
		var s: SimState = _battle.simulation.state
		for type: String in s.content.towers:
			s.gold = 1000
			s.hand.assign([type])
			s.unlocked.assign([type])
			var cell: Vector2i = SEA if s.content.towers[type]["in_water"] else ROCK
			_battle.play({"type": "build", "tower": type, "cell": cell})
			for runes: Array in [[], ["raidho", "berkano", "kenaz"], ["isa", "hagalaz", "laguz"], ["thurisaz", "ansuz", "uruz"], ["kenaz", "isa", "hagalaz"]]:
				s.tower_at[cell].runes.assign(runes)
				SimCommands.refresh_profiles(s)
				_battle.simulation.take_events()
				_battle.selected = s.tower_at[cell]
				_battle.advance(0.0)
				check(_player.has_text(tr("tower.%s.desc" % type)) and _player.has_text(tr("ui.upgrade")), "%s: line and button" % type)
				for rune: String in runes:
					var is_charge: bool = type == "ragnarok" and rune == "ansuz"
					check(_player.has_text(tr("rune.reach.charge" if is_charge else "rune.%s.desc" % rune)), "%s: %s" % [type, rune])
				if runes.has("berkano"):
					check(_player.has_text("%s, %s: %s" % [tr("bindrune.muspell_fan.name"), tr("bindrune.flock.name"), tr("ui.fusion_damage").format({"share": "200%"})]), "both fusions and their damage")
				_check_labels(language + " " + type)
			_battle.selected = null
			_battle.play({"type": "sell", "cell": cell})
		_close()
	TranslationServer.set_locale("it")


## No text of the open tower panel leaves the screen or runs over another one.
func _check_labels(where: String) -> void:
	var places: Array[Rect2] = []
	for label: Label in _battle._panels.tower.find_children("*", "Label", true, false):
		if not label.is_visible_in_tree() or label.text == "":
			continue
		var font: Font = label.get_theme_font("font")
		var text: String = label.text.to_upper() if label.uppercase else label.text
		var place := Rect2(label.global_position, Vector2(UiKit.text_width(text, font), 8.0))
		if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			place.position.x += label.size.x - place.size.x
		elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			place.position.x += (label.size.x - place.size.x) / 2.0
		check(place.position.x >= 0.0 and place.end.x <= 270.0 and place.end.y <= 480.0, "%s, out of the screen: %s" % [where, text])
		for other: Rect2 in places:
			check(not other.grow(-1.0).intersects(place), "%s, over another: %s" % [where, text])
		places.append(place)


## The arrow is only for who has time to look at it.
func test_upgrade_arrows_only_between_waves_and_in_pause() -> void:
	_open()
	_battle.play({"type": "build", "tower": "spearman", "cell": ROCK})
	_battle.advance(0.0)
	check(_battle._field.actors.signs.shows_upgrades, "before the first wave")
	_battle.call_wave()
	_play(0.5)
	check(not _battle._field.actors.signs.shows_upgrades, "not during the wave")
	_battle.toggle_pause()
	_battle.advance(0.0)
	check(_battle._field.actors.signs.shows_upgrades, "in pause")
	_close()


## D-058: the whole screen goes white, and the buttons still answer.
func test_the_white_covers_the_panel_and_lets_touches_through() -> void:
	_open()
	var tower: Tower = Laboratory.add_tower(_battle.simulation, "ragnarok", ROCK)
	_battle._field.actors.show_event({"type": "shot_fired", "tower": tower.id, "target": -1, "projectiles": []})
	_battle.advance(ImpactFeel.WHITE_RISE)
	var white: ColorRect = _battle._white
	check(white.color.a > 0.98 and white.get_global_rect().encloses(_battle._panels.home.get_global_rect()) and white.z_index > 0, "everything is white: %.2f" % white.color.a)
	check(not _battle.paused, "playing")
	_tap_button("pause")
	check(_battle.paused, "the button answers")
	_close()


## The middle one of the places where the player can do something, whatever the map.
func _spot(move: String) -> Vector2i:
	var moves: Array[Dictionary] = _battle.simulation.legal_moves().filter(func(command: Dictionary) -> bool: return command["type"] == move)
	@warning_ignore("integer_division")
	return moves[moves.size() / 2]["cell"]


## D-061: what the player knows of the entries before each wave.
func test_closed_mouths_and_those_in_use_are_shown() -> void:
	_open()
	_battle.start(content_with(), "fjord_03", 1)
	_battle.advance(0.0)
	var actors: ActorsView = _battle._field.actors
	equal([actors.gates.size(), actors.entries], [2, [Vector2i(5, 0)] as Array[Vector2i]], "one open out of three")
	var s: SimState = _battle.simulation.state
	s.waves_started = 3
	s.wave_enemies.assign([0, 0, 0])
	s.phase = SimState.PHASE_CLEARING
	SimWaves.check_progress(s)
	_battle._handle_events()
	_battle.advance(0.0)
	equal(actors.gates.filter(func(gate: Gate) -> bool: return gate.opened_at < INF).size(), 1, "the second one breaks")
	check(actors.entries.has(Vector2i(0, 2)), "and it is used at once")
	check(_player.has_text(tr("ui.entry_opened")), "a notice")
	_battle.call_wave()
	_play(0.2)
	check(actors.entries.is_empty(), "no signs during the wave")
	_close()
