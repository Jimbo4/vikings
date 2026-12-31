extends TestCase
## Touches without any sense, always the same ones: no errors, and one button always leads
## back to the shop. It found a raft that was sold while the bazaar was changing.

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]
const TOUCHES := 700
## Touches between two checks of the way back, and between two changes of the bazaar.
const WAY_BACK := 5
const NEW_BAZAAR := 20


func test_whatever_is_touched() -> void:
	for i: int in SIZES.size():
		var chance := RandomNumberGenerator.new()
		chance.seed = 3 + i
		_touch_everywhere(SIZES[i], chance)


func _touch_everywhere(size: Vector2i, chance: RandomNumberGenerator) -> void:
	var screen := SubViewport.new()
	screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var content: Content = Content.load_default()
	var player := ScreenPlayer.new(screen, content, 3)
	var battle: Battle = player.battle
	var bazaars: int = 0
	for i: int in TOUCHES:
		if battle.simulation.is_over():
			battle.start(content, "fjord_01", i)
		var s: SimState = battle.simulation.state
		s.gold = maxi(s.gold, 30)
		if i % 90 == 0 and s.runes.size() < 3:
			var runes: Array = content.runes.keys()
			s.runes.append(runes[chance.randi() % runes.size()])
		var pos := Vector2(chance.randf() * size.x, chance.randf_range(60.0, size.y))
		var buttons: Array = ScreenPlayer._buttons(battle)
		var open: Array[Vector2i] = battle._field.planning.open_cells
		if chance.randf() < 0.5 and not buttons.is_empty():
			pos = buttons[chance.randi() % buttons.size()].get_global_rect().get_center()
		elif battle.chosen != null and not open.is_empty():
			pos = battle.layout.to_canvas(SimGrid.center(open[chance.randi() % open.size()]))
		# As at the end of a wave, with the finger on what was for sale.
		var is_changing: bool = i % NEW_BAZAAR == 0 and battle._panels.home.visible and player.open_window() == null
		if is_changing:
			pos = battle._panels.home._places[0].get_global_rect().get_center()
		player.press(pos, true)
		if is_changing:
			s.rafts.assign(["", "duo", "square"])
			s.potion = {}
			s.emit("bazaar_changed")
			battle._handle_events()
			bazaars += 1
		player.play(chance.randf() * 0.1)
		player.press(pos, false)
		player.play(chance.randf_range(0.03, 0.4))
		if i % WAY_BACK == 0:
			_go_back(player, "%s, touch %d at %s" % [size, i, pos])
	check(bazaars > 10 and not battle.simulation.history.is_empty(), "something happened")
	screen.free()


func _go_back(player: ScreenPlayer, step: String) -> void:
	var battle: Battle = player.battle
	if player.open_window() != null or battle._panels.story.visible or battle._panels.home.visible:
		return
	check(player.tap_button("play" if battle.paused else "close"), step + ": a button closes it")
	player.play(0.05)
	check(battle._panels.home.visible, step + ": back to the shop")
