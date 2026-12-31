class_name EndWindow
extends Modal
## The result: a band over the field, the rubies that land one by one beside their
## reason, and what to do next. The shore stays in sight, with whoever is left.
## Layout from art/scenes/end_win.toml and end_loss.toml.

## Distance of the band from the top of the field.
const BAND_Y := 134.0
const BAND_HEIGHT := 74.0
const PRIZES_Y := 22.0
const RUBY_STEP := 18.0
const FIRST_LANDING := 0.5
const LANDING_STEP := 0.3
## Each ruby sounds a little higher than the one before.
const PITCH_STEP := 1.06
## Reason of an award -> its icon.
const REASONS: Dictionary = {Progress.WON: "won", Progress.AGAIN: "won", Progress.DEFEAT: "wave"}

var _band := Control.new()
var _top := Control.new()
var _total: Label
## In landing order.
var _rubies: Array[Icon] = []
var _landed: int = 0


func setup(battle: Battle) -> void:
	super(battle)
	for part: Control in [_band, _top]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


func arrange() -> void:
	super()
	_band.position = _battle.layout.field + Vector2(_battle.layout.field_size.x / 2.0, BAND_Y)
	_band.position.x = _battle.layout.left
	_top.position = Vector2(_battle.layout.left, _battle.layout.hud_top)


func open_result() -> void:
	open(0.0)
	_rubies.clear()
	_landed = 0
	var won: bool = _battle.simulation.is_won()
	_show_band(won)
	_show_total()
	_show_prizes()
	# "Again" comes first in the row, but gold is for what is best to do next.
	var again: Button = _add_button(not won, _battle.restart, "ui.again", "retry")
	var leave: Button = _add_button(won, _battle.leave, "ui.next" if won else "ui.map", "play" if won else "")
	page.move_child(again, 0)
	page.move_child(leave, 1)


## `now` is real time in seconds.
func advance(now: float) -> void:
	for i: int in _rubies.size():
		var since: float = now - _opened_at - FIRST_LANDING - i * LANDING_STEP
		if since < 0.0:
			continue
		_rubies[i].show()
		_rubies[i].seconds = since
		if i == _landed:
			_landed += 1
			_battle.sounds.play("ruby", pow(PITCH_STEP, i))
			_total.text = str(_battle.save.progress.rubies - _rubies.size() + _landed)


func _show_band(won: bool) -> void:
	var s: SimState = _battle.simulation.state
	UiKit.clear(_band)
	UiKit.panel(_band, Rect2(-_battle.layout.left, 0.0, _battle.layout.size.x, BAND_HEIGHT), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var title: Label = UiKit.title(_band, Vector2(BattleLayout.WIDTH / 2.0, 14), tr("ui.victory" if won else "ui.defeat"), UiKit.CENTER)
	title.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	title.modulate = Palette.GOLD if won else Color.WHITE
	var place: String = tr("level.%s.name" % s.level_id)
	var score: String = "%d/%d" % [s.vikings.size(), s.content.vikings.size()]
	if not won:
		score = "%d/%d" % [s.waves_started, s.level["waves"].size()]
	# One flame for each step of difficulty, then the level, then the score.
	var flames: float = 12.0 * (Difficulty.ALL.find(s.difficulty) + 1)
	var name_width: float = UiKit.text_width(place)
	var x: float = floorf((BattleLayout.WIDTH - flames - name_width - UiKit.text_width(score, UiKit.SAGA) - 50.0) / 2.0)
	Icon.create(_band, Vector2(x + floorf(flames / 2.0), 53), "level_" + s.difficulty, "idle")
	UiKit.line(_band, Vector2(x + flames + 6.0, 49), place)
	x += flames + name_width + 38.0
	Icon.create(_band, Vector2(x, 52), "viking" if won else "wave")
	UiKit.title(_band, Vector2(x + 11.0, 49), score)


## Rubies owned, instead of the band of the match.
func _show_total() -> void:
	UiKit.clear(_top)
	var above: float = _top.position.y
	UiKit.panel(_top, Rect2(-_battle.layout.left, -above, _battle.layout.size.x, above + BattleLayout.BAND - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var won: int = _battle.awards.reduce(func(sum: int, award: Dictionary) -> int: return sum + award["rubies"], 0)
	_total = UiKit.title(_top, Vector2(246, 6), str(_battle.save.progress.rubies - won), UiKit.RIGHT)
	Icon.create(_top, Vector2(255, 10), "ruby")


func _show_prizes() -> void:
	if _battle.awards.is_empty():
		UiKit.paragraph(page, Rect2(10, 14, 250, 24), tr("ui.defeat_text"), UiKit.CENTER)
		return
	const GAP := 14.0
	var width: float = -GAP
	var count: int = 0
	for award: Dictionary in _battle.awards:
		width += 20.0 + GAP
		count += award["rubies"]
	# The largest prizes are closer together.
	var step: float = minf(RUBY_STEP, floorf((BattleLayout.WIDTH - 12.0 - width) / maxi(count, 1)))
	width += count * step
	var x: float = floorf((BattleLayout.WIDTH - width) / 2.0)
	for award: Dictionary in _battle.awards:
		Icon.create(page, Vector2(x + 6.0, PRIZES_Y), REASONS[award["reason"]])
		x += 27.0
		for i: int in award["rubies"]:
			var ruby: Icon = Icon.create(page, Vector2(x, PRIZES_Y), "ruby_large", "shine")
			ruby.hide()
			_rubies.append(ruby)
			x += step
		x += GAP - 7.0


func _add_button(is_gold: bool, action: Callable, key: String, symbol: String) -> Button:
	var rect: Rect2 = Rect2(108, 44, 158, 36) if is_gold else Rect2(4, 44, 100, 36)
	var button: Button = UiKit.button(page, rect, guarded(action), "GoldButton" if is_gold else "SoftButton")
	var middle: float = rect.size.x / 2.0
	var text: Label = UiKit.line(button, Vector2(middle + (8.0 if symbol != "" else 0.0), 15), tr(key), UiKit.CENTER)
	if symbol != "":
		var icon: Icon = Icon.create(button, Vector2(middle - (27.0 if is_gold else 22.0), 18), symbol)
		if is_gold:
			UiKit.on_gold([icon])
	if is_gold:
		text.add_theme_font_override("font", UiKit.SKALD_PLAIN)
		text.add_theme_color_override("font_color", Palette.INK)
	return button
