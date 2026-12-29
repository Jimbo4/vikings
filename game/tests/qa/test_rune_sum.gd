extends TestCase
## G-05 and G-08 on single runes and pairs, in five scenes. Larger sets take
## longer: run rune_lab.gd.

const RuneMeasure := preload("res://tests/qa/rune_measure.gd")


func test_single_runes_and_pairs_follow_the_sum_rule() -> void:
	var measure := RuneMeasure.new(content_with())
	measure.run(2)
	equal(measure.results.size(), 63, "sets measured")
	for problem: String in measure.problems():
		check(false, problem)
