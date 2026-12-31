class_name SpeechBubble
extends Panel
## What one of the crew says, with the name on top and the tail towards the head.

const MARGIN := Vector2(6.0, 5.0)
const NAME_HEIGHT := 11.0
const TAIL := 5.0
## Room for the arrow of a speech that goes on with a touch.
const ARROW := 14.0
## Large texts get wider bubbles.
const LARGE_WIDTH := 1.25


## `anchor` is the head of who speaks; the bubble stays inside `bounds`. Longer lines
## than `width` wrap.
static func create(parent: Control, viking: String, text: String, anchor: Vector2, bounds: Rect2, width: float, has_arrow: bool = false) -> SpeechBubble:
	if UiKit.is_large:
		width = minf(width * LARGE_WIDTH, bounds.size.x - 2.0 * MARGIN.x - (ARROW if has_arrow else 0.0))
	var bubble := SpeechBubble.new()
	bubble.add_theme_stylebox_override("panel", UiKit.plane(Color.WHITE))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bubble)
	var speaker: String = TranslationServer.translate("viking.%s.name" % viking)
	var inside: float = minf(maxf(ceilf(UiKit.words_width(text)) + 1.0, UiKit.text_width(speaker.to_upper(), UiKit.SAGA_PLAIN)), width)
	var height: float = UiKit.line_count(text, inside) * UiKit.row()
	var box: Vector2 = Vector2(inside + (ARROW if has_arrow else 0.0), NAME_HEIGHT + height) + MARGIN * 2.0
	var corner: Vector2 = anchor - Vector2(box.x / 2.0, box.y + TAIL)
	corner = corner.clamp(bounds.position, bounds.end - box - Vector2(0.0, TAIL)).round()
	UiKit.place(bubble, Rect2(corner, box))
	var title: Label = UiKit.title(bubble, MARGIN + Vector2(0.0, 1.0), speaker)
	title.add_theme_font_override("font", UiKit.SAGA_PLAIN)
	title.add_theme_color_override("font_color", Palette.BLUE_DARK)
	var label: Label = UiKit.paragraph(bubble, Rect2(MARGIN + Vector2(0.0, NAME_HEIGHT + 2.0), Vector2(inside, height)), text)
	UiKit.set_words(label, true)
	label.add_theme_color_override("font_color", Palette.INK)
	Icon.create(bubble, Vector2(clampf(anchor.x - corner.x, 8.0, box.x - 8.0), box.y + 2.0).round(), "tail")
	if has_arrow:
		Icon.create(bubble, box - Vector2(9.0, 9.0), "play").self_modulate = Palette.BLUE
	return bubble
