extends TestCase
## G-05 and G-08 on single runes and pairs, in every scene of rune_measure.gd. Larger sets take
## longer: run rune_lab.gd.

const RuneMeasure := preload("res://tests/qa/rune_measure.gd")


func test_single_runes_and_pairs_follow_the_sum_rule() -> void:
	var content: Content = content_with()
	var measure := RuneMeasure.new(content)
	measure.run(2)
	# Per tower: no rune, each rune, and each pair including two equal ones.
	var runes: int = content.runes.size()
	var expected: int = RuneMeasure.attackers(content).size() * (runes + 1) * (runes + 2) / 2
	check(expected > 0, "nothing to measure")
	equal(measure.results.size(), expected, "sets measured")
	for problem: String in measure.problems():
		check(false, problem)
