class_name Arrivals
extends RefCounted
## What the player sees when an enemy reaches the shore (D-034): it stays there while
## the vikings jump on it, one right after the other; when the last one lands it blows
## up; only then the beam of Valhalla takes them. The simulation removed everybody at
## once, so nothing here changes a match. Times follow the clock of the battle: its
## speed and its pauses.

const LEAP_GAP := 0.25
const JUMP_SECONDS := 0.9
const BEAM_DELAY := 0.25
const BEAM_SECONDS := 0.66
## Vikings on the same enemy stand this far apart, in canvas units.
const APART := 10.0

## Moments that come one after the other: see `advance`.
const LEAP := "leap"
const IMPACT := "impact"
const BEAM := "beam"

## {event, enemies, start, impact, moments: [{moment, at, event}]}
var _items: Array[Dictionary] = []


## `event` is "enemy_leaked", `pieces` the enemy as it was, whole.
func add(event: Dictionary, pieces: Array[Enemy], clock: float) -> void:
	var count: int = event["vikings"].size()
	var impact: float = clock + maxf(count - 1, 0.0) * LEAP_GAP + JUMP_SECONDS
	var moments: Array[Dictionary] = []
	for i: int in count:
		moments.append({"moment": LEAP, "at": clock + i * LEAP_GAP, "event": event})
	moments.append({"moment": IMPACT, "at": impact, "event": event, "enemies": pieces})
	moments.append({"moment": BEAM, "at": impact + BEAM_DELAY, "event": event})
	_items.append({"event": event, "enemies": pieces, "start": clock, "impact": impact, "moments": moments})


## Moments reached since the last call, in order.
func advance(clock: float) -> Array[Dictionary]:
	var reached: Array[Dictionary] = []
	for item: Dictionary in _items:
		while not item["moments"].is_empty() and item["moments"][0]["at"] <= clock:
			reached.append(item["moments"].pop_front())
	_items = _items.filter(func(item: Dictionary) -> bool: return clock < item["impact"] + BEAM_DELAY + BEAM_SECONDS)
	return reached


## True until the last explosion.
func is_before_impact() -> bool:
	return _items.any(func(item: Dictionary) -> bool:
		return item["moments"].any(func(next: Dictionary) -> bool: return next["moment"] == IMPACT))


## True until the last beam is over.
func is_going_on() -> bool:
	return not _items.is_empty()


## Enemies that are gone for the simulation and still in sight.
func enemies(clock: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for item: Dictionary in _items:
		if clock < item["impact"]:
			result.append_array(item["enemies"])
	return result


## Vikings on their way: {id, to, aside, progress, beam}. `progress` goes from 0, still
## on the shore, to 1, standing on the enemy; `beam` is negative until it comes.
func vikings(clock: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in _items:
		var leaving: Array = item["event"]["vikings"]
		for i: int in leaving.size():
			result.append({
				"id": leaving[i],
				"to": item["event"]["pos"],
				"aside": (i - (leaving.size() - 1) / 2.0) * APART,
				"progress": clampf((clock - item["start"] - i * LEAP_GAP) / JUMP_SECONDS, 0.0, 1.0),
				"beam": clock - item["impact"] - BEAM_DELAY,
			})
	return result
