class_name Bolt
extends RefCounted
## Lightning on its way from one enemy to the next: see SimLightning.

## The last enemy struck, maybe already dead, and whether it was frozen before that.
var last: Enemy
var was_frozen: bool
## Only enemies at this altitude: a layer bit.
var layer: int
## Everybody struck so far, the target of the shot too.
var struck: Array[Enemy] = []
var damage: float
var jumps_left: int
## Ticks before the next jump.
var wait: int
## The water has already given its extra jump.
var is_wet := false
var generation: int
var profile: ShotProfile
var chain: HitChain
