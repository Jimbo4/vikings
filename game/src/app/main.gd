class_name Main
extends Control
## Entry point: checks the data, then moves between title, map and match.

var battle := Battle.new()

var _content: Content
var _save: SaveGame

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
	_save.tree.repair(_content)
	battle.save = _save
	battle.left.connect(_leave_battle)
	add_child(battle)
	# The fjord waits behind the title.
	battle.start(_content, _content.voyage[0], randi())
	_open_title(tr("ui.damaged_save") if _save.was_damaged else "")


func _open_title(note: String = "") -> void:
	var title := TitleScreen.new(not _save.match_data.is_empty(), note)
	title.play_pressed.connect(_open_map)
	title.continue_pressed.connect(_continue_match)
	battle.cover(title)


func _open_map() -> void:
	var level: String = battle.simulation.state.level_id
	var map := MapScreen.new(_content, _save.progress, battle.sounds, level)
	map.chosen.connect(_play)
	map.closed.connect(_close_map)
	battle.cover(map)
	battle.sounds.play("ui_open")


func _close_map() -> void:
	battle.sounds.play("ui_close")
	_open_title()


func _play(level: String, difficulty: String) -> void:
	battle.start(_content, level, randi(), difficulty)
	battle.uncover()


## The match waits in pause, so that it does not start again by surprise.
func _continue_match() -> void:
	var simulation: Simulation = _save.open_match(_content)
	if simulation == null:
		_open_map()
		return
	battle.open_match(simulation)
	battle.uncover()
	battle.toggle_pause()


func _leave_battle() -> void:
	if battle.simulation.is_over():
		_open_map()
	else:
		_open_title()
