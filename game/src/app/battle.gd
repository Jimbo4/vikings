class_name Battle
extends Control
## The game screen: runs the simulation in real time, turns the choices of the
## player into moves and keeps views and panels up to date.

## The player goes back to the levels or to the title.
signal left

## Longest catch-up after a stall, in simulation steps.
const MAX_STEPS := 6
## Time to see the last beam, or the party, before the result.
const END_DELAY := 1.6
## Events after which the match is saved: closing the game undoes no loss.
const KEPT_AFTER: Array[String] = ["wave_started", "enemy_leaked", "rune_offered", "rune_chosen", "rune_found", "ice_melted"]

var simulation: Simulation
var save := SaveGame.new()
var voices: VikingVoices
var sounds := SoundPlayer.new(SoundBank.load_default())
var music := MusicPlayer.new()
var layout: BattleLayout
var placement: Placement
## What the player sees in hand, also while it falls or goes back.
var dragged := DraggedPiece.new()
var selected: Tower
## Cell of the raft being looked at: see `has_news`.
var selected_raft := SimGrid.NO_CELL
## Card of the panel that the player wants to know about.
var explained: Placement
## Card that a touch on the field would place, without dragging (U-04).
var chosen: Placement
## The player wants to know who comes with the next wave.
var wave_explained := false
## Rune waiting for the player to choose which one of the selected tower it replaces.
var replacing: String = ""
## The player is choosing which rune goes back into the bag.
var taking := false
## Quarter turns of the rafts in the hand, by position.
var raft_turns: Dictionary[int, int] = {}
var speed: int = 1
var paused := false
## Seconds since the start, also while the game is paused.
var real_clock: float = 0.0

## See `_look_for_places`.
var _looked: Array = []
var _clock: float = 0.0
var _pending: float = 0.0
var _ended_at: float = INF
## Rubies of the match just finished: see Progress.finish.
var awards: Array[Dictionary] = []

var tutorial := Tutorial.new(self)

var _field := FieldView.new()
## White veil of the flashes.
var _veil := ColorRect.new()
## Above everything, panels included; touches go through it.
var _white := ColorRect.new()
## Null until the first match.
var _panels: BattlePanels
var _touches := FieldTouches.new(self)
## Title or levels in front of the battle, null while playing.
var _cover: Screen


func _init() -> void:
	theme = UiKit.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_field)
	for sheet: ColorRect in [_veil, _white]:
		sheet.color = Color(Palette.SNOW, 0.0)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_white.z_index = 1
	add_child(_white)
	add_child(dragged)
	add_child(sounds)
	add_child(music)
	add_child(_touches)


func _ready() -> void:
	resized.connect(_arrange)


func start(content: Content, level_id: String, match_seed: int, difficulty: String = Difficulty.MEDIUM) -> void:
	open_match(Simulation.new(content, level_id, match_seed, {"difficulty": difficulty, "loadout": save.tree.loadout, "tutorial": save.lessons.is_first_match(content, save.progress, level_id, difficulty)}))


## Shows a match, new or already begun.
func open_match(new_simulation: Simulation) -> void:
	simulation = new_simulation
	save.seen.start(simulation)
	# A fusion is a surprise only once.
	for id: String in save.seen.ids("bindrune"):
		if not simulation.state.known_bindrunes.has(id):
			simulation.state.known_bindrunes.append(id)
	placement = null
	dragged.stop()
	selected = null
	explained = null
	chosen = null
	wave_explained = false
	replacing = ""
	taking = false
	selected_raft = SimGrid.NO_CELL
	raft_turns.clear()
	paused = false
	sounds.stop_all()
	_apply_settings()
	_clock = 0.0
	_pending = 0.0
	_ended_at = INF
	tutorial.begin()
	_build_interface()
	_arrange()
	_field.show_match(simulation)
	if not simulation.state.offers.is_empty():
		_panels.runes.open_next()
	# A touch could come before the first frame.
	_panels.refresh(real_clock)


## Puts a screen in front of the battle, which waits, in place of the previous one.
func cover(screen: Screen) -> void:
	uncover()
	_cover = screen
	add_child(screen)
	_panels.hide()
	_arrange()


func uncover() -> void:
	if _cover != null:
		remove_child(_cover)
		_cover.queue_free()
		_cover = null
	_panels.show()


## A match still going on can be continued later.
func leave() -> void:
	cancel()
	_keep_match()
	left.emit()


## The opening of the level, before anything else.
func tell_story() -> void:
	_panels.story.tell()


func restart() -> void:
	start(simulation.state.content, simulation.state.level_id, randi(), simulation.state.difficulty)


