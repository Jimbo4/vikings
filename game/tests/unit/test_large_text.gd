extends TestCase
## U-05: larger sentences, for who wants them, that never leave their boxes.

const SIZES: Array[Vector2i] = [Vector2i(270, 480), Vector2i(270, 585), Vector2i(360, 480)]
const LANGUAGES: Array[String] = ["it", "en"]
## How far the card of a piece may go over the beach.
const HIGHEST := 34.0

var _screen: SubViewport
var _player: ScreenPlayer
var _battle: Battle


func _open(size: Vector2i, level: String = "fjord_01", is_large: bool = true) -> void:
	_screen = SubViewport.new()
	_screen.size = size
	(Engine.get_main_loop() as SceneTree).root.add_child(_screen)
	_player = ScreenPlayer.new(_screen, Content.load_default(), 1, level)
	_battle = _player.battle
	_battle.simulation.state.gold = 500
	if is_large:
		_battle.toggle_setting("large")
	_player.play(0.2)


func _close() -> void:
	_screen.free()
	UiKit.is_large = false
	TranslationServer.set_locale("it")


## Every text on screen is inside it, and every paragraph inside its own box.
func _check_texts(step: String, parent: Node = _battle) -> void:
	var edge := Rect2(Vector2.ZERO, _screen.size).grow(3.0)
	for label: Label in parent.find_children("*", "Label", true, false):
		if not label.is_visible_in_tree() or label.text == "":
			continue
		var font: Font = label.get_theme_font("font")
		var font_size: int = label.get_theme_font_size("font_size")
		var place: Rect2 = label.get_global_rect()
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var width: float = font.get_string_size(label.text, UiKit.LEFT, -1, font_size).x
			var left: float = place.position.x + (place.size.x - width) * {UiKit.LEFT: 0.0, UiKit.CENTER: 0.5, UiKit.RIGHT: 1.0}[label.horizontal_alignment]
			place = Rect2(left, place.position.y, width, font_size)
		else:
			equal(font_size, UiKit.row(), "%s: as large as the others, %s" % [step, label.text])
			var needed: float = UiKit.line_count(label.text, label.size.x - label.get_theme_stylebox("normal").get_minimum_size().x) * UiKit.row()
			check(label.size.y >= needed - 1.0, "%s: %.0f in %.0f, %s" % [step, needed, label.size.y, label.text])
		check(edge.encloses(place), "%s: %s out of the screen, %s" % [step, place, label.text])


func test_the_choice_in_the_pause() -> void:
	for size: Vector2i in SIZES:
		_open(size, "fjord_01", false)
		_battle.toggle_pause()
		_player.play(0.1)
		check(_player.has_text(tr("ui.large")), "it has a name")
		check(_player.tap_button("large_off") and UiKit.is_large and _battle.save.settings.is_on("large"), "%s: on" % size)
		_player.play(0.1)
		var panel: Rect2 = _battle._panels.pause.get_global_rect()
		check(Rect2(Vector2.ZERO, size).grow(UiKit.PLANE_MARGIN).encloses(panel), "%s: the pause fits, %s" % [size, panel])
		_check_texts("pause")
		check(_player.tap_button("large_on") and not UiKit.is_large, "and off")
		_close()


## Also the smallest text: it stays where it was.
func test_the_cards_of_the_shop() -> void:
	for is_large: bool in [false, true]:
		for language: String in LANGUAGES:
			TranslationServer.set_locale(language)
			for size: Vector2i in SIZES if is_large else SIZES.slice(0, 1):
				_open(size, "fjord_02", is_large)
				var s: SimState = _battle.simulation.state
				var pieces: Array[Placement] = []
				for tower: String in s.hand:
					pieces.append(Placement.for_tower(_battle.simulation, tower))
				s.unlocked = s.hand.duplicate()
				for rune: String in s.content.runes:
					pieces.append(Placement.for_rune(_battle.simulation, rune))
				for potion: String in s.content.potions:
					s.potion = {"id": potion, "rune": "ansuz"}
					pieces.append(Placement.for_potion(_battle.simulation))
				for piece: Placement in pieces:
					_battle.cancel()
					_battle.explained = piece
					_battle._panels.refresh(0.0)
					_check_card(piece.tower_type + piece.rune + piece.potion, is_large)
				s.unlocked = [s.hand[0]]
				for tower: String in s.hand.slice(1):
					_battle.cancel()
					_battle.explained = Placement.for_tower(_battle.simulation, tower)
					_battle._panels.refresh(0.0)
					_check_card("mystery " + tower, is_large)
				_battle.cancel()
				_battle.wave_explained = true
				for wave: int in s.level["waves"].size():
					s.waves_started = wave
					_battle._panels.refresh(0.0)
					_check_card("wave %d" % (wave + 1), is_large)
				_close()


func _check_card(card: String, is_large: bool) -> void:
	var info: InfoPanel = _battle._panels.info
	var step: String = "%s %s %s" % [card, TranslationServer.get_locale(), _screen.size]
	check(info.visible, step + ": open")
	_check_texts(step, info)
	var above: float = info.over_the_beach().size.y
	check(above <= (HIGHEST if is_large else 0.0), "%s: %.0f over the beach" % [step, above])
	check(info._end <= BattleLayout.PANEL_HEIGHT + 2.0 * _battle.layout.gap + above, step + ": the last line is inside")
	check(_battle._panels.covers(info.global_position + Vector2(100.0, 1.0 - above)), step + ": no touch goes through it")


