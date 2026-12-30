class_name FieldView
extends SubViewportContainer
## The world: water, land, towers and enemies, drawn at one pixel per unit of the field
## and enlarged without blur: see BattleLayout.FIELD_SCALE. What is there to be read and
## the vikings on the shore stand in front of it, at the scale of the interface.

var terrain := TerrainView.new()
var ice := IceView.new()
var planning := PlanningView.new()
var actors := ActorsView.new()
var shore := ShoreView.new()

var _viewport := SubViewport.new()


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.gui_disable_input = true
	_viewport.disable_3d = true
	add_child(_viewport)
	for view: Node2D in [terrain, ice, planning, actors]:
		_viewport.add_child(view)
	scale = Vector2.ONE * BattleLayout.FIELD_SCALE
	shore.scale = Vector2.ONE / BattleLayout.FIELD_SCALE
	add_child(actors.signs)
	add_child(shore)


func show_match(simulation: Simulation) -> void:
	actors.show_match(simulation)
	shore.show_match(simulation)
	ice.show_match(simulation)
	planning.simulation = simulation
	terrain.world = simulation.state.level["world"]
	terrain.has_slabs = simulation.state.level["raft_waves"] > 0
	terrain.show_level(simulation.state.grid, simulation.state.level["map"])


func arrange(layout: BattleLayout) -> void:
	var field: BattleLayout = layout.for_field()
	size = field.size
	for view: Node2D in [terrain, ice, planning, actors]:
		view.set("layout", field)
	shore.layout = layout


## `clock` stops with the game, `real_clock` never does. `blend` is the progress
## between the last two simulation steps.
func advance(clock: float, real_clock: float, blend: float) -> void:
	_viewport.canvas_transform = Transform2D(0.0, actors.feel.offset())
	for view: Node2D in [actors.signs, shore]:
		view.position = actors.feel.offset()
	terrain.advance(real_clock)
	ice.advance(clock)
	planning.advance(real_clock)
	actors.signs.real_clock = real_clock
	actors.advance(clock, blend)
	shore.advance(clock)
