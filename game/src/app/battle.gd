class_name Battle
extends Control
## The game screen: runs the simulation in real time, turns the choices of the
## player into moves and keeps views and panels up to date.

## The player goes back to the map or to the title.
signal left

## Longest catch-up after a stall, in simulation steps.
const MAX_STEPS := 6
## Time to see the last beam, or the party, before the result.
const END_DELAY := 1.6
## Events after which the match is saved: closing the game undoes no loss.
const KEPT_AFTER: Array[String] = ["wave_started", "enemy_leaked", "rune_offered", "rune_chosen"]

var simulation: Simulation
var save := SaveGame.new()
var voices: VikingVoices
var sounds := SoundPlayer.new(SoundBank.load_default())
var layout: BattleLayout
var placement: Placement
## What the player sees in hand, also while it falls or goes back.
var dragged := DraggedPiece.new()
var selected: Tower
## Quarter turns of the rafts in the hand, by position.
var raft_turns: Dictionary[int, int] = {}
var speed: int = 1
var paused := false
## Seconds since the start, also while the game is paused.
var real_clock: float = 0.0

var _clock: float = 0.0
var _pending: float = 0.0
var _ended_at: float = INF
## Rubies of the match just finished: see Progress.finish.
var awards: Array[Dictionary] = []

var _field := FieldView.new()
## White veil of the flashes.
var _veil := ColorRect.new()
var _interface := Control.new()
var _band: Panel
var _back: Panel
var _hud: Hud
var _home: HomePanel
var _tower: TowerPanel
var _notice: Notice
var _shouts: Shouts
var _touches := FieldTouches.new(self)
var _runes: RuneWindow
var _discovery: DiscoveryWindow
var _end: EndWindow
## Title or map in front of the battle, null while playing.
var _cover: Screen


func _init() -> void:
	theme = UiKit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_field)
	_veil.color = Color(Palette.SNOW, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_interface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_interface)
	add_child(dragged)
	add_child(sounds)
	add_child(_touches)


func _ready() -> void:
	resized.connect(_arrange)


func start(content: Content, level_id: String, match_seed: int, difficulty: String = Difficulty.MEDIUM) -> void:
	open_match(Simulation.new(content, level_id, match_seed, {"difficulty": difficulty, "loadout": save.tree.loadout}))


## Shows a match, new or already begun.
func open_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	placement = null
	dragged.stop()
	selected = null
	raft_turns.clear()
	paused = false
	sounds.stop_all()
	_apply_settings()
	_clock = 0.0
	_pending = 0.0
	_ended_at = INF
	_build_interface()
	_arrange()
	_field.show_match(simulation)
	if not simulation.state.offers.is_empty():
		_runes.open_next()


## Puts a screen in front of the battle, which waits, in place of the previous one.
func cover(screen: Screen) -> void:
	uncover()
	_cover = screen
	add_child(screen)
	_interface.hide()
	_arrange()


func uncover() -> void:
	if _cover != null:
		remove_child(_cover)
		_cover.queue_free()
		_cover = null
	_interface.show()


## A match still going on can be continued later.
func leave() -> void:
	cancel()
	_keep_match()
	left.emit()


func restart() -> void:
	start(simulation.state.content, simulation.state.level_id, randi(), simulation.state.difficulty)


