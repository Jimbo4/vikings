class_name Bot
extends RefCounted
## Base class for automatic players. Extend it and pass the script to play.gd.

## Set by the runner before the match, from --bot-args.
var arguments: Dictionary = {}
## Private randomness: the simulation keeps its own.
var rng := RandomNumberGenerator.new()


## Called once, before the first tick.
func start(_simulation: Simulation) -> void:
	pass


## Called every half second of play. Make moves with simulation.apply().
func act(_simulation: Simulation) -> void:
	pass
