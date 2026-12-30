class_name Projectile
extends RefCounted
## A shot in flight. With a `target` it always reaches it, unless the target dies
## first; without one it lands on `destination`.

var id: int
## Tower type, or "shard": tells the view what to draw.
var kind: String
var profile: ShotProfile
var chain: HitChain
var generation: int
var damage: float
var area: float
## Position in the fan, 0 for the central shot: -1, 1, -2, 2...
var fan: int
## Distance from the target where a shot of a fan lands.
var aside: Vector2
var guided: bool
## Direction of a shot that pierces, zero for the others.
var way: Vector2
## Shards without an enemy to strike.
var stray: bool

var pos: Vector2
var origin: Vector2
var destination: Vector2
var target: Enemy
## Tiles per tick, guided shots only.
var speed: float
var ticks_left: int
var ticks_total: int
## Ids of who a piercing shot has already met, and how many it has struck.
var passed: Array[int] = []
var strikes: int
