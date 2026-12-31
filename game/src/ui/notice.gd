class_name Notice
extends Label
## A short message right above the shore, on a dark plane as large as the text.

## A short notice, plus the time to read every line after the first.
const SECONDS := 2.5
const LINE_SECONDS := 1.5
const WIDEST := BattleLayout.WIDTH - 24.0

var _until: float = 0.0
var _layout: BattleLayout
var _next: String = ""


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Otherwise its height depends on the width it had before.
	clip_text = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("normal", UiKit.plane(Palette.INK_SOFT))


func say(message: String, now: float) -> void:
	text = message
	_until = now + SECONDS + LINE_SECONDS * (UiKit.line_count(text, WIDEST) - 1)
	arrange(_layout)


## Said as soon as the one on the screen has been read.
func say_after(message: String, now: float) -> void:
	if now >= _until:
		say(message, now)
	else:
		_next = message


func dismiss() -> void:
	_until = 0.0
	_next = ""


func advance(now: float) -> void:
	if _next != "" and now >= _until:
		say(_next, now)
		_next = ""
	visible = now < _until


func arrange(layout: BattleLayout) -> void:
	_layout = layout
	UiKit.set_words(self)
	var lines: int = UiKit.line_count(text, WIDEST)
	var width: float = WIDEST if lines > 1 else ceilf(UiKit.words_width(text))
	var plane := Vector2(width + 10.0, lines * UiKit.row() + 6.0)
	UiKit.place(self, Rect2(layout.left + floorf((BattleLayout.WIDTH - plane.x) / 2.0), layout.shore.position.y - 12.0 - plane.y, plane.x, plane.y))
