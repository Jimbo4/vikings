class_name Projectile
extends RefCounted
## A shot in flight. Homing shots chase `target`; the others land on `destination`.

var id: int
## Tower id, "shard" or "meteor": tells the view what to draw.
var kind: String
var profile: ShotProfile
var damage: float
## 0 for the shot of a tower, +1 for every split.
var depth: int
var area: float
var homing: bool
## Harmless splinters only exist for the view.
var harmless: bool

var pos: Vector2
var origin: Vector2
var destination: Vector2
var target: Enemy
## Tiles per tick, homing only.
var speed: float
var ticks_left: int
var ticks_total: int
