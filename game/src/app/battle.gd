class_name Battle
extends Control
## The game screen: runs the simulation in real time, turns touches into moves and
## keeps views and panels up to date.

## Longest catch-up after a stall, in simulation steps.
const MAX_STEPS := 6
## While dragging with a finger the piece stays visible above it.
const FINGER_OFFSET := Vector2(0.0, -30.0)
const DRAG_START := 5.0
const NOTICE_SECONDS := 2.5
## Time to see the last jump, or the party, before the result.
const END_DELAY := 2.2
## Vikings that jump together do not shout together.
const LEAP_GAP := 0.15

var simulation: Simulation
var settings := Settings.new()
var sounds := SoundPlayer.new(SoundBank.load_default())
var layout: BattleLayout
var placement: Placement
var selected: Tower
var speed: int = 1
var paused := false
## Seconds since the start, also while the game is paused.
var real_clock: float = 0.0

var _content: Content
var _level_id: String
var _clock: float = 0.0
var _pending: float = 0.0
var _notice_until: float = 0.0
var _press_pos := Vector2.INF
var _press_confirms := false
var _dragging := false
var _ended_at: float = INF

var _viewport := SubViewport.new()
var _screen := SubViewportContainer.new()
var _terrain := TerrainView.new()
var _planning := PlanningView.new()
var _actors := ActorsView.new()
var _shore := ShoreView.new()
## White veil of the flashes.
var _veil := ColorRect.new()
var _interface := Control.new()
var _band: Panel
var _back: Panel
var _hud: Hud
var _home: HomePanel
var _placing: PlacementPanel
var _tower: TowerPanel
var _notice: Label
var _shouts: Shouts
var _runes: RuneWindow
var _discovery: DiscoveryWindow
var _end: EndWindow
## Null once the player has started.
var _title: TitleScreen


func _init() -> void:
	theme = UiKit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The world is drawn at one pixel per canvas unit and enlarged without blur.
	_screen.stretch = true
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.gui_disable_input = true
	_viewport.disable_3d = true
	add_child(_screen)
	_screen.add_child(_viewport)
	for view: Node2D in [_terrain, _planning, _actors, _shore]:
		_viewport.add_child(view)
	_veil.color = Color(Palette.SNOW, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_interface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_interface)
	add_child(sounds)


func _ready() -> void:
	resized.connect(_arrange)


func start(content: Content, level_id: String, match_seed: int) -> void:
	_content = content
	_level_id = level_id
	simulation = Simulation.new(content, level_id, match_seed)
	placement = null
	selected = null
	paused = false
	sounds.stop_all()
	_apply_settings()
	_clock = 0.0
	_pending = 0.0
	_ended_at = INF
	_actors.show_match(simulation)
	_shore.show_match(simulation)
	_planning.simulation = simulation
	_build_interface()
	_arrange()
	_terrain.show_level(simulation.state.grid, simulation.state.level["map"])


## The fjord waits behind the logo until the player starts.
func open_title() -> void:
	_title = TitleScreen.new()
	_title.finished.connect(_close_title)
	add_child(_title)
	_interface.hide()
	_arrange()


func _close_title() -> void:
	_title.queue_free()
	_title = null
	_interface.show()
	sounds.play("ui_open")


func restart() -> void:
	start(_content, _level_id, randi())


