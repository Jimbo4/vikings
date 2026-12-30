class_name ImpactFeel
extends RefCounted
## Weight of the hits: shakes, flashes and very short stops. It only changes what
## is seen, never the simulation, and one switch turns it off. Times are real
## seconds, so double speed does not double the flashes.

## At most 3 flashes per second (U-06), with some margin.
const FLASH_GAP := 0.4
const FLASH_SECONDS := 0.12
const FLASH_ALPHA := 0.22
const LIT_SECONDS := 0.07
## The white of a nova: one slow wave, never two close together, faint when switched off.
const WHITE_RISE := 0.8
const WHITE_FADE := 1.2
const WHITE_GAP := 12.0
const WHITE_FAINT := 0.2
const SHAKE_SECONDS := 0.25
const SHAKE_MAX := 2.0
## The offset changes this many times per second.
const SHAKE_RATE := 30.0
const HOLD_GAP := 0.7
## An enemy with at least this health falls with a stop.
const BIG_HP := 90.0

var enabled := true

var _now: float = 0.0
var _shake: float = 0.0
var _shake_start: float = -INF
var _flash_start: float = -INF
var _white_start: float = -INF
var _hold_start: float = -INF
var _hold_end: float = -INF
## Enemy id -> when it lit up last.
var _lit: Dictionary[int, float] = {}
## Shakes to start later: {at, strength}.
var _later: Array[Dictionary] = []


func advance(now: float) -> void:
	_now = now
	for item: Dictionary in _later.filter(func(waiting: Dictionary) -> bool: return waiting["at"] <= now):
		_later.erase(item)
		shake(item["strength"])


func show_event(event: Dictionary, simulation: Simulation) -> void:
	var content: Content = simulation.state.content
	match event["type"]:
		"damage":
			if event["generation"] > 0:
				_light_up(event["enemy"])
		"impact":
			if event["hits"] > 0 and content.towers.has(event["kind"]) and content.towers[event["kind"]]["attack"]["heavy"]:
				shake(1.0)
		"shot_fired":
			for tower: Tower in simulation.state.towers:
				if tower.id == event["tower"] and tower.profile.nova:
					whiten()
					shake(SHAKE_MAX)
		"reaction":
			if event["reaction"] == "shatter":
				flash()
				shake(1.0)
				hold(0.04)
		"crashed":
			shake(SHAKE_MAX)
			hold(0.07)
		"blast":
			flash()
			shake(SHAKE_MAX)
		"frozen_burst", "flex":
			shake(1.0)
		"notch_broken":
			flash()
			shake(SHAKE_MAX)
			hold(0.07)
		"enemy_killed":
			if event["part"] in ["", Serpent.HEAD] and content.enemies[event["enemy_type"]]["hp"] >= BIG_HP:
				flash()
				shake(2.0)
				hold(0.07)


func shake(strength: float) -> void:
	if _now - _shake_start >= SHAKE_SECONDS or strength >= _shake:
		_shake = minf(strength, SHAKE_MAX)
		_shake_start = _now


func shake_later(strength: float, seconds: float) -> void:
	_later.append({"at": _now + seconds, "strength": strength})


func flash() -> void:
	if enabled and _now - _flash_start >= FLASH_GAP:
		_flash_start = _now


func whiten() -> void:
	if _now - _white_start >= WHITE_GAP:
		_white_start = _now


## Stops the battle for a moment.
func hold(seconds: float) -> void:
	if enabled and _now - _hold_start >= HOLD_GAP:
		_hold_start = _now
		_hold_end = _now + seconds


func is_holding() -> bool:
	return enabled and _now < _hold_end


## Whole pixels, to keep the pixel art sharp.
func offset() -> Vector2:
	var left: float = 1.0 - (_now - _shake_start) / SHAKE_SECONDS
	if not enabled or left <= 0.0:
		return Vector2.ZERO
	var step: int = floori(_now * SHAKE_RATE)
	return (Vector2.from_angle(hash(step) % 628 / 100.0) * _shake * sqrt(left)).round()


## Opacity of the white veil over the field.
func veil() -> float:
	return maxf(_flash(), _white())


func _white() -> float:
	var since: float = _now - _white_start
	var full: float = 1.0 if enabled else WHITE_FAINT
	return full * clampf(minf(since / WHITE_RISE, 1.0 - (since - WHITE_RISE) / WHITE_FADE), 0.0, 1.0)


func _flash() -> float:
	return FLASH_ALPHA * clampf(1.0 - (_now - _flash_start) / FLASH_SECONDS, 0.0, 1.0) if enabled else 0.0


func is_lit(enemy: int) -> bool:
	return enabled and _now - _lit.get(enemy, -INF) < LIT_SECONDS


func _light_up(enemy: int) -> void:
	if _now - _lit.get(enemy, -INF) >= FLASH_GAP:
		_lit[enemy] = _now