## New panels for each match, behind the piece in hand and the screens.
func _build_interface() -> void:
	var is_shown: bool = _cover == null
	if _panels != null:
		remove_child(_panels)
		_panels.queue_free()
	_panels = BattlePanels.new(self)
	_panels.visible = is_shown
	add_child(_panels)
	move_child(_panels, dragged.get_index())
	voices = VikingVoices.new(self, _field, _panels.shouts)


func _arrange() -> void:
	if simulation == null:
		return
	var margins: Vector2 = _safe_margins()
	layout = BattleLayout.new(size, Vector2i(simulation.state.grid.width, simulation.state.grid.height), margins.x, margins.y)
	_field.arrange(layout)
	dragged.layout = layout
	_panels.arrange(layout)
	if _cover != null:
		_cover.arrange(layout)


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
	music.wanted = _track()
	music.is_ducked = paused and _cover == null
	music.advance(delta)
	_field.actors.feel.advance(real_clock)
	if _field.actors.feel.is_holding():
		delta = 0.0
	delta *= speed * simulation.state.content.rules["pace"]
	if not is_stopped() or simulation.is_over() or _cover != null:
		_clock += delta
	if not is_stopped():
		_pending = minf(_pending + delta * SimState.TICK_RATE, MAX_STEPS)
		while _pending >= 1.0 and not is_stopped():
			_pending -= 1.0
			_field.actors.motion.remember()
			simulation.step()
			_handle_events()
			if placement != null:
				placement.refresh()
	for event: Dictionary in voices.advance(_clock):
		_show_event(event)
	_veil.color.a = _field.actors.feel.veil()
	_white.color.a = _field.actors.feel.white()
	_field.planning.placement = placement
	_look_for_places()
	dragged.advance(real_clock)
	_field.actors.falling_cell = dragged.falling_cell()
	_field.planning.selected = selected
	_field.actors.signs.shows_upgrades = not simulation.is_over() and (paused or simulation.state.phase in [SimState.PHASE_READY, SimState.PHASE_INTERMISSION])
	_field.planning.raft_cells = simulation.state.grid.raft_cells(simulation.state.grid.raft_at(selected_raft)) if selected_raft != SimGrid.NO_CELL else ([] as Array[Vector2i])
	_field.actors.entries = SimEntries.next_in_use(simulation.state) if _cover == null else ([] as Array[Vector2i])
	_field.actors.signs.shows_openings = _cover == null
	_field.advance(_clock, real_clock, _pending)
	_panels.shouts.advance(real_clock)
	_field.shore.cheering = voices.cheering
	_field.shore.talking = _who_talks()
	if real_clock - _ended_at >= END_DELAY:
		_ended_at = INF
		_panels.end.open_result()
		if not simulation.is_won():
			sounds.play("defeat")
	if _cover != null:
		_cover.advance(real_clock)
	tutorial.advance(real_clock)
	_panels.refresh(real_clock)


## Where the chosen card can go. During a wave the boats move, so it is looked at again every
## second: more often would be felt on a phone. The touch itself checks again.
func _look_for_places() -> void:
	if chosen == null or chosen.refusal() != "":
		_field.planning.open_cells = []
		_looked = []
		return
	var now: Array = [chosen, floori(real_clock) if simulation.state.has_enemies() else -1, simulation.state.phase, simulation.history.size()]
	if now != _looked:
		_looked = now
		_field.planning.open_cells = chosen.open_cells()


## On the title, in the story of a level or during the battle.
func _who_talks() -> String:
	if _cover != null:
		return _cover.speaker if _cover is TitleScreen else ""
	for narrator: String in [_panels.story.narrator, _panels.tutorial.narrator]:
		if narrator != "":
			return narrator
	return _panels.shouts.talking


## The boss has its own as long as its bar is there.
func _track() -> String:
	if _cover != null:
		return "menu"
	if _panels.boss.boss != null:
		return "boss"
	return "battle" if simulation.state.phase in [SimState.PHASE_SPAWNING, SimState.PHASE_CLEARING] else "preparation"


## Time of the battle: it stops with the game and runs with its speed.
func clock() -> float:
	return _clock


func is_stopped() -> bool:
	return _cover != null or paused or simulation.is_over() or _panels.is_asking()


## The player has something to do or to read: not the moment for a hint.
func is_busy() -> bool:
	return is_stopped() or placement != null or dragged.piece != null or has_card() or _panels.is_telling()


## Leaving the game is the last chance to save.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		_keep_match()


