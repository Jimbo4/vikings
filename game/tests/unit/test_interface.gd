extends TestCase
## Texts, bubbles and shots of the new interface (D-021).

const LANGUAGES: Array[String] = ["en", "it"]


func _texts(prefix: String, suffix: String, language: String, path: String = "res://locale/strings.csv") -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	var file := FileAccess.open(path, FileAccess.READ)
	var column: int = file.get_csv_line().find(language)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > column and row[0].begins_with(prefix) and row[0].ends_with(suffix):
			found[row[0]] = row[column].c_unescape()
	return found


func test_fonts_have_every_letter() -> void:
	var blanks := RegEx.create_from_string("\\{\\w+\\}")
	for language: String in LANGUAGES:
		var texts: Dictionary[String, String] = _texts("", "", language)
		check(texts.size() > 50, "texts found")
		texts.merge(_texts("", "", language, "res://locale/vikings.csv"))
		for key: String in texts:
			for letter: String in blanks.sub(texts[key].replace("\n", ""), "", true):
				check(UiKit.SKALD.has_char(letter.unicode_at(0)), "skald has no %s (%s)" % [letter, key])
			if key.ends_with(".name") or key in ["ui.choose_rune", "ui.replace", "ui.victory", "ui.defeat", "ui.continue"]:
				for letter: String in texts[key].to_upper():
					check(UiKit.SAGA.has_char(letter.unicode_at(0)), "saga has no %s (%s)" % [letter, key])


func test_texts_fit_their_space() -> void:
	for language: String in LANGUAGES:
		for prefix: String in ["tower.", "error."]:
			var texts: Dictionary[String, String] = _texts(prefix, ".desc" if prefix == "tower." else "", language)
			for key: String in texts:
				if key.ends_with(".desc") or prefix == "error.":
					var lines: int = UiKit.line_count(texts[key], Notice.WIDEST)
					check(lines <= 3, "%s %s: %d lines" % [language, key, lines])
		var descriptions: Dictionary[String, String] = _texts("bindrune.", ".desc", language)
		for key: String in descriptions:
			check(UiKit.line_count(descriptions[key], 250.0) <= 3, "%s %s" % [language, key])
		var names: Dictionary[String, String] = _texts("tower.", ".name", language)
		for key: String in names:
			check(UiKit.text_width(names[key].to_upper(), UiKit.SAGA) <= 170.0, "%s %s is too wide" % [language, key])


## G-21: ten lines for each kind, each said once before the first comes back.
func test_vikings_say_all_their_lines() -> void:
	var lines := VikingLines.new()
	for viking: String in Content.load_default().vikings:
		for kind: String in [VikingLines.TAP, VikingLines.FAREWELL]:
			var said: Array[String] = []
			for i: int in 10:
				said.append(lines.next(viking, kind))
				check(tr(said[-1]) != said[-1] and said.count(said[-1]) == 1, "%s, line %d" % [said[-1], i])
			var again: String = lines.next(viking, kind)
			check(said.has(again) and again != said[-1], "then again, but never twice in a row")


func test_bubbles_wait_for_their_turn_below_the_band() -> void:
	var shouts := Shouts.new()
	var bounds := Rect2(2, 22, 266, 340)
	for i: int in 3:
		shouts.say_farewell("viking_01", "Next stop: Valhalla! Number %d" % i, Vector2(200, 10), bounds)
	var seen: Array[Rect2] = []
	for i: int in 200:
		shouts.advance(i * 0.05)
		var bubbles: Array = shouts.get_children().filter(func(child: Node) -> bool: return not child.is_queued_for_deletion())
		check(bubbles.size() <= 1, "%d bubbles together" % bubbles.size())
		for bubble: Panel in bubbles:
			if not seen.has(bubble.get_rect()):
				seen.append(bubble.get_rect())
			check(bounds.encloses(bubble.get_rect()), "bubble %s outside" % bubble.get_rect())
	equal(shouts._waiting.size(), 0, "everybody spoke")
	check(not seen.is_empty() and shouts._bubble == null, "the last bubble ends")
	shouts.free()


## Three shots at 0 and 22 degrees on each side, as far from the tower (D-021).
func test_volley_starts_open_and_symmetric() -> void:
	for type: String in ["spearman", "catapult", "brazier"]:
		var lab: Simulation = Laboratory.create(content_with(), 1)
		Laboratory.add_tower(lab, type, Vector2i(4, 6), ["berkano"])
		var target: Enemy = Laboratory.add_enemy(lab, "skiff", Vector2(5.6, 4.9), {"speed": 0.0, "hp": 1000.0})
		while lab.state.projectiles.is_empty():
			lab.step()
		var view := ActorsView.new()
		view.layout = BattleLayout.new(Vector2(270, 585), Vector2i(9, 12))
		var tower: Vector2 = view.layout.to_canvas(Vector2(4.5, 6.5))
		var way: Vector2 = view.layout.to_canvas(target.pos) - tower
		var angles: Array[int] = []
		for shot: Projectile in lab.state.projectiles:
			var spread: float = 0.0 if shot.guided else shot.profile.volley_spread
			var start: Vector2 = view._shots.fan_path(shot, 0.0, spread)[0] - tower
			angles.append(roundi(rad_to_deg(way.angle_to(start))))
			check(start.length() >= ShotPainter.FAN_START * 0.8, "%s: %.1f px from the tower" % [type, start.length()])
			check(view._shots.fan_path(shot, 1.0, spread)[0].distance_to(view.layout.to_canvas(shot.destination)) < 0.1, "it arrives")
		angles.sort()
		equal(angles, [-22, 0, 22] as Array[int], type)
		view.free()


## A tower may have just been unlocked when an entry opens: both are read.
func test_a_notice_can_wait_for_the_one_before() -> void:
	var notice := Notice.new()
	notice.arrange(BattleLayout.new(Vector2(270.0, 480.0), Vector2i(11, 15)))
	notice.say("first", 0.0)
	notice.say_after("second", 0.5)
	notice.advance(1.0)
	equal(notice.text, "first", "still there")
	notice.advance(Notice.SECONDS + 0.1)
	check(notice.text == "second" and notice.visible, "then the other")
	notice.advance(Notice.SECONDS * 2.0 + 0.2)
	check(not notice.visible, "and nothing more")
	notice.free()
