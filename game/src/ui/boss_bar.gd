class_name BossBar
extends Control
## The health of a boss, high over the fjord for as long as it is there: a notch for each
## viking that it would take along (D-054). The last notch on the right goes first, and
## its viking is free. Layout from art/scenes/boss_2.toml and boss_5.toml.

const HEIGHT := 35.0
## Below the notch of the phone.
const TOP := 3.0
const MARGIN := 6.0
## Below the top of the plate: name, sign and notches.
const NAME_Y := 5.0
const SIGN := Vector2(-2, 10)
const NOTCH_Y := 17.0
const NOTCH_HEIGHT := 13.0
## All the notches together are about as wide, however many they are.
const NOTCHES_WIDTH := 140.0
## Between the end of a notch and the next one: there is its viking.
const STEP := 15.0
const VIKING := Vector2(5, 6)
const LAST_VIKING_WIDTH := 12.0
const FILL_INSET := 3.0
const LEAST_FILL := 4.0
## A boss that has been sunk leaves the time to see its last notch break.
const FAREWELL_SECONDS := 1.4

## The boss on screen, null for none.
var boss: Enemy

var _battle: Battle
var _name: Label
var _now: float = 0.0
## Last time the boss was on the field.
var _seen_at: float = 0.0
## Notch -> when it broke.
var _broken: Dictionary[int, float] = {}
var _plate: StyleBox = UiKit.plane(Palette.INK_SOFT)
var _whole: StyleBox = UiKit.nine_patch("boss_notch")
var _stumps: StyleBox = UiKit.nine_patch("boss_notch_broken")
var _fill: StyleBox = UiKit.nine_patch("boss_fill")


func setup(battle: Battle) -> void:
	_battle = battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = UiKit.title(self, Vector2.ZERO, "", UiKit.CENTER)
	hide()


func arrange(layout: BattleLayout) -> void:
	position = Vector2(layout.left + BattleLayout.WIDTH / 2.0, layout.safe_top + TOP)
	queue_redraw()


## `now` is real time in seconds.
func advance(now: float) -> void:
	_now = now
	var present: Enemy = _find()
	if present != null:
		if present != boss:
			_meet(present)
		_seen_at = now
	elif boss != null and (boss.hp > 0.0 or now - _seen_at >= FAREWELL_SECONDS):
		boss = null
	visible = boss != null
	if boss == null:
		return
	for i: int in range(boss.vikings, boss.notches):
		if not _broken.has(i):
			_broken[i] = now
	queue_redraw()


## Also while the vikings are jumping on it.
func _find() -> Enemy:
	for enemy: Enemy in _battle.simulation.state.enemies + _battle.voices.arrivals.enemies(_battle.clock()):
		if enemy.notches > 0:
			return enemy
	return null


## Notches that broke before, in a match opened again, have nothing to show.
func _meet(enemy: Enemy) -> void:
	boss = enemy
	_name.text = UiKit.enemy_name(boss.type, true)
	UiKit.place(_name, Rect2(-BattleLayout.WIDTH / 2.0, NAME_Y - UiKit.ABOVE_CAPITALS, BattleLayout.WIDTH, UiKit.FONT_SIZE))
	_broken.clear()
	for i: int in range(boss.vikings, boss.notches):
		_broken[i] = -INF


func _notch(i: int) -> Rect2:
	var width: float = NOTCHES_WIDTH / boss.notches
	return Rect2(floorf(-_content_width() / 2.0) + i * (width + STEP), NOTCH_Y, width, NOTCH_HEIGHT)


func _content_width() -> float:
	return NOTCHES_WIDTH + (boss.notches - 1) * STEP + LAST_VIKING_WIDTH


func _draw() -> void:
	if boss == null:
		return
	var width: float = _content_width() + 2.0 * MARGIN
	var left: float = floorf(-_content_width() / 2.0) - MARGIN
	draw_style_box(_plate, Rect2(left, 0.0, width, HEIGHT))
	SpriteSheet.find("ui/boss").draw(self, 0, Vector2(left, 0.0) + SIGN)
	for i: int in boss.notches:
		_draw_notch(i)
	# Splinters fly over the notches beside.
	var splinters: SpriteSheet = SpriteSheet.find("effects/notch_break")
	for i: int in _broken:
		if _now - _broken[i] < splinters.duration("play"):
			splinters.draw(self, splinters.frame_at("play", _now - _broken[i]), _notch(i).position + Vector2(_notch(i).size.x / 2.0, 6.0))


func _draw_notch(i: int) -> void:
	var place: Rect2 = _notch(i)
	var viking: SpriteSheet = SpriteSheet.find("ui/boss_viking")
	var frame: int = viking.frame_at("held", 0.0)
	if _broken.has(i):
		draw_style_box(_stumps, place)
		var age: float = _now - _broken[i]
		frame = viking.frame_at("saved", age) if age < viking.duration("saved") else viking.frame_at("free", _now)
	else:
		draw_style_box(_whole, place)
		var inside: Rect2 = place.grow(-FILL_INSET)
		var share: float = clampf(boss.hp / boss.max_hp * boss.notches - i, 0.0, 1.0)
		inside.size.x = maxf(roundf(inside.size.x * share), LEAST_FILL)
		draw_style_box(_fill, inside)
	viking.draw(self, frame, Vector2(place.end.x, place.position.y) + VIKING)