func _keep_match() -> void:
	if is_playable() and not simulation.history.is_empty():
		save.keep_match(simulation)


func _handle_events() -> void:
	if selected_raft != SimGrid.NO_CELL and not has_news(selected_raft):
		selected_raft = SimGrid.NO_CELL
	var must_keep := false
	var has_learned := false
	for event: Dictionary in simulation.take_events():
		save.seen.learn(event)
		has_learned = save.lessons.learn(event, simulation) or has_learned
		must_keep = must_keep or event["type"] in KEPT_AFTER
		if event["type"] == "match_ended":
			cancel()
			awards = save.finish_match(simulation)
		elif event["type"] == "tower_unlocked":
			# The surprise belongs to the party.
			explained = null
			chosen = null
			_panels.home.await_party(event["tower_type"])
		if not voices.holds_back(event):
			_show_event(event)
	if must_keep:
		_keep_match()
	if has_learned:
		save.write()


## Sights, sounds and news of an event.
func _show_event(event: Dictionary) -> void:
	_field.actors.show_event(event)
	sounds.play(EventSounds.id_for(event, simulation), EventSounds.pitch_for(event))
	match event["type"]:
		"raft_placed", "raft_removed", "raft_eaten", "ice_melted", "ice_formed":
			_field.terrain.refresh()
		"placement_undone":
			if event["raft"]:
				_field.terrain.refresh()
		"bazaar_changed":
			raft_turns.clear()
			# What is in the hand is no longer on sale: something else would be paid.
			_touches.let_go_of_goods()
			for piece: Placement in [placement, chosen]:
				if piece != null and piece.is_on_sale():
					cancel()
					break
			_panels.home.change_places()
		"ice_cracking":
			notify(tr("ui.ice_cracking"))
		"entry_opened":
			# A tower may have just been unlocked.
			_panels.notice.say_after(tr("ui.entry_opened"), real_clock)
		"guardian_coming":
			var own: String = "enemy.%s.coming" % event["enemy_type"]
			notify(tr(own) if event["tower_type"] == "" and tr(own) != own else tr("ui.guardian_coming").format({"guardian": tr("enemy.%s.name" % event["enemy_type"])}))
		"tower_unlocked":
			_panels.home.celebrate(event["tower_type"])
			notify(tr("ui.tower_unlocked").format({"tower": tr("tower.%s.name" % event["tower_type"])}))
		"rune_found", "rune_taken":
			_panels.flight.launch(event["rune"], layout.to_canvas(event["pos"]), real_clock)
		"rune_offered":
			# It may have waited for a jump that ended the match.
			if is_playable() and not _panels.runes.visible:
				cancel()
				_panels.runes.open_next()
		"bindrune_discovered":
			_panels.discovery.announce(event["bindrune"])
		"enemy_leaked":
			voices.jump(event)
		"notch_broken":
			voices.cheer()
		"viking_back", "gift_gold":
			voices.fly_back(event)
		"enemy_spawned" when simulation.state.content.enemies[event["enemy_type"]]["crosses"]:
			notify(tr("enemy.%s.coming" % event["enemy_type"]))
		"match_ended":
			_ended_at = real_clock
			if event["won"]:
				sounds.play("victory")


func notify(text: String) -> void:
	_panels.notice.say(text, real_clock)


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


## The tutorial from the beginning, in this match and wherever it is.
func review_tutorial() -> void:
	save.lessons.ask()
	save.write()
	tutorial.begin()
	toggle_pause()
	notify(tr("ui.tutorial_again"))


func toggle_speed() -> void:
	speed = 3 - speed
	sounds.play("ui_tap")


func toggle_setting(key: String) -> void:
	save.settings.toggle(key)
	_settings_changed()
	if key == "large":
		_arrange()


func toggle_all_sound() -> void:
	save.settings.toggle_all_sound()
	_settings_changed()


func _settings_changed() -> void:
	save.write()
	_apply_settings()
	sounds.play("ui_tap")


func _apply_settings() -> void:
	sounds.enabled = save.settings.is_on("sound")
	sounds.volume_db = Settings.LOUDNESS[save.settings.values["sound"]]
	music.level = save.settings.values["music"]
	_field.actors.feel.enabled = save.settings.is_on("shake")
	UiKit.is_large = save.settings.is_on("large")


## Where the card of a piece is, on the canvas.
func place_of(piece: Placement) -> Vector2:
	return _panels.home.place_of(piece)


func wave_place() -> Vector2:
	return _panels.home.wave_place()


