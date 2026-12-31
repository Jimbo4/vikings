extends TestCase
## Ragnarok (D-058): a long charge, then a ring that strikes everybody.

const CELL := Vector2i(4, 9)
const STILL: Dictionary = {"speed": 0.0, "hp": 10000.0}
const FAR := Vector2(0.5, 0.5)
## 18.75 seconds of the match are 25 of a clock.
const FULL := 375


func _lab(runes: Array = []) -> Array:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	return [lab, Laboratory.add_tower(lab, "ragnarok", CELL, runes)]


func test_it_charges_only_with_enemies_in_sight() -> void:
	var scene: Array = _lab()
	var lab: Simulation = scene[0]
	lab.step(200)
	equal(scene[1].charge, 0.0, "nobody there")
	var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, -2.0), STILL)
	lab.step(50)
	equal(scene[1].charge, 0.0, "still out of sight")
	enemy.pos = FAR
	lab.step(FULL - 2)
	var events: Array[Dictionary] = lab.take_events()
	equal(count_events(events, "shot_fired"), 0, "a little more")
	equal(events.filter(func(event: Dictionary) -> bool: return event["type"] == "charge_step").map(func(event: Dictionary) -> int: return event["step"]), [1, 2, 3, 4], "four steps")
	lab.step(3)
	equal(count_events(lab.take_events(), "shot_fired"), 1, "then it goes")
	check(scene[1].charge < 0.01, "and starts again")
	equal(RealTime.of(lab.state.content, "cooldown", scene[1].profile.cooldown_ticks / SimState.TICK_RATE), 25.0, "seconds of a clock")


func test_a_pause_keeps_the_charge_and_who_is_off_does_not_charge() -> void:
	var scene: Array = _lab()
	var lab: Simulation = scene[0]
	var enemy: Enemy = Laboratory.add_enemy(lab, "skiff", FAR, STILL)
	lab.step(100)
	var before: float = scene[1].charge
	scene[1].disabled_ticks = 50
	lab.step(50)
	check(scene[1].charge < before + 0.01, "off")
	enemy.pos.y = -2.0
	lab.step(50)
	check(scene[1].charge >= before and scene[1].charge < before + 0.01, "kept for the next ones")


func test_the_ring_strikes_everybody_once_the_closest_first() -> void:
	var scene: Array = _lab()
	var lab: Simulation = scene[0]
	var near: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, 7.5), STILL)
	var under: Enemy = Laboratory.add_enemy(lab, "eel", Vector2(2.5, 4.5), STILL)
	under.under = true
	under.dive_down = 0
	var flying: Enemy = Laboratory.add_enemy(lab, "hel_raven", FAR, STILL)
	var hidden: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(4.5, -1.5), STILL)
	scene[1].charge = 0.999
	lab.step(5)
	check(near.hp < 10000.0 and flying.hp == 10000.0, "it takes its time")
	lab.step(20)
	var damage: float = lab.state.content.towers["ragnarok"]["grades"][0]["damage"]
	equal([near, under, flying, hidden].map(func(enemy: Enemy) -> float: return 10000.0 - enemy.hp), [damage, damage, damage, 0.0], "every altitude, once, only who is in sight")
	equal(lab.state.projectiles.size(), 0, "it is over")


func test_ansuz_shortens_the_charge_and_runes_work_on_the_wave() -> void:
	var plain: ShotProfile = _lab()[1].profile
	var one: ShotProfile = _lab(["ansuz"])[1].profile
	var two: ShotProfile = _lab(["ansuz", "ansuz"])[1].profile
	check(two.cooldown_ticks < one.cooldown_ticks and one.cooldown_ticks < plain.cooldown_ticks, "shorter")
	equal(one.attack_range, INF, "there is nothing farther")
	var scene: Array = _lab(["isa", "laguz", "berkano"])
	var enemies: Array[Enemy] = []
	for x: float in [0.5, 4.5, 8.5]:
		enemies.append(Laboratory.add_enemy(scene[0], "shield_ship", Vector2(x, 3.5), {"speed": 0.01, "hp": 10000.0}))
	scene[1].charge = 0.999
	scene[0].step(30)
	check(enemies.all(func(enemy: Enemy) -> bool: return enemy.has_status("wet") or enemy.has_status("chilled") or enemy.has_status("frozen")), "on everybody")
	equal(count_events(scene[0].take_events(), "shot_fired"), 1, "three rings are one shot")


## U-06: one slow white, then only the ring; faint for who has switched it off.
func test_never_two_whites_close_together() -> void:
	var scene: Array = _lab()
	var event: Dictionary = {"type": "shot_fired", "tower": scene[1].id}
	var feel := ImpactFeel.new()
	var starts: Array[float] = []
	var highest: float = 0.0
	var steepest: float = 0.0
	var before: float = 0.0
	for frame: int in 60 * 30:
		feel.advance(100.0 + frame / 60.0)
		if frame % 60 == 0:
			feel.show_event(event, scene[0])
		if feel.white() > 0.0 and before == 0.0:
			starts.append(frame / 60.0)
		highest = maxf(highest, feel.white())
		steepest = maxf(steepest, absf(feel.white() - before))
		before = feel.white()
	equal(starts.size(), 3, "in half a minute")
	check(starts[1] - starts[0] >= 12.0, "ten seconds from the end of one to the next")
	check(highest > 0.98 and steepest < 0.03, "full, and slow: %.2f %.3f" % [highest, steepest])
	feel = ImpactFeel.new()
	feel.enabled = false
	feel.advance(100.0)
	feel.show_event(event, scene[0])
	feel.advance(100.0 + ImpactFeel.WHITE_RISE)
	check(is_equal_approx(feel.white(), 0.2), "faint")


func test_each_step_sounds_higher() -> void:
	var scene: Array = _lab()
	var event: Dictionary = {"type": "charge_step", "tower": scene[1].id, "step": 1}
	equal([EventSounds.id_for(event, scene[0]), EventSounds.pitch_for(event)], ["ragnarok_step", 1.0], "first")
	check(EventSounds.pitch_for(event.merged({"step": 4}, true)) > 1.3, "last")
