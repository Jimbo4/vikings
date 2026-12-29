extends Control
## Entry point: checks the data and opens the game screen.

const FIRST_LEVEL := "fjord_01"

@onready var _status: Label = $Status


func _ready() -> void:
	get_window().title = tr("app.title")
	var content: Content = Content.load_default()
	if not content.is_valid():
		for error: String in content.errors:
			push_error(error)
		_status.text = "%s\n\n%s" % [tr("app.bad_data"), "\n".join(content.errors)]
		return
	_status.hide()
	var battle := Battle.new()
	battle.settings = Settings.open()
	add_child(battle)
	battle.start(content, FIRST_LEVEL, randi())
	battle.open_title()
