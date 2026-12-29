extends TestCase
## G-28: towers to conquer.

const CHANGES: Dictionary = {
	"levels.test.towers": ["lookout", "brazier", "eagle_peak", "menhir"],
	"levels.test.rune_offers_after_waves": [],
	"levels.test.waves": [
		{"bonus": 2, "groups": [{"enemy": "skiff", "count": 2, "interval": 1.0}], "guardian": {"enemy": "smuggler", "unlocks": "catapult"}},
		{"bonus": 0, "groups": [{"enemy": "skiff", "count": 1, "interval": 1.0}]},
	],
}
const BUILD: Dictionary = {"type": "build", "tower": "catapult", "cell": [4, 2]}


func _simulation() -> Simulation:
	var simulation := Simulation.new(content_with(CHANGES), TEST_LEVEL, 1)
	simulation.state.gold = 100
	return simulation


func _step_until(simulation: Simulation, done: Callable) -> void:
	for i: int in 20 * 200:
		if done.call():
			return
		simulation.step()
	check(false, "it never happened")


func test_locked_tower_cannot_be_bought() -> void:
	var simulation: Simulation = _simulation()
	equal(simulation.apply(BUILD), "tower_locked", "build")
	equal(simulation.guardian_of("catapult"), {"enemy": "smuggler", "wave": 1}, "who brings it")
	equal(simulation.next_wave()[-1]["enemy"], "smuggler", "announced")
	check(simulation.legal_moves().all(func(move: Dictionary) -> bool: return move.get("tower") != "catapult" or move["type"] != "build"), "legal moves")


func test_guardian_comes_last_and_alone_and_unlocks_when_beaten() -> void:
	var simulation: Simulation = _simulation()
	var s: SimState = simulation.state
	simulation.apply({"type": "start_wave"})
	_step_until(simulation, func() -> bool: return s.enemies.size() == 2)
	for enemy: Enemy in s.enemies:
		equal(enemy.type, "skiff", "first the others")
		enemy.max_hp = 1.0
		enemy.hp = 1.0
	for cell: Array in [[4, 2], [3, 2]]:
		simulation.apply({"type": "build", "tower": "lookout", "cell": cell})
	_step_until(simulation, func() -> bool: return s.enemies.any(func(enemy: Enemy) -> bool: return enemy.type == "smuggler"))
	equal(s.enemies.size(), 1, "alone")
	equal(count_events(simulation.take_events(), "wave_cleared"), 0, "the wave is not over")
	s.enemies[0].hp = 1.0
	_step_until(simulation, func() -> bool: return s.unlocked.has("catapult"))
	equal(s.vikings.size(), 10, "nobody left")
	equal(simulation.check({"type": "build", "tower": "catapult", "cell": [6, 3]}), "", "the tower can be built")
	equal(count_events(simulation.take_events(), "tower_unlocked"), 1, "events")
	simulation.step()
	equal(s.phase, SimState.PHASE_INTERMISSION, "then the wave is over")


func test_guardian_on_the_shore_costs_three_vikings_and_unlocks() -> void:
	var simulation: Simulation = _simulation()
	var s: SimState = simulation.state
	simulation.apply({"type": "start_wave"})
	_step_until(simulation, func() -> bool: return s.unlocked.has("catapult"))
	equal(s.vikings.size(), 10 - 2 - 3, "vikings left")
	equal(simulation.apply(BUILD), "", "build")


## Calling the next wave early must not lose the guardian.
func test_early_call_keeps_the_guardian() -> void:
	var simulation: Simulation = _simulation()
	simulation.apply({"type": "start_wave"})
	_step_until(simulation, func() -> bool: return simulation.apply({"type": "start_wave"}) == "")
	_step_until(simulation, simulation.is_over)
	check(simulation.is_won() and simulation.state.unlocked.has("catapult"), "won with the tower")