func _build_interface() -> void:
	UiKit.clear(_interface)
	_band = UiKit.panel(_interface, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_back = UiKit.panel(_interface, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_hud = Hud.new()
	_home = HomePanel.new()
	_placing = PlacementPanel.new()
	_tower = TowerPanel.new()
	for panel: Control in [_hud, _home, _placing, _tower]:
		_interface.add_child(panel)
		panel.call("setup", self)
	_notice = UiKit.paragraph(_interface, Rect2(), "", UiKit.CENTER)
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_stylebox_override("normal", UiKit.plane(Palette.INK_SOFT))
	_shouts = Shouts.new()
	_shouts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interface.add_child(_shouts)
	_runes = RuneWindow.new()
	_discovery = DiscoveryWindow.new()
	_end = EndWindow.new()
	for window: Modal in [_runes, _discovery, _end]:
		_interface.add_child(window)
		window.setup(self)


func _arrange() -> void:
	if simulation == null:
		return
	var margins: Vector2 = _safe_margins()
	layout = BattleLayout.new(size, margins.x, margins.y)
	for view: Node2D in [_terrain, _planning, _actors, _shore]:
		view.set("layout", layout)
	_terrain.queue_redraw()
	_hud.position = Vector2(layout.left, layout.top + 1.0)
	UiKit.place(_band, Rect2(0.0, 0.0, layout.size.x, _hud.position.y + Hud.HEIGHT - UiKit.PLANE_MARGIN))
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	for panel: Control in [_home, _placing, _tower]:
		panel.position = layout.panel.position
	for window: Modal in [_runes, _discovery, _end]:
		window.arrange()
	if _title != null:
		_title.arrange(layout)
	_place_notice()


## Heights hidden by the notch and by the system bar, in canvas units.
func _safe_margins() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var window: Vector2 = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var ratio: float = size.y / maxf(window.y, 1.0)
	return Vector2(maxf(safe.position.y, 0.0), maxf(window.y - safe.end.y, 0.0)) * ratio


func _process(delta: float) -> void:
	if simulation == null:
		return
	advance(delta)


## One frame. Tests call it directly.
func advance(delta: float) -> void:
	real_clock += delta
	sounds.advance(real_clock)
	_actors.feel.advance(real_clock)
	if _actors.feel.is_holding():
		delta = 0.0
	if not is_stopped() or simulation.is_over() or _title != null:
		_clock += delta * speed
	if not is_stopped():
		_pending = minf(_pending + delta * speed * SimState.TICK_RATE, MAX_STEPS)
		while _pending >= 1.0 and not is_stopped():
			_pending -= 1.0
			_actors.remember_positions()
			simulation.step()
			_handle_events()
	_viewport.canvas_transform = Transform2D(0.0, _actors.feel.offset())
	_veil.color.a = _actors.feel.veil()
	_terrain.advance(real_clock)
	_planning.placement = placement
	_planning.selected = selected
	_planning.advance(real_clock)
	_actors.advance(_clock, _pending)
	_shore.advance(_clock)
	_shouts.advance(real_clock)
	if real_clock - _ended_at >= END_DELAY:
		_ended_at = INF
		_end.open_result()
		if not simulation.is_won():
			sounds.play("defeat")
	_refresh_panels()


func is_stopped() -> bool:
	return _title != null or paused or simulation.is_over() or _runes.visible or _discovery.visible or _is_placing_raft()


## Rafts go in the water only between two waves: the countdown waits for them.
func _is_placing_raft() -> bool:
	return placement != null and placement.is_raft() and simulation.state.phase == SimState.PHASE_INTERMISSION


func _handle_events() -> void:
	for event: Dictionary in simulation.take_events():
		_actors.show_event(event)
		sounds.play(EventSounds.id_for(event, simulation))
		match event["type"]:
			"raft_placed":
				_terrain.queue_redraw()
			"rune_offered":
				cancel()
				_runes.open_next()
			"bindrune_discovered":
				_discovery.announce(event["bindrune"])
			"enemy_leaked":
				_show_jumps(event)
			"match_ended":
				cancel()
				_ended_at = real_clock
				if event["won"]:
					sounds.play("victory")


func _show_jumps(event: Dictionary) -> void:
	var leaving: Array = event["vikings"]
	var below_band: float = _hud.position.y + Hud.HEIGHT + 2.0
	var bounds := Rect2(layout.left + 2.0, below_band, BattleLayout.WIDTH - 4.0, layout.panel.position.y - below_band)
	for i: int in leaving.size():
		var viking: String = leaving[i]
		_shore.jump(viking, event["pos"])
		sounds.play_later("viking_leap", i * LEAP_GAP)
		sounds.play_later("valhalla", ShoreView.JUMP_SECONDS / speed)
		_actors.feel.shake_later(ImpactFeel.SHAKE_MAX, ShoreView.JUMP_SECONDS / speed)
		var is_last: bool = event["left"] == 0 and i == leaving.size() - 1
		_shouts.say(viking, is_last, _shore.above_jump(viking, event["pos"]), bounds)


func _refresh_panels() -> void:
	_home.visible = placement == null and selected == null
	_placing.visible = placement != null
	_tower.visible = selected != null
	for panel: Control in [_hud, _home, _placing, _tower]:
		if panel.visible:
			panel.call("refresh")
	_notice.visible = real_clock < _notice_until


func notify(text: String) -> void:
	_notice.text = text
	_notice_until = real_clock + NOTICE_SECONDS
	_place_notice()


## A dark plane as large as the text, right above the shore.
func _place_notice() -> void:
	const WIDEST := BattleLayout.WIDTH - 24.0
	var lines: int = UiKit.line_count(_notice.text, WIDEST)
	var width: float = WIDEST if lines > 1 else ceilf(UiKit.text_width(_notice.text))
	var plane := Vector2(width + 10.0, lines * UiKit.FONT_SIZE + 6.0)
	UiKit.place(_notice, Rect2(layout.left + floorf((BattleLayout.WIDTH - plane.x) / 2.0), layout.shore.position.y - 12.0 - plane.y, plane.x, plane.y))


## Sends a move and shows the reason when it is refused.
func play(command: Dictionary) -> bool:
	var error: String = simulation.apply(command)
	if error != "":
		notify(tr("error." + error))
		sounds.play("ui_error")
	_handle_events()
	return error == ""


func toggle_pause() -> void:
	paused = not paused
	sounds.play("pause_on" if paused else "pause_off")


func toggle_speed() -> void:
	speed = 3 - speed
	sounds.play("ui_tap")


func toggle_setting(key: String) -> void:
	settings.toggle(key)
	_apply_settings()
	sounds.play("ui_tap")


func _apply_settings() -> void:
	sounds.enabled = settings.is_on("sound")
	_actors.feel.enabled = settings.is_on("shake")


func open_runes() -> void:
	cancel()
	_runes.open_next()
	sounds.play("ui_open")


func call_wave() -> void:
	play({"type": "start_wave"})


func begin_tower(type: String) -> void:
	var marked: Vector2i = _planning.marked_cell
	cancel()
	placement = Placement.for_tower(simulation, type)
	sounds.play("ui_open")
	if marked != SimGrid.NO_CELL:
		placement.aim(SimGrid.center(marked))


func begin_raft(index: int) -> void:
	cancel()
	placement = Placement.for_raft(simulation, index)
	sounds.play("ui_open")


func rotate_raft() -> void:
	placement.rotate()
	sounds.play("ui_rotate")


func confirm() -> void:
	if placement != null and placement.can_confirm() and play(placement.command()):
		cancel()


func cancel() -> void:
	placement = null
	selected = null
	_planning.marked_cell = SimGrid.NO_CELL
	_notice_until = 0.0


## True while the player is choosing or looking at a place on the field.
func is_using_field() -> bool:
	return placement != null or selected != null or _planning.marked_cell != SimGrid.NO_CELL


## The player gives up what is in the panel.
func close_panel() -> void:
	cancel()
	sounds.play("ui_close")


func upgrade_selected() -> void:
	play({"type": "upgrade", "cell": selected.cell})


func sell_selected() -> void:
	if play({"type": "sell", "cell": selected.cell}):
		cancel()


## Touches on the field that no button used.
func _unhandled_input(event: InputEvent) -> void:
	if simulation == null or simulation.is_over() or _title != null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press(event.position)


## Dragging may start on a card, so it is followed before the buttons see it.
func _input(event: InputEvent) -> void:
	if simulation == null:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and placement != null:
		_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
			_dragging = false
		elif _press_confirms and not _dragging:
			_press_confirms = false
			confirm()


func _press(pos: Vector2) -> void:
	_press_confirms = false
	if not layout.in_field(pos):
		return
	var cell: Vector2i = layout.cell_at(pos)
	if placement != null:
		if placement.can_confirm() and placement.cells.has(cell):
			_press_confirms = true
		else:
			placement.aim((pos - layout.field) / BattleLayout.CELL)
			sounds.play("ui_tap")
		return
	var was_open: bool = selected != null
	cancel()
	if simulation.state.tower_at.has(cell):
		selected = simulation.state.tower_at[cell]
		_tell_received_runes()
		sounds.play("ui_open")
	elif simulation.state.grid.is_buildable(cell):
		_planning.marked_cell = cell
		notify(tr("ui.choose_tower"))
		sounds.play("ui_tap")
	elif was_open:
		sounds.play("ui_close")


## Runes that come from a menhir are not in the slots of the panel.
func _tell_received_runes() -> void:
	var names: Array = selected.received_runes.map(func(rune: String) -> String: return tr("rune.%s.name" % rune))
	if not selected.ignored_runes.is_empty():
		notify(tr("ui.ignored_rune").format({"rune": tr("rune.%s.name" % selected.ignored_runes[0])}))
	elif not names.is_empty():
		notify(tr("ui.received_runes").format({"runes": ", ".join(names)}))


func _drag(pos: Vector2) -> void:
	if not _dragging and pos.distance_to(_press_pos) < DRAG_START:
		return
	_dragging = true
	if DisplayServer.is_touchscreen_available():
		pos += FINGER_OFFSET
	if layout.in_field(pos):
		placement.aim((pos - layout.field) / BattleLayout.CELL)