func _build_interface() -> void:
	UiKit.clear(_interface)
	_band = UiKit.panel(_interface, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_back = UiKit.panel(_interface, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_hud = Hud.new()
	_home = HomePanel.new()
	_tower = TowerPanel.new()
	for panel: Control in [_hud, _home, _tower]:
		_interface.add_child(panel)
		panel.call("setup", self)
	_notice = Notice.new()
	_interface.add_child(_notice)
	_shouts = Shouts.new()
	_shouts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interface.add_child(_shouts)
	voices = VikingVoices.new(self, _field, _shouts)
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
	layout = BattleLayout.new(size, Vector2i(simulation.state.grid.width, simulation.state.grid.height), margins.x, margins.y)
	_field.arrange(layout)
	dragged.layout = layout
	_hud.position = Vector2(layout.left, layout.hud_top)
	UiKit.place(_band, Rect2(0.0, 0.0, layout.size.x, _hud.position.y + Hud.HEIGHT - UiKit.PLANE_MARGIN))
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	for panel: Control in [_home, _tower]:
		panel.position = layout.panel.position
	for window: Modal in [_runes, _discovery, _end]:
		window.arrange()
	if _cover != null:
		_cover.arrange(layout)
	_notice.arrange(layout)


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
	_field.actors.feel.advance(real_clock)
	if _field.actors.feel.is_holding():
		delta = 0.0
	if not is_stopped() or simulation.is_over() or _cover != null or _only_waits_for_raft():
		_clock += delta * speed
	if not is_stopped():
		_pending = minf(_pending + delta * speed * SimState.TICK_RATE, MAX_STEPS)
		while _pending >= 1.0 and not is_stopped():
			_pending -= 1.0
			_field.actors.remember_positions()
			simulation.step()
			_handle_events()
	for event: Dictionary in voices.advance(_clock):
		_show_event(event)
	_veil.color.a = _field.actors.feel.veil()
	_field.planning.placement = placement
	dragged.advance(real_clock)
	_field.actors.falling_cell = dragged.falling_cell()
	_field.planning.selected = selected
	_field.advance(_clock, real_clock, _pending)
	_shouts.advance(real_clock)
	_field.shore.talking = _shouts.talking
	if real_clock - _ended_at >= END_DELAY:
		_ended_at = INF
		_end.open_result()
		if not simulation.is_won():
			sounds.play("defeat")
	if _end.visible:
		_end.advance(real_clock)
	if _cover != null:
		_cover.advance(real_clock)
	_refresh_panels()


func is_stopped() -> bool:
	return _cover != null or paused or simulation.is_over() or _runes.visible or _discovery.visible or _is_placing_raft()


## Rafts go in the water only between two waves: the countdown waits for them.
func _is_placing_raft() -> bool:
	return placement != null and placement.is_raft() and simulation.state.phase == SimState.PHASE_INTERMISSION


## What moves on the field goes on, for example a viking in the middle of a jump.
func _only_waits_for_raft() -> bool:
	return _is_placing_raft() and not paused and not _runes.visible and not _discovery.visible


## Leaving the game is the last chance to save.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		_keep_match()


func _keep_match() -> void:
	if is_playable() and not simulation.history.is_empty():
		save.keep_match(simulation)


func _handle_events() -> void:
	var must_keep := false
	for event: Dictionary in simulation.take_events():
		must_keep = must_keep or event["type"] in KEPT_AFTER
		if event["type"] == "match_ended":
			cancel()
			awards = save.finish_match(simulation)
		elif event["type"] == "tower_unlocked":
			_home.await_party(event["tower_type"])
		if not voices.holds_back(event):
			_show_event(event)
	if must_keep:
		_keep_match()


## Sights, sounds and news of an event.
func _show_event(event: Dictionary) -> void:
	_field.actors.show_event(event)
	sounds.play(EventSounds.id_for(event, simulation), EventSounds.pitch_for(event))
	match event["type"]:
		"raft_placed":
			_field.terrain.refresh()
		"placement_undone":
			if event["raft"]:
				_field.terrain.refresh()
		"ice_cracking":
			notify(tr("ui.ice_cracking"))
		"guardian_coming":
			notify(tr("ui.guardian_coming").format({"guardian": tr("enemy.%s.name" % event["enemy_type"])}))
		"tower_unlocked":
			_home.celebrate(event["tower_type"])
			notify(tr("ui.tower_unlocked").format({"tower": tr("tower.%s.name" % event["tower_type"])}))
		"rune_offered":
			# It may have waited for a jump that ended the match.
			if is_playable() and not _runes.visible:
				cancel()
				_runes.open_next()
		"bindrune_discovered":
			_discovery.announce(event["bindrune"])
		"enemy_leaked":
			voices.jump(event)
		"match_ended":
			_ended_at = real_clock
			if event["won"]:
				sounds.play("victory")


func _refresh_panels() -> void:
	_home.visible = selected == null
	_tower.visible = selected != null
	for panel: Control in [_hud, _home, _tower]:
		if panel.visible:
			panel.call("refresh")
	_notice.advance(real_clock)


func notify(text: String) -> void:
	_notice.say(text, real_clock)


## Sends a move and shows the reason when it is refused.
func play(command: Dictionary) -> bool:
	var error: String = simulation.apply(command)
	if error != "":
		_refuse(error)
	_handle_events()
	return error == ""


func _refuse(error: String) -> void:
	notify(tr("error." + error))
	sounds.play("ui_error")


func toggle_pause() -> void:
	paused = not paused
	sounds.play("pause_on" if paused else "pause_off")


func toggle_speed() -> void:
	speed = 3 - speed
	sounds.play("ui_tap")


func toggle_setting(key: String) -> void:
	save.settings.toggle(key)
	save.write()
	_apply_settings()
	sounds.play("ui_tap")


func _apply_settings() -> void:
	sounds.enabled = save.settings.is_on("sound")
	_field.actors.feel.enabled = save.settings.is_on("shake")


func open_runes() -> void:
	cancel()
	_runes.open_next()
	sounds.play("ui_open")


func call_wave() -> void:
	play({"type": "start_wave"})


## A card of the panel has been pressed.
func hold_tower(type: String) -> void:
	_touches.hold(Placement.for_tower(simulation, type))


func hold_raft(index: int) -> void:
	_touches.hold(Placement.for_raft(simulation, index, raft_turns.get(index, 0)))


## A simple touch: it turns a raft and describes a tower.
func touch_card(piece: Placement) -> void:
	if piece.is_raft():
		raft_turns[piece.raft] = (piece.rotation + 1) % 4
		notify(tr("ui.raft_hint"))
		sounds.play("ui_rotate")
	elif piece.refusal() == "tower_locked":
		var guardian: Dictionary = simulation.guardian_of(piece.tower_type)
		notify(tr("ui.guardian_brings").format({
			"guardian": tr("enemy.%s.name" % guardian["enemy"]), "tower": tr("tower.%s.name" % piece.tower_type), "wave": guardian["wave"],
		}))
		sounds.play("ui_tap")
	elif piece.refusal() == "tower_limit":
		_refuse("tower_limit")
	else:
		notify("%s: %s" % [tr("tower.%s.name" % piece.tower_type), tr("tower.%s.desc" % piece.tower_type)])
		sounds.play("ui_tap")


func pick_up(piece: Placement) -> void:
	cancel()
	if not is_playable():
		return
	var error: String = piece.refusal()
	if error != "":
		_refuse(error)
		return
	placement = piece
	dragged.follow(piece)
	sounds.play("ui_open")


## Pays and builds, or the piece goes back to its card for free.
func drop() -> void:
	var piece: Placement = placement
	cancel()
	if not piece.has_cell():
		sounds.play("ui_close")
	elif play(piece.command()):
		dragged.fall(layout.to_canvas(Vector2(piece.cell) + (piece.middle() if piece.is_raft() else Vector2.ONE / 2.0)))
		if piece.is_raft():
			raft_turns.erase(piece.raft)


func cancel() -> void:
	if placement != null:
		dragged.go_home(_home.place_of(placement))
	placement = null
	selected = null
	_notice.dismiss()


func undo() -> void:
	cancel()
	play({"type": "undo"})


## False behind a screen and after the end.
func is_playable() -> bool:
	return simulation != null and not simulation.is_over() and _cover == null


## True while the player is dragging something or looking at a tower.
func is_using_field() -> bool:
	return placement != null or selected != null


func upgrade_selected() -> void:
	play({"type": "upgrade", "cell": selected.cell})


func sell_selected() -> void:
	if play({"type": "sell", "cell": selected.cell}):
		cancel()
