extends SceneTree
## Plays the real game screen from a list of steps and saves screenshots.

const HELP := """Usage: godot --path game --script res://tools/shoot.gd -- [options] STEP...

  --size=WxH     Screen size in pixels, of any size (default 648x1404).
  --locale=it    Language (default it).
  --seed=N       Seed of the match (default 1).

Steps, in order. Positions are canvas units, 216 wide on phones:
  tap:X,Y        Touch and release.
  cell:X,Y       Touch a cell of the field.
  drag:X,Y,X,Y   Press, move, release.
  run:S          Play S seconds, as fast as possible.
  gold:N         Set the gold (to reach a scene quickly).
  runes:A,B      Put runes in the player's hand.
  do:JSON        Send a command to the simulation.
  shot:FILE      Save a PNG."""

const BASE := Vector2(216.0, 384.0)

var _battle: Battle
## Stands for the screen of the device, stretched like the real window.
var _device := SubViewport.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options: Dictionary = {"size": "648x1404", "locale": "it", "seed": "1"}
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
	_battle = Battle.new()
	_device.add_child(_battle)
	await process_frame
	_battle.start(Content.load_default(), "fjord_01", int(options["seed"]))
	_battle.set_process(false)
	await _frames(2)
	for step: String in steps:
		await _do(step.get_slice(":", 0), step.substr(step.find(":") + 1))
	quit()


func _do(action: String, value: String) -> void:
	var numbers: PackedFloat64Array = value.split_floats(",")
	match action:
		"tap":
			await _tap(Vector2(numbers[0], numbers[1]))
		"cell":
			await _tap(_battle.layout.to_canvas(Vector2(numbers[0] + 0.5, numbers[1] + 0.5)))
		"drag":
			_mouse(Vector2(numbers[0], numbers[1]), true)
			for i: int in 5:
				_move(Vector2(numbers[0], numbers[1]).lerp(Vector2(numbers[2], numbers[3]), (i + 1) / 5.0))
			_mouse(Vector2(numbers[2], numbers[3]), false)
			await _frames(1)
		"run":
			for i: int in roundi(numbers[0] * 60.0):
				_battle.advance(1.0 / 60.0)
			await _frames(1)
		"gold":
			_battle.simulation.state.gold = int(numbers[0])
		"runes":
			_battle.simulation.state.runes.assign(value.split(","))
		"do":
			_battle.play(JSON.parse_string(value))
		"shot":
			_battle.advance(0.0)
			await _frames(3)
			await RenderingServer.frame_post_draw
			_device.get_texture().get_image().save_png(value)
		_:
			printerr("Unknown step: ", action)


func _tap(pos: Vector2) -> void:
	_mouse(pos, true)
	_mouse(pos, false)
	_battle.advance(0.0)
	await _frames(1)


func _mouse(pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = pos
	_device.push_input(event, true)


func _move(pos: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = pos
	_device.push_input(event, true)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
