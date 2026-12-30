class_name Story
extends Control
## The opening of a level: one of the crew says what is going on, in a sentence or two.
## Every touch goes on, and nothing below can be touched until the end. Texts are in
## locale/story.csv, "story.<level>.1" and so on; the narrator is written in the level.

const TEXT_WIDTH := 196.0

## Who is speaking, empty when the story is over.
var narrator: String = ""

var _battle: Battle
var _keys: Array[String] = []
var _bubble: SpeechBubble


func setup(battle: Battle) -> void:
	_battle = battle
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func tell() -> void:
	var s: SimState = _battle.simulation.state
	_keys.clear()
	while tr(_key(s.level_id, _keys.size() + 1)) != _key(s.level_id, _keys.size() + 1):
		_keys.append(_key(s.level_id, _keys.size() + 1))
	if _keys.is_empty():
		return
	narrator = s.level["narrator"]
	show()
	arrange()


## Also after the screen has changed shape.
func arrange() -> void:
	if not visible:
		return
	if _bubble != null:
		_bubble.queue_free()
	_bubble = SpeechBubble.create(self, narrator, tr(_keys[0]), _battle.voices.head_of(narrator), _battle.voices.bounds(), TEXT_WIDTH, true)


static func _key(level: String, index: int) -> String:
	return "story.%s.%d" % [level, index]


## At the release: a finger sends two presses, one of them as a mouse, and the second
## would reach the card behind a story that has just ended.
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed):
		return
	accept_event()
	_battle.sounds.play("ui_tap")
	_keys.pop_front()
	if _keys.is_empty():
		narrator = ""
		hide()
	else:
		arrange()