func test_windows_bubbles_and_notices() -> void:
	for language: String in LANGUAGES:
		TranslationServer.set_locale(language)
		for size: Vector2i in SIZES:
			_open(size)
			var s: SimState = _battle.simulation.state
			for fusion: String in s.content.bindrunes:
				_battle._panels.discovery.announce(fusion)
				_check_texts(fusion)
				_check_buttons(fusion)
				_battle._panels.discovery._next()
			var runes: Array = s.content.runes.keys()
			for i: int in range(0, runes.size(), 3):
				s.offers.assign([[runes[i], runes[(i + 1) % runes.size()], runes[(i + 2) % runes.size()]]])
				_battle._panels.runes.open_next()
				_check_texts("choice")
				_check_buttons("choice")
			s.offers.clear()
			_battle._panels.runes.open_next()
			var said: Array[String] = ["ui.slab_hint", "ui.raft_hint", "ui.touch_the_water", "ui.tutorial_again", "ui.ice_cracking", "ui.entry_opened"]
			for enemy: String in s.content.enemies:
				said.append("enemy.%s.coming" % enemy)
			for key: String in said:
				_battle.notify(tr(key))
				_battle._panels.refresh(_battle.real_clock)
				_check_texts(key, _battle._panels.notice)
				check(_battle._panels.notice.get_global_rect().position.x >= 0.0 and _battle._panels.notice.get_global_rect().end.x <= size.x, key + ": as wide as the screen")
			for level: String in s.content.voyage:
				_battle.start(s.content, level, 1)
				_battle.tell_story()
				while _battle._panels.story.visible:
					_check_bubble(_battle._panels.story._bubble, level)
					_player.tap(_battle.layout.panel.get_center())
			for gesture: String in ["tower", "wave", "raft", "rune", "fusion"]:
				var bounds: Rect2 = _battle.voices.bounds()
				bounds = bounds.grow_side(SIDE_LEFT, bounds.position.x - _battle.layout.left - TutorialHand.BESIDE_UNDO)
				var bubble: SpeechBubble = SpeechBubble.create(_battle, "erik", tr("tutorial." + gesture), bounds.end, bounds, TutorialHand.TEXT_WIDTH)
				_check_bubble(bubble, gesture)
				check(bounds.encloses(bubble.get_rect()), "%s: beside the button that takes back" % gesture)
				bubble.free()
			_close()


func _check_bubble(bubble: SpeechBubble, step: String) -> void:
	_check_texts(step, bubble)
	check(Rect2(Vector2.ZERO, _screen.size).encloses(bubble.get_global_rect()), "%s: %s" % [step, bubble.get_global_rect()])


func _check_buttons(step: String) -> void:
	for button: Button in ScreenPlayer._buttons(_player.open_window()):
		check(Rect2(Vector2.ZERO, _screen.size).encloses(button.get_global_rect()), "%s: button at %s" % [step, button.get_global_rect()])


func test_the_recap_and_the_news() -> void:
	for language: String in LANGUAGES:
		TranslationServer.set_locale(language)
		for size: Vector2i in SIZES:
			_open(size)
			var s: SimState = _battle.simulation.state
			s.waves_started = s.level["waves"].size()
			SimWaves._finish(s, SimState.PHASE_WON)
			_battle._handle_events()
			_player.play(4.0)
			var window := _player.open_window() as EndWindow
			check(window != null, "the match is over")
			_check_texts("recap")
			for row: Control in window._rows:
				var texts: Array = row.get_children().filter(func(child: Node) -> bool: return child is Label)
				var places: Array = texts.map(_ink)
				places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
				for i: int in places.size() - 1:
					check(places[i].y + 2.0 <= places[i + 1].x, "%s: words apart, %s" % [size, places])
			var news := NewsWindow.new(NewsWindow.read())
			_battle.add_child(news)
			news.arrange(_battle.layout)
			for label: Label in news._list.find_children("*", "Label", true, false):
				if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
					check(label.size.y >= UiKit.line_count(label.text, label.size.x) * UiKit.row() - 1.0, "news: " + label.text)
			_close()


## Where a line starts and where it ends.
func _ink(label: Label) -> Vector2:
	var width: float = label.get_theme_font("font").get_string_size(label.text, UiKit.LEFT, -1, label.get_theme_font_size("font_size")).x
	var left: float = label.position.x + (0.0 if label.horizontal_alignment == UiKit.LEFT else label.size.x - width)
	return Vector2(left, left + width)


func test_every_page_of_the_edda_and_every_node() -> void:
	for language: String in LANGUAGES:
		TranslationServer.set_locale(language)
		for size: Vector2i in SIZES:
			_open(size)
			var content: Content = _battle.simulation.state.content
			var seen := Seen.new()
			for entry: Array in EddaScreen.entries(content):
				seen.add(entry[0], entry[1])
			for rune: String in content.runes:
				seen.add("elite", rune)
			var book := EddaScreen.new(content, seen, _battle.sounds)
			_battle.cover(book)
			for i: int in book._all.size():
				book._show(book._left, i + 1)
				var page: EddaPage = book._left.get_child(0)
				check(page.bottom <= book._paper.end.y - EddaPage.FOOT + 1.0, "%s %s %s: the page ends at %.0f of %.0f" % [page.id, language, size, page.bottom, book._paper.end.y])
				check(page._scene.get_parent().size.y >= 70.0, "%s: a scene of %.0f" % [page.id, page._scene.get_parent().size.y])
				_check_texts(page.id, page)
			var progress := Progress.new()
			progress.rubies = 99
			var tree := WorldTree.new(progress, Loadout.new())
			for node: String in content.yggdrasil:
				var panel := TreePanel.new(content, tree)
				_battle.add_child(panel)
				panel.open(_battle.layout, node)
				_check_texts(node, panel)
				check(panel.top >= size.y / 2.0, "%s: the panel starts at %.0f" % [node, panel.top])
				panel.free()
			_close()
