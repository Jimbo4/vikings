class_name FieldView
extends Control
## The world, from the back to the front: water and land, the beach, towers and enemies,
## what is there to be read, and the vikings on the shore. Land and actors are drawn at
## the pixels of the field and enlarged: see BattleLayout.FIELD_SCALE. The rest keeps the
## scale of the interface.

var terrain := TerrainView.new()
var ice := IceView.new()
var planning := PlanningView.new()
var actors := ActorsView.new()
var air := AirView.new()
var shore := ShoreView.new()

## Drawn again only when something there changes: the sea moves a few times per second.
var _ground := PixelLayer.new([terrain, ice], true)
var _life := PixelLayer.new([planning, actors, planning.over, air], false)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE * BattleLayout.FIELD_SCALE
	shore.scale = Vector2.ONE / BattleLayout.FIELD_SCALE
	shore.beach.scale = shore.scale
	for part: Node2D in [_ground, shore.beach, _life, actors.signs, shore]:
		add_child(part)


func show_match(simulation: Simulation) -> void:
	var level: Dictionary = simulation.state.level
	actors.show_match(simulation)
	shore.show_match(simulation)
	ice.show_match(simulation)
	planning.simulation = simulation
	terrain.world = level["world"]
	terrain.bank_phase = level["bank_phase"]
	terrain.has_slabs = level["raft_waves"] > 0
	terrain.show_level(simulation.state.grid, level["map"])
	air.show_level(level["world"], terrain.mountains)


func arrange(layout: BattleLayout) -> void:
	var field: BattleLayout = layout.for_field()
	for view: Node2D in [terrain, ice, planning, actors, air]:
		view.set("layout", field)
	for layer: PixelLayer in [_ground, _life]:
		layer.arrange(field.size)
	shore.layout = layout


## `clock` stops with the game, `real_clock` never does. `blend` is the progress
## between the last two simulation steps.
func advance(clock: float, real_clock: float, blend: float) -> void:
	for part: Node2D in [_ground, shore.beach, _life, actors.signs, shore]:
		part.position = actors.feel.offset()
	terrain.show_gnawed(SimActs.gnawed(actors.motion.simulation.state) if actors.motion.simulation != null else ({} as Dictionary[int, float]))
	terrain.advance(real_clock)
	ice.advance(clock)
	planning.advance(real_clock)
	air.advance(real_clock)
	actors.signs.real_clock = real_clock
	actors.advance(clock, blend)
	shore.advance(clock, real_clock)
