extends SceneTree
## Plays the real game screen from a list of steps and saves screenshots.

const HELP := """Usage: godot --path game --script res://tools/shoot.gd -- [options] STEP...

  --size=WxH     Screen size in pixels, of any size (default 648x1404).
  --locale=it    Language (default it).
  --seed=N       Seed of the match (default 1).
  --level=ID     Level (default fjord_01).
  --title=1      Start from the title screen, like the real game, as a new
                 player (default 0).

Steps, in order. Positions are canvas units, 270 wide on phones:
  tap:X,Y        Touch and release.
  cell:X,Y       Touch a cell of the field.
  drag:X,Y,X,Y   Press, move, release.
  hold:X,Y,X,Y   Press and move, without releasing.
  run:S          Play S seconds, as fast as possible.
  gold:N         Set the gold (to reach a scene quickly).
  unlock:1       Every tower of the match can be built.
  runes:A,B      Put runes in the player's hand.
  do:JSON        Send a command, for example {"type":"build","tower":"archer","cell":[4,2]}.
  enemy:T,X,Y,R  Put an enemy of type T at a point given in cells. R, if there
                 is one, is the rune of an elite, the tower that a guardian
                 brings, or "boss".
  bot:S          Let the example bot play up to S seconds.
  window:S       Let it play until a window opens, or up to S seconds.
  press:MARK     Touch the button with that icon or text.
  marks:JSON     Set the progress (with --title), for example
                 {"rubies":4,"levels":{"fjord_01":{"easy":["won"]}}}.
  seen:JSON      Fill the Lost Edda, for example {"tower":["catapult"],"rune":[]},
                 or "all".
  nodes:JSON     Light nodes of Yggdrasil without paying, for
                 example {"aim":2}. With --title, before starting the match.
  large:1        Large texts (another one: normal again).
  story:1        Tell the story of the level.
  end:N          Win with N vikings left; 0 is a defeat.
  shot:FILE      Save a PNG."""

const BASE := Vector2(270.0, 480.0)

var _player: ScreenPlayer
var _battle: Battle
var _bot: Bot
## Stands for the screen of the device, stretched like the real window.
var _device := SubViewport.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options: Dictionary = {"size": "648x1404", "locale": "it", "seed": "1", "level": "fjord_01", "title": "0"}
	var steps: PackedStringArray = []
	for argument: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if argument.begins_with("--") and options.has(pair[0]) and pair.size() == 2:
			options[pair[0]] = pair[1]
		elif argument.contains(":"):
			steps.append(argument)
		else:
			print(HELP)
			quit(0 if argument == "--help" else 1)
			return
	TranslationServer.set_locale(options["locale"])
	var window_size: PackedStringArray = options["size"].split("x")
	_device.size = Vector2i(int(window_size[0]), int(window_size[1]))
	var ratio: float = minf(_device.size.x / BASE.x, _device.size.y / BASE.y)
	_device.size_2d_override = Vector2i((Vector2(_device.size) / ratio).round())
	_device.size_2d_override_stretch = true
	_device.oversampling_override = ratio
	_device.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_device)
	_player = ScreenPlayer.new(_device, null if options["title"] == "1" else Content.load_default(), int(options["seed"]), options["level"])
	_battle = _player.battle
	await _frames(2)
	for step: String in steps:
		await _do(step.get_slice(":", 0), step.substr(step.find(":") + 1))
	_device.free()
	await SoundPlayer.let_go(self)
	quit()


func _do(action: String, value: String) -> void:
	var numbers: PackedFloat64Array = value.split_floats(",")
	match action:
		"tap":
			_player.tap(Vector2(numbers[0], numbers[1]))
		"cell":
			_player.tap_cell(Vector2i(int(numbers[0]), int(numbers[1])))
		"drag":
			_player.drag(Vector2(numbers[0], numbers[1]), Vector2(numbers[2], numbers[3]))
		"hold":
			_player.hold(Vector2(numbers[0], numbers[1]), Vector2(numbers[2], numbers[3]))
		"run":
			_player.play(numbers[0])
		"bot", "window":
			if _bot == null:
				_bot = load("res://tools/example_bot.gd").new()
				_bot.start(_battle.simulation)
			_player.play_with(_bot, numbers[0], func() -> bool: return action == "window" and _player.open_window() != null)
		"gold":
			_battle.simulation.state.gold = int(numbers[0])
		"runes":
			_battle.simulation.state.runes.assign(value.split(","))
		"enemy":
			var enemy: Enemy = Laboratory.add_enemy(_battle.simulation, value.get_slice(",", 0), Vector2(numbers[1], numbers[2]))
			var extra: String = value.get_slice(",", 3) if value.get_slice_count(",") > 3 else ""
			if _battle.simulation.state.content.runes.has(extra):
				SimElites.crown(_battle.simulation.state, enemy, extra)
			if extra == "boss":
				enemy.become_boss()
			enemy.unlocks = extra if _battle.simulation.state.content.towers.has(extra) else ""
		"press":
			_player.tap_button(value)
		"marks":
			# The screen keeps the object it was given.
			var progress: Progress = Progress.from_data(JSON.parse_string(value))
			_battle.save.progress.rubies = progress.rubies
			_battle.save.progress._marks = progress._marks
			if _battle._cover is LevelsScreen:
				_battle._cover.arrange(_battle.layout)
		"seen":
			_see(value)
		"nodes":
			_battle.save.tree.loadout.nodes = Loadout.from_data({"nodes": JSON.parse_string(value)}).nodes
		"unlock":
			_battle.simulation.state.unlocked = _battle.simulation.state.hand.duplicate()
			_battle.open_match(_battle.simulation)
		"large":
			_battle.toggle_setting("large")
		"story":
			_battle.tell_story()
		"end":
			var s: SimState = _battle.simulation.state
			s.vikings.resize(int(numbers[0]))
			s.waves_started = s.level["waves"].size() if numbers[0] > 0.0 else 7
			SimWaves._finish(s, SimState.PHASE_WON if numbers[0] > 0.0 else SimState.PHASE_LOST)
			_battle._handle_events()
		"do":
			_battle.play(JSON.parse_string(value))
		"shot":
			_battle.advance(0.0)
			await _frames(3)
			await RenderingServer.frame_post_draw
			_device.get_texture().get_image().save_png(value)
		_:
			printerr("Unknown step: ", action)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _see(value: String) -> void:
	var content: Content = Content.load_default()
	var tables: Dictionary = {"tower": content.towers, "enemy": content.enemies, "rune": content.runes, "bindrune": content.bindrunes, "elite": content.runes}
	var wanted: Dictionary = JSON.parse_string(value) if value != "all" else {}
	for kind: String in tables:
		for id: String in tables[kind].keys() if value == "all" else wanted.get(kind, []):
			_battle.save.seen.add(kind, id)
