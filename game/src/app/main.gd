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
	var title := TitleScreen.new(not _save.match_data.is_empty(), _save.tree.available(_content), _save.settings.is_on("sound"), note)
	title.levels_pressed.connect(_open_map)
	title.continue_pressed.connect(_continue_match)
	title.tree_pressed.connect(_open_tree.bind(_go_to_title))
	title.encyclopedia_pressed.connect(func() -> void:
		battle.sounds.play("ui_open")
		_open_encyclopedia("towers"))
	title.sound_pressed.connect(func() -> void:
		battle.toggle_setting("sound")
		title.show_sound(_save.settings.is_on("sound")))
	battle.cover(title)


func _open_map() -> void:
	_show_map(battle.simulation.state.level_id)
	battle.sounds.play("ui_open")


func _show_map(level: String) -> void:
	var map := MapScreen.new(_content, _save.progress, _save.tree, battle.sounds, level)
	map.chosen.connect(_play)
	map.closed.connect(_go_to_title)
	map.tree_pressed.connect(func() -> void: _open_tree(_go_back.bind(map.level)))
	battle.cover(map)


## `back` is where the player comes from.
func _open_tree(back: Callable) -> void:
	var tree := TreeScreen.new(_content, _save.tree, battle.sounds, _save.write)
	tree.closed.connect(back)
	battle.cover(tree)
	battle.sounds.play("ui_open")


func _go_back(level: String) -> void:
	battle.sounds.play("ui_close")
	_show_map(level)


func _go_to_title() -> void:
	battle.sounds.play("ui_close")
	_open_title()


func _open_encyclopedia(tab: String) -> void:
	var pages := EncyclopediaScreen.new(_content, _save.seen, battle.sounds, tab)
	pages.closed.connect(_go_to_title)
	pages.chosen.connect(_open_entry)
	battle.cover(pages)


func _open_entry(kind: String, id: String) -> void:
	var entry := EntryScreen.new(_content, _save.seen, battle.sounds, kind, id)
	entry.closed.connect(func() -> void:
		battle.sounds.play("ui_close")
		_open_encyclopedia(EncyclopediaScreen.tab_of(entry.kind)))
	battle.cover(entry)
	battle.sounds.play("ui_open")


## Who owns more towers than the guardians bring chooses them first.
func _play(level: String, difficulty: String) -> void:
	var data: Dictionary = _content.level(level, difficulty)
	if not _save.tree.needs_hand(_content, data):
		_start(level, difficulty)
		return
	var hand := HandScreen.new(_content, _save.tree, battle.sounds, data)
	hand.closed.connect(_go_back.bind(level))
	hand.started.connect(func() -> void:
		_save.write()
		battle.sounds.play("ui_open")
		_start(level, difficulty))
	battle.cover(hand)


func _start(level: String, difficulty: String) -> void:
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
