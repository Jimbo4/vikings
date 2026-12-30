extends SceneTree
## Measures the game screen in the heaviest scene of requirement T-04.

const HELP := """Usage: godot --path game --script res://tools/bench.gd -- [options]

  --enemies=N    Enemies on the field (default 80).
  --shots=N      Shots in flight (default 300).
  --seconds=N    Length of the measure (default 8).
  --speed=N      Speed of the game, 1 or 2 (default 2).
  --elites=N     1 to give every enemy the look of an elite (default 0).

Prints milliseconds per frame: mean, 95th percentile and worst. "step" is one tick
of the simulation, "advance" the logic of a frame, "draw" the scripts of the views,
"render" the engine, "frame" everything. Close other heavy programs first."""

const RUNES: Array = [["isa", "thurisaz", "berkano"], ["kenaz", "hagalaz", "berkano"], ["isa", "kenaz", "berkano"]]
const TYPES: Array[String] = ["spearman", "catapult", "brazier", "eagle_peak"]
const ENEMIES: Array[String] = ["skiff", "shield_ship", "hel_raven"]

var _options: Dictionary = {"enemies": "80", "shots": "300", "seconds": "8", "speed": "2", "elites": "0"}
var _battle: Battle
var _mark: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2 and _options.has(pair[0]) and pair[1].is_valid_int():
			_options[pair[0]] = pair[1]
		else:
			print(HELP)
			quit(0 if argument == "--help" else 1)
			return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_battle = Battle.new()
	_battle.set_process(false)
	root.add_child(_battle)
	_battle.start(Content.load_default(), "fjord_01", 1)
	_battle.speed = int(_options["speed"])
	_battle.simulation.state.phase = SimState.PHASE_LAB
	_fill()
	var times: Dictionary[String, PackedFloat64Array] = {"step": [], "combat": [], "effects": [], "zones": [], "move": [], "advance": [], "draw": [], "render": [], "frame": []}
	# Views draw between the end of advance() and frame_pre_draw.
	RenderingServer.frame_pre_draw.connect(func() -> void:
		times["draw"].append((Time.get_ticks_usec() - _mark) / 1000.0)
		_mark = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: times["render"].append((Time.get_ticks_usec() - _mark) / 1000.0))
	var shots: int = 0
	var calls: float = 0.0
	var start: int = Time.get_ticks_msec()
	var frames: int = 0
	while Time.get_ticks_msec() - start < int(_options["seconds"]) * 1000:
		_keep_full()
		var before: int = Time.get_ticks_usec()
		_battle.advance(1.0 / 60.0)
		times["advance"].append((Time.get_ticks_usec() - before) / 1000.0)
		_mark = Time.get_ticks_usec()
		await process_frame
		frames += 1
		times["frame"].append((Time.get_ticks_usec() - before) / 1000.0)
		shots += _battle.simulation.state.projectiles.size()
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if frames % 10 == 0:
			before = Time.get_ticks_usec()
			_battle.simulation.step()
			times["step"].append((Time.get_ticks_usec() - before) / 1000.0)
			_time_systems(times)
	print("%d frames, %d enemies, %d shots, %d draw calls (means)" % [frames, _battle.simulation.state.enemies.size(), shots / float(frames), calls / frames])
	for part: String in times:
		var sorted: PackedFloat64Array = times[part]
		sorted.sort()
		var total: float = 0.0
		for value: float in sorted:
			total += value
		print("%-8s mean %6.2f   p95 %6.2f   worst %6.2f" % [part, total / sorted.size(), sorted[int(sorted.size() * 0.95)], sorted[-1]])
	_battle.free()
	await SoundPlayer.let_go(self)
	quit()


## One more step, a system at a time.
func _time_systems(times: Dictionary[String, PackedFloat64Array]) -> void:
	var systems: Dictionary[String, Callable] = {"zones": SimZones.step, "effects": SimEffects.step, "move": SimMovement.step, "combat": SimCombat.step}
	var s: SimState = _battle.simulation.state
	s.tick += 1
	s.hits_this_tick = 0
	for part: String in systems:
		var before: int = Time.get_ticks_usec()
		systems[part].call(s)
		times[part].append((Time.get_ticks_usec() - before) / 1000.0)


func _fill() -> void:
	var count: int = 0
	for y: int in _battle.simulation.state.grid.height:
		for x: int in _battle.simulation.state.grid.width:
			var cell := Vector2i(x, y)
			if _battle.simulation.state.grid.is_buildable(cell):
				Laboratory.add_tower(_battle.simulation, TYPES[count % TYPES.size()], cell, RUNES[count % RUNES.size()], 3)
				count += 1


## Towers alone do not reach the number of shots: copies of theirs are added.
func _keep_full() -> void:
	var s: SimState = _battle.simulation.state
	while s.enemies.size() < int(_options["enemies"]):
		var i: int = s.enemies.size()
		var enemy: Enemy = Laboratory.add_enemy(_battle.simulation, ENEMIES[i % ENEMIES.size()], Vector2(3.5 + i % 3, 0.5 + i % 40 * 0.2), {"speed": 0.05, "hp": 1e6})
		if _options["elites"] == "1":
			enemy.elite = s.content.elites.keys()[i % s.content.elites.size()]
	_battle.paused = false
	for window: Modal in [_battle._panels.runes, _battle._panels.discovery]:
		window.hide()
	for tower: Tower in s.towers:
		if s.projectiles.size() < int(_options["shots"]):
			tower.cooldown = 0
