class_name Eagle
extends RefCounted
## An eagle of a peak. While it dives it is a shot like any other, so every rune
## works on it; here is what it does before and after.

var id: int
var pos: Vector2
## 1 while circling, 0 on the prey. Only for the view.
var altitude: float = 1.0
## The dive in progress, or null.
var dive: Projectile
var returning := false


func is_ready() -> bool:
	return dive == null and not returning


func is_at_rest() -> bool:
	return is_ready() and altitude == 1.0
