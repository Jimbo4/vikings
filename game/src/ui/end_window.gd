class_name EndWindow
extends Modal
## The result: a band over the field with the reasons for the rubies, which come one by one
## while the total goes up, and what to do next. The shore stays in sight, with whoever is
## left. Layout from art/scenes/end_win.toml and end_loss.toml.

## Distance of the band from the top of the field.
const BAND_Y := 102.0
const BAND_HEIGHT := 56.0
const ROWS_Y := 54.0
const ROW_STEP := 18.0
const RULE_X := 118.0
const LARGE_RULE_X := 90.0
## Right end of the rubies of a row.
const SHARE_X := 214.0
## Time before the first row, and between a row and the next one.
const ROW_SECONDS := 0.4
## After the last row.
const TOTAL_SECONDS := 0.3
## Each row sounds a little higher than the one before.
const PITCH_STEP := 1.12
## Reason of an award -> its icon.
const REASONS: Dictionary[String, String] = {Progress.VIKINGS: "viking", Progress.WAVES: "wave", Progress.COINS: "coin", Progress.WON: "won"}

var _band := Control.new()
var _top := Control.new()
## Rubies to spend, in the band of the match.
var _owned: Label
var _total: Label
var _ruby: Icon
var _rows: Array[Control] = []
## Rows on screen.
var _shown: int = 0
var _shown_at: float = 0.0
var _is_over: bool = false


func setup(battle: Battle) -> void:
	super(battle)
	for part: Control in [_band, _top]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


func arrange() -> void:
	super()
	_band.position = Vector2(_battle.layout.left, _battle.layout.field.y + BAND_Y)
	_top.position = Vector2(_battle.layout.left, _battle.layout.hud_top)


func open_result() -> void:
	open(0.0)
	var won: bool = _battle.simulation.is_won()
	_show_band(won)
	_show_owned()
	_total = UiKit.title(page, Vector2(139, 15), "", UiKit.RIGHT)
	_total.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	_total.modulate = Palette.GOLD
	_ruby = Icon.create(page, Vector2(152, 22), "ruby_large", "shine")
	_is_over = false
	_show_rows(0)
	# "Again" comes first in the row, but gold is for what is best to do next.
	var again: Button = _add_button(not won, _battle.restart, "ui.again", "retry")
	var leave: Button = _add_button(won, _battle.leave, "ui.next" if won else "ui.map", "play" if won else "")
	page.move_child(again, 0)
	page.move_child(leave, 1)


## `now` is real time in seconds.
func advance(now: float) -> void:
	_ruby.seconds = now - _shown_at
	if _is_over:
		return
	var rows: int = clampi(int((now - _opened_at) / ROW_SECONDS), 0, _rows.size())
	if rows > _shown:
		if _battle.awards[rows - 1]["rubies"] > 0:
			_battle.sounds.play("ruby", pow(PITCH_STEP, rows - 1))
		_show_rows(rows)
	if now - _opened_at >= ROW_SECONDS * _rows.size() + TOTAL_SECONDS:
		_finish()


## A touch outside the buttons does not wait.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _is_over and _battle.real_clock - _opened_at >= GUARD_SECONDS:
		_finish()


func _finish() -> void:
	_is_over = true
	_show_rows(_rows.size())
	if Progress.total(_battle.awards) > 0:
		_battle.sounds.play("rubies_total")


func _show_rows(count: int) -> void:
	_shown = count
	_shown_at = _battle.real_clock
	for i: int in _rows.size():
		_rows[i].visible = i < count
	var landed: int = Progress.total(_battle.awards.slice(0, count))
	_total.text = "+%d" % landed
	var save: SaveGame = _battle.save
	_owned.text = str(save.tree.available(_battle.simulation.state.content) - Progress.total(_battle.awards) + landed)


func _show_band(won: bool) -> void:
	var s: SimState = _battle.simulation.state
	UiKit.clear(_band)
	_rows.clear()
	UiKit.panel(_band, Rect2(-_battle.layout.left, 0.0, _battle.layout.size.x, BAND_HEIGHT + ROW_STEP * _battle.awards.size()), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	var title: Label = UiKit.title(_band, Vector2(BattleLayout.WIDTH / 2.0, 9), tr("ui.victory" if won else "ui.defeat"), UiKit.CENTER)
	title.add_theme_font_size_override("font_size", 2 * UiKit.FONT_SIZE)
	title.modulate = Palette.GOLD if won else Color.WHITE
	# One flame for each step of difficulty, then the level.
	var place: String = tr("level.%s.name" % s.level_id)
	var flames: float = 12.0 * (Difficulty.ALL.find(s.difficulty) + 1)
	var x: float = floorf((BattleLayout.WIDTH - flames - 6.0 - UiKit.text_width(place)) / 2.0)
	Icon.create(_band, Vector2(x + floorf(flames / 2.0), 37), "level_" + s.difficulty, "idle")
	UiKit.line(_band, Vector2(x + flames + 6.0, 33), place)
	for i: int in _battle.awards.size():
		_add_row(_battle.awards[i], ROWS_Y + ROW_STEP * i)


## What there is, how much of it makes a ruby, and the rubies. A reason that gives nothing
## stays, but off.
func _add_row(award: Dictionary, y: float) -> void:
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(row)
	_rows.append(row)
	var reason: String = award["reason"]
	var icons: Array[Icon] = [Icon.create(row, Vector2(34 if UiKit.is_large else 48, y + 3.0), REASONS[reason]), Icon.create(row, Vector2(224, y + 4.0), "ruby")]
	var texts: Array[Label] = [UiKit.title(row, Vector2(SHARE_X, y), "+%d" % award["rubies"], UiKit.RIGHT)]
	var amount := Vector2(48 if UiKit.is_large else 62, y)
	# The capitals of the large font are two pixels taller.
	var raised := Vector2(0.0, 2.0 if UiKit.is_large else 0.0)
	if reason == Progress.WON:
		texts.append(UiKit.line(row, amount - raised, tr("ui.first_victory")))
		UiKit.set_words(texts[-1])
	else:
		texts.append(UiKit.title(row, amount, "%d/%d" % [award["count"], award["of"]] if award["of"] > 0 else str(award["count"])))
		var share: Dictionary = _battle.simulation.state.content.rules["rubies"]["shares"][reason]
		var said: String = tr("ui.one_every" if share["at_most"] == 0 else "ui.one_every_at_most").format({"count": share["one_every"], "most": share["at_most"]})
		var rule: Label = UiKit.line(row, Vector2(LARGE_RULE_X if UiKit.is_large else RULE_X, y) - raised, said)
		UiKit.set_words(rule)
		rule.modulate = Palette.STONE_LIGHT
		if award["rubies"] == 0:
			rule.modulate = Palette.STONE
	if award["rubies"] == 0:
		for icon: Icon in icons:
			UiKit.dim(icon, true)
		for text: Label in texts:
			text.modulate = Palette.STONE


## Rubies to spend, instead of the band of the match.
func _show_owned() -> void:
	UiKit.clear(_top)
	var above: float = _top.position.y
	UiKit.panel(_top, Rect2(-_battle.layout.left, -above, _battle.layout.size.x, above + BattleLayout.BAND - UiKit.PLANE_MARGIN), Palette.INK_SOFT, UiKit.PLANE_MARGIN)
	_owned = UiKit.title(_top, Vector2(246, 6), "", UiKit.RIGHT)
	Icon.create(_top, Vector2(255, 10), "ruby")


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
