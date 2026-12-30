class_name Screen
extends Control
## A page that covers the battle: title, levels, tree. The battle waits behind it.


## Places everything again when the canvas changes shape.
func arrange(_layout: BattleLayout) -> void:
	pass


## `now` is real time in seconds.
func advance(_now: float) -> void:
	pass
