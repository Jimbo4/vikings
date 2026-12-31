class_name SimState
extends RefCounted
## Complete state of a match. Plain data: the rules live in the Sim* systems,
## which only use static functions. Nothing here depends on nodes or real time.

const TICK_RATE := 20

const PHASE_READY := "ready"
const PHASE_SPAWNING := "spawning"
const PHASE_CLEARING := "clearing"
const PHASE_INTERMISSION := "intermission"
const PHASE_WON := "won"
const PHASE_LOST := "lost"
## Laboratory: no waves, never ends.
const PHASE_LAB := "lab"

var content: Content
var level_id: String
var difficulty: String
## The level as it is played at that difficulty.
var level: Dictionary
var match_seed: int
var loadout := Loadout.new()
var boons := Boons.new()
var rng := RandomNumberGenerator.new()
var grid: SimGrid
var enemy_sizes: Array[int]

var tick: int = 0
var phase: String = PHASE_READY
var gold: int
## The part of it that comes from something sold. It is spent first, and never counts as
## saved: see Progress.
var resold: int = 0
var vikings: Array[String] = []

## Waves started so far; the next one has this index.
var waves_started: int = 0
## Pending spawns: {tick, enemy, wave, entry}, sorted by tick.
var spawn_queue: Array[Dictionary] = []
## Enemies still to spawn or alive, for each started wave.
var wave_enemies: Array[int] = []
## The wave of the rare visitor, -1 in a match without: see SimVisitor.
var visitor_wave: int = -1
## The visitor, once it has come.
var visitor: Enemy = null
## Last wave whose guardian has been called.
var guardian_wave: int = -1

var enemies: Array[Enemy] = []
## Born from others during this step: see SimElites.hatch.
var hatching: Array[Enemy] = []
var towers: Array[Tower] = []
var tower_at: Dictionary[Vector2i, Tower] = {}
## Leaps that will hurt who is around: {tick, pos, vikings}. See Boons.farewell.
var farewells: Array[Dictionary] = []
## Last howls that are about to be heard: {"tick", "enemy", "enemy_type", "pos"}.
var howls: Array[Dictionary] = []
## What the "undo" command takes back: {"tower": id}, {"drinker": id, "gold"} or {"raft": position, "cells",
## "hand", "rng", "gold"}, with what "resold" was. Empty when it is too late.
var last_placement: Dictionary = {}
var projectiles: Array[Projectile] = []
## Lightning still jumping.
var bolts: Array[Bolt] = []
var zones: Array[Zone] = []
## Cell index -> its zones, in the same order. Kept up to date by SimZones.
var zones_at: Dictionary[int, Array] = {}
## Slowdown of each cell by layer bit, refreshed when the zones change.
var zone_slow: Dictionary[int, PackedFloat32Array] = {}
var zones_changed := true

## Shapes on sale, by place: see SimBazaar.
var rafts: Array[String] = []
var rafts_bought: int = 0
## On sale in the last place: {"id", "rune"}, empty when there is none. See SimPotions.
var potion: Dictionary = {}
## Price paid for each raft, by its number.
var raft_costs: Array[int] = []
## Number of each slab of ice -> waves before it melts, or forms again: see SimIce.
var slabs: Dictionary[int, int] = {}
## Draws the shapes: combat never changes what is on sale.
var raft_rng := RandomNumberGenerator.new()
## The bag: runes held and not yet inscribed.
var runes: Array[String] = []
## Tower types of this match, locked ones included, and those that can be built.
var hand: Array[String] = []
var unlocked: Array[String] = []
## Runes waiting for a choice, oldest first: see SimRunes.fall.
var offers: Array[Array] = []
## Runes that can fall, and changes of the next one still available.
var rune_pool: Array[String] = []
var rerolls: int = 0
## Waves started when a rune last went back into the bag: one for each pause.
var rune_taken_at: int = -1
## The rune that comes with each wave, empty when no elite does.
var planned_runes: Array[String] = []
## The first match of a new player, which has to meet a fusion soon: see SimRunes.plan.
var tutorial := false
var known_bindrunes: Array[String] = []

var next_id: int = 1
var hits_this_tick: int = 0
var record_events := true
var events: Array[Dictionary] = []
var stats: SimStats


static func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds * TICK_RATE))


func new_id() -> int:
	next_id += 1
	return next_id - 1


func is_over() -> bool:
	return phase == PHASE_WON or phase == PHASE_LOST


func has_enemies() -> bool:
	return not enemies.is_empty() or not spawn_queue.is_empty()


func spend(cost: int) -> void:
	gold -= cost
	resold = maxi(resold - cost, 0)
	stats.gold_spent += cost


## Coins from something sold.
func take_back(refund: int) -> void:
	gold += refund
	resold += refund


func count_reaction(id: String, pos: Vector2) -> void:
	SimStats.add(stats.reactions, id, 1)
	emit("reaction", {"reaction": id, "pos": pos})


func emit(type: String, data: Dictionary = {}) -> void:
	if record_events:
		data["type"] = type
		data["tick"] = tick
		events.append(data)
