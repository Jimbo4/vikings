class_name TitleScreen
extends Screen
## The first thing on screen: the logo over the fjord and the ways into the game. Gold
## goes to the match to continue, when there is one, otherwise to the levels. The touch
## also lets browsers play sounds. Layout from art/scenes/menu.toml and its compact twin.

signal levels_pressed
signal continue_pressed
signal tree_pressed
signal edda_pressed
signal sound_pressed

const MAIN := Rect2(4, 5, 262, 42)
const ROW_TOP := 51.0
const ROW_HEIGHT := 42.0
const GAP := 2.0
const LOGO_CENTER := 92.0
## Written by the publish workflow only: tells friends which build they tried.
const BUILD_INFO := "res://build_info.json"

## Who of the crew on the shore is speaking, empty when nobody is.
var speaker: String = ""

var _speech: String = ""
var _voices: VikingVoices
var _bubble: SpeechBubble
var _logo: Icon
var _back: Panel
var _page := Control.new()
var _corner := Control.new()
var _sound: Icon


## `rubies` are those still to spend.
func _init(can_continue: bool, rubies: int, sound_on: bool, note: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = UiKit.panel(self, Rect2(), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_logo = Icon.create(self, Vector2.ZERO, "logo")
	for part: Control in [_page, _corner]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	var main: Button = UiKit.button(_page, MAIN, continue_pressed.emit if can_continue else levels_pressed.emit, "GoldButton")
	var text: Label = UiKit.title(main, Vector2(142, 14), tr("ui.continue" if can_continue else "ui.levels"), UiKit.CENTER)
	text.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	var mark: Icon = Icon.create(main, Vector2(66 if can_continue else 72, 21), "play" if can_continue else "won")
	UiKit.on_gold([text])
	UiKit.silhouette(mark, Palette.INK)
	if can_continue:
		_add_choice(0, 3, "won", tr("ui.levels"), levels_pressed.emit)
	_add_choice(int(can_continue), 2 + int(can_continue), "tree/node_sacred_oak", tr("ui.yggdrasil"), tree_pressed.emit, rubies)
	_add_choice(1 + int(can_continue), 2 + int(can_continue), "book", tr("encyclopedia.title"), edda_pressed.emit)
	UiKit.line(_page, Vector2(BattleLayout.WIDTH / 2.0, -12.0), note, UiKit.CENTER)
	var sound: Button = UiKit.button(_corner, Rect2(BattleLayout.WIDTH - UiKit.TOUCH, 0, UiKit.TOUCH, UiKit.TOUCH), sound_pressed.emit)
	UiKit.panel(sound, Rect2(4, 5, 24, 18), Palette.INK_SOFT)
	_sound = Icon.create(sound, Vector2(16, 14), "")
	show_sound(sound_on)
	_add_version(_version())


func show_sound(is_on: bool) -> void:
	_sound.symbol = "sound_on" if is_on else "sound_off"


func arrange(layout: BattleLayout) -> void:
	size = layout.size
	UiKit.place(_back, Rect2(0.0, layout.panel.position.y + UiKit.PLANE_MARGIN, layout.size.x, layout.size.y - layout.panel.position.y))
	_logo.position = Vector2(layout.left + BattleLayout.WIDTH / 2.0, maxf(layout.field.y, layout.top) + LOGO_CENTER).round()
	_page.position = layout.panel.position
	_corner.position = Vector2(layout.left, layout.hud_top)
	_show_bubble()


## One of the crew says something until the player leaves the title.
func tell(viking: String, text: String, voices: VikingVoices) -> void:
	speaker = viking
	_speech = text
	_voices = voices
	_show_bubble()


## Again when the screen changes shape.
func _show_bubble() -> void:
	if speaker == "":
		return
	if _bubble != null:
		_bubble.queue_free()
	_bubble = SpeechBubble.create(self, speaker, _speech, _voices.head_of(speaker), _voices.bounds(), Story.TEXT_WIDTH)


## With two choices the text is beside the picture, with three below it.
func _add_choice(index: int, count: int, icon: String, text: String, action: Callable, rubies: int = -1) -> void:
	var width: float = floorf((MAIN.size.x - (count - 1) * GAP) / count)
	var button: Button = UiKit.button(_page, Rect2(MAIN.position.x + index * (width + GAP), ROW_TOP, width, ROW_HEIGHT), action, "SoftButton")
	if count == 3:
		var has_number: bool = rubies >= 0
		Icon.create(button, Vector2(34 if has_number else 43, 15), icon)
		UiKit.line(button, Vector2(43, 28), text, UiKit.CENTER)
		if has_number:
			_add_rubies(button, Vector2(50, 12), rubies)
		return
	Icon.create(button, Vector2(20, 21), icon)
	UiKit.line(button, Vector2(38, 11 if rubies >= 0 else 18), text)
	if rubies >= 0:
		_add_rubies(button, Vector2(38, 23), rubies)


func _add_rubies(button: Button, at: Vector2, rubies: int) -> void:
	UiKit.title(button, at, str(rubies))
	Icon.create(button, at + Vector2(UiKit.text_width(str(rubies), UiKit.SAGA) + 7.0, 4), "ruby")


## On a dark plane, to be read over the mountains.
func _add_version(text: String) -> void:
	if text == "":
		return
	var plate: Panel = UiKit.panel(_corner, Rect2(5, 5, UiKit.text_width(text) + 10.0, UiKit.FONT_SIZE + 6.0), Palette.INK_SOFT)
	UiKit.line(plate, Vector2(5, 6), text)


static func _version() -> String:
	if not FileAccess.file_exists(BUILD_INFO):
		return ""
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO))
	return str(info.get("version", "")) if info is Dictionary else ""
