extends Control
## Start-up check of the game data. The game screen replaces it in M1-D2.

@onready var _status: Label = $Status


func _ready() -> void:
	get_window().title = tr("app.title")
	var content: Content = Content.load_default()
	if content.is_valid():
		_status.text = tr("app.ready")
		return
	for error: String in content.errors:
		push_error(error)
	_status.text = "%s\n\n%s" % [tr("app.bad_data"), "\n".join(content.errors)]
