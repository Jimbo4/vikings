class_name Main
extends Control
## Entry point: checks the data, then moves between title, levels and match.

var battle := Battle.new()

var _content: Content
var _save: SaveGame
## Kept, or the page would call nobody.
var _on_page_seen: JavaScriptObject

@onready var _status: Label = $Status


func _ready() -> void:
	get_window().title = tr("app.title")
	_content = Content.load_default()
	if not _content.is_valid():
		for error: String in _content.errors:
			push_error(error)
		_status.text = "%s\n\n%s" % [tr("app.bad_data"), "\n".join(_content.errors)]
		return
	_status.hide()
	_save = SaveGame.open()
	UiKit.is_large = _save.settings.is_on("large")
	var raise: int = _save.progress.settle(_content)
	_save.tree.repair(_content)
	if raise > 0:
		_save.write()
	battle.save = _save
	battle.left.connect(_leave_battle)
	add_child(battle)
	_listen_to_the_page()
	# The fjord waits behind the title.
	battle.start(_content, _content.voyage[0], randi())
	var note: String = tr("ui.damaged_save") if _save.was_damaged else ""
	_open_title(tr("ui.prizes_raised").format({"rubies": raise}) if raise > 0 else note)


func _open_title(note: String = "") -> TitleScreen:
	var title := TitleScreen.new(not _save.match_data.is_empty(), _save.tree.available(_content), _save.settings.hears_anything(), note)
	title.levels_pressed.connect(_open_levels)
	title.continue_pressed.connect(_continue_match)
	title.tree_pressed.connect(_open_tree)
	title.edda_pressed.connect(_open_edda)
	title.sound_pressed.connect(func() -> void:
		battle.toggle_all_sound()
		title.show_sound(_save.settings.hears_anything()))
	title.news_opened.connect(battle.sounds.play.bind("ui_open"))
	title.news_closed.connect(battle.sounds.play.bind("ui_close"))
	battle.cover(title)
	return title


## Browsers let music start only after a finger or a key has been released, and keep it
## going behind a page that nobody sees, where no frame is drawn: the page itself has to
## tell.
func _listen_to_the_page() -> void:
	battle.music.is_allowed = not OS.has_feature("web")
	if not OS.has_feature("web"):
		return
	_on_page_seen = JavaScriptBridge.create_callback(func(_event: Array) -> void: _show_or_hide())
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _on_page_seen)


func _show_or_hide() -> void:
	battle.music.is_away = JavaScriptBridge.get_interface("document").hidden


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and not event.is_pressed():
		battle.music.is_allowed = true


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		battle.music.is_away = true
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		battle.music.is_away = false


func _open_levels() -> void:
	_show_levels(battle.simulation.state.level_id)
	battle.sounds.play("ui_open")


func _show_levels(level: String) -> void:
	var levels := LevelsScreen.new(_content, _save.progress, _save.tree.available(_content), battle.sounds, level)
	levels.chosen.connect(_play)
	levels.closed.connect(_go_to_title)
	battle.cover(levels)


func _open_tree() -> void:
	var yggdrasil := YggdrasilScreen.new(_content, _save.tree, battle.sounds, _save.write)
	yggdrasil.closed.connect(_go_to_title)
	battle.cover(yggdrasil)
	battle.sounds.play("ui_open")


func _go_to_title() -> void:
	battle.sounds.play("ui_close")
	_open_title()


func _open_edda() -> void:
	var edda := EddaScreen.new(_content, _save.seen, battle.sounds)
	edda.closed.connect(_go_to_title)
	battle.cover(edda)
	battle.sounds.play("ui_open")


func _play(level: String, difficulty: String) -> void:
	battle.start(_content, level, randi(), difficulty)
	battle.uncover()
	battle.tell_story()


## The match waits in pause, so that it does not start again by surprise. After an update
## it may not be possible to play it again: the oldest of the crew says so.
func _continue_match() -> void:
	var simulation: Simulation = _save.open_match(_content)
	if simulation == null:
		_open_title().tell("viking_09", tr("story.match_lost"), battle.voices)
		battle.sounds.play("ui_open")
		return
	battle.open_match(simulation)
	battle.uncover()
	battle.toggle_pause()


func _leave_battle() -> void:
	if battle.simulation.is_over():
		_open_levels()
	else:
		_open_title()