## Not even with the last enemy still in sight on the shore: the simulation has already removed it.
func can_call_wave() -> bool:
	return simulation.check({"type": "start_wave"}) == "" and not _field.actors.arrivals.is_before_impact()


func call_wave() -> void:
	if can_call_wave():
		cancel()
		play({"type": "start_wave"})


## A card of the panel has been pressed.
func hold_tower(type: String) -> void:
	_touches.hold(Placement.for_tower(simulation, type))


func hold_raft(index: int) -> void:
	_touches.hold(Placement.for_raft(simulation, index, raft_turns.get(index, 0)))


func has_potion_in(index: int) -> bool:
	return not simulation.state.potion.is_empty() and index == simulation.state.rafts.size() - 1


## Whatever that place of the bazaar has.
func hold_place(index: int) -> void:
	if has_potion_in(index):
		_touches.hold(Placement.for_potion(simulation))
	else:
		hold_raft(index)


func hold_rune(id: String) -> void:
	_touches.hold(Placement.for_rune(simulation, id))


## A simple touch chooses the card, to place it with another one on the field. The next
## touches turn a raft; the other cards are explained in the meantime.
func touch_card(piece: Placement) -> void:
	if not piece.is_same_piece(chosen):
		cancel()
		chosen = piece
		explained = null if piece.is_raft() else piece
		sounds.play("ui_open")
		if piece.is_raft():
			notify(_raft_hint(piece))
		elif piece.refusal() == "":
			notify(tr("ui.touch_a_cell" if piece.tower_type != "" else "ui.touch_a_tower"))
	elif piece.can_turn():
		raft_turns[piece.raft] = (piece.rotation + 1) % 4
		chosen = Placement.for_raft(simulation, piece.raft, raft_turns[piece.raft])
		sounds.play("ui_rotate")
	else:
		close_card()


func _raft_hint(piece: Placement) -> String:
	var turns: bool = piece.can_turn()
	if simulation.state.level["raft_waves"] > 0:
		return tr("ui.slab_hint") + (" " + tr("ui.turn_hint") if turns else "")
	return tr("ui.raft_hint" if turns else "ui.touch_the_water")


func explain_wave() -> void:
	cancel()
	wave_explained = true
	sounds.play("ui_open")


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
	elif piece.is_rune() and piece.error == "no_free_slot":
		selected = simulation.state.tower_at[piece.cell]
		replacing = piece.rune
		sounds.play("ui_open")
	elif play(piece.command()):
		dragged.fall(Vector2(piece.cell) + (piece.middle() if piece.is_raft() else Vector2.ONE / 2.0))
		if piece.is_raft():
			raft_turns.erase(piece.raft)


func cancel() -> void:
	if placement != null:
		dragged.go_home(_panels.home.place_of(placement))
	placement = null
	selected = null
	explained = null
	chosen = null
	wave_explained = false
	replacing = ""
	taking = false
	selected_raft = SimGrid.NO_CELL
	_panels.notice.dismiss()


## A tower, a card of the shop, a raft or the next wave is being looked at in the bottom panel.
func has_card() -> bool:
	return selected != null or explained != null or chosen != null or wave_explained or selected_raft != SimGrid.NO_CELL


func close_card() -> void:
	cancel()
	sounds.play("ui_close")


## True on the bottom panel, with whatever it shows.
func is_on_panel(pos: Vector2) -> bool:
	return _panels.covers(pos)


func undo() -> void:
	cancel()
	play({"type": "undo"})


func can_undo() -> bool:
	return simulation.check({"type": "undo"}) == ""


## False behind a screen and after the end.
func is_playable() -> bool:
	return simulation != null and not simulation.is_over() and _cover == null


func upgrade_selected() -> void:
	play({"type": "upgrade", "cell": selected.cell})


## The rune that waits takes the place of another one of the selected tower.
func replace_rune(slot: int) -> void:
	play({"type": "inscribe", "rune": replacing, "cell": selected.cell, "slot": slot})
	replacing = ""


## The rune goes back into the bag.
func take_rune(slot: int) -> void:
	play({"type": "take_rune", "cell": selected.cell, "slot": slot})
	taking = false


func reroll() -> void:
	play({"type": "reroll"})


func sell_selected() -> void:
	if play({"type": "sell", "cell": selected.cell}):
		cancel()


## A raft worth a look: it can be removed, or it is a slab that comes and goes.
func has_news(cell: Vector2i) -> bool:
	return simulation.raft_waves_left(cell) > 0 or simulation.check({"type": "remove_raft", "cell": cell}) == ""


func remove_raft() -> void:
	if play({"type": "remove_raft", "cell": selected_raft}):
		cancel()
