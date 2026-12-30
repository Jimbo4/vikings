extends TestCase


## U-06, measured on the frames of the worst scene: many towers with every rune.
func test_never_more_than_three_flashes_per_second() -> void:
	var lab: Simulation = Laboratory.create(content_with(), 1)
	for x: int in range(1, 8):
		Laboratory.add_tower(lab, "catapult", Vector2i(x, 6), ["isa", "thurisaz", "hagalaz"], 3)
		Laboratory.add_tower(lab, "spearman", Vector2i(x, 7), ["isa", "thurisaz", "berkano"], 3)
	for i: int in 60:
		@warning_ignore("integer_division")
		Laboratory.add_enemy(lab, "shield_ship", Vector2(1.0 + 0.7 * (i % 10), 3.0 + 0.3 * (i / 10)), {"speed": 0.0, "hp": 200.0 + 60.0 * i})
	var feel := ImpactFeel.new()
	var veils: Array[int] = []
	var lit: Array[int] = []
	var was_veiled := false
	var was_lit := false
	# In front of the towers, and it never falls.
	var watched: Enemy = Laboratory.add_enemy(lab, "shield_ship", Vector2(4.5, 5.2), {"speed": 0.0, "hp": 1.0e6})
	# Double speed: 40 steps per second, 60 frames per second.
	for frame: int in 1200:
		feel.advance(frame / 60.0)
		if frame % 3 != 0:
			lab.step()
		for event: Dictionary in lab.take_events():
			feel.show_event(event, lab)
		if feel.veil() > 0.0 and not was_veiled:
			veils.append(frame)
		if feel.is_lit(watched.id) and not was_lit:
			lit.append(frame)
		was_veiled = feel.veil() > 0.0
		was_lit = feel.is_lit(watched.id)
	for flashes: Array[int] in [veils, lit]:
		check(flashes.size() > 5, "%d flashes, too few to measure" % flashes.size())
		for i: int in flashes.size() - 3:
			check(flashes[i + 3] - flashes[i] >= 60, "four flashes in %d frames" % (flashes[i + 3] - flashes[i]))


func test_shakes_are_short_whole_pixels_and_can_be_switched_off() -> void:
	var feel := ImpactFeel.new()
	feel.advance(1.0)
	feel.shake(9.0)
	var moved := false
	for i: int in 30:
		feel.advance(1.0 + i / 60.0)
		moved = moved or feel.offset() != Vector2.ZERO
		check(feel.offset() == feel.offset().round() and feel.offset().length() <= 3.0, "offset %s" % feel.offset())
	check(moved and feel.offset() == Vector2.ZERO, "it shakes, then it stops")
	feel.enabled = false
	feel.shake(2.0)
	feel.flash()
	feel.hold(1.0)
	check(feel.offset() == Vector2.ZERO and feel.veil() == 0.0 and not feel.is_holding(), "switched off")


func test_numbers_show_only_the_strongest_hits() -> void:
	var numbers := DamageNumbers.new()
	for i: int in 40:
		numbers.add({"enemy": i, "pos": Vector2.ZERO, "amount": float(i), "source": "shot", "generation": 1}, 0.0)
	numbers.add({"enemy": 39, "pos": Vector2.ZERO, "amount": 61.0, "source": "shard", "generation": 2}, 0.05)
	numbers.add({"enemy": 50, "pos": Vector2.ZERO, "amount": 900.0, "source": "burning", "generation": 0}, 0.05)
	var shown: Array[Dictionary] = numbers.shown(0.1)
	equal(shown.size(), DamageNumbers.LIMIT, "numbers together")
	equal(shown[0]["amount"], 100.0, "close hits add up, damage over time stays out")
	equal(numbers.shown(2.0).size(), 0, "they disappear")
