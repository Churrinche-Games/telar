extends "res://tests/screen/screen_test_base.gd"


func test_the_first_launch_opens_the_first_panel_and_teaches() -> void:
	var app := _app()
	assert_not_null(app.play_page())
	assert_string_contains(app.play_page().text(), "This row says 5")
	assert_eq(app.play_page().board().lit.size(), 5)
	for cell in 5:
		app.play_page().tap(cell)
	assert_string_contains(app.play_page().text(), "Columns have numbers too")


func test_panel_by_panel_to_the_whole_cloth_and_the_next_weaving() -> void:
	var app := _app()
	for i in 3:
		_solve(app)
		assert_string_contains(_texts(app.sheet()), "Panel finished!")
		_press(app.sheet(), "Next panel")
	assert_string_contains(app.play_page().text(), "whole column")
	_solve(app)
	assert_not_null(app.cloth_page(), "the last panel unrolls the cloth")
	assert_true(app.cloth_page().cloth().is_unrolling())
	assert_true(_button(app, "Next weaving").disabled, "not while it unrolls")
	app.cloth_page().cloth().finish()
	assert_false(_button(app, "Next weaving").disabled)
	_press(app, "Next weaving")
	assert_eq(app.home_page().shown(), 1)


func test_a_half_done_panel_is_kept() -> void:
	var app := _app()
	app.play_page().tap(3)
	app._on_back()
	assert_not_null(app.home_page())
	assert_eq(Array(app.home_page().loom().begun), [1, 0, 0, 0])
	app = _app()
	assert_eq(app.play_page().state().marks[3], PlayState.WOVEN)


func test_a_win_is_kept_even_if_the_game_closes_during_the_colours() -> void:
	var app := _app()
	app.instant_win = false
	_solve(app)
	assert_null(app.sheet())
	assert_true(GameStore.new(path).is_solved(0, 0))
	app.play_page().tap(9)
	assert_eq(app.play_page().state().marks[9], PlayState.NONE, "nothing to touch meanwhile")
	app.play_page().board().advance(BoardView.COLOUR_TIME + 0.1)
	assert_not_null(app.sheet())


func test_locked_weavings_do_not_open() -> void:
	_finish_weavings(1)
	var app := _app()
	assert_eq(app.home_page().shown(), 1)
	app.show_home(2)
	assert_eq(app.home_page().shown(), 1)
	app.open_panel(2, 0)
	assert_null(app.play_page())
	app.show_home(0)
	_press(app, "See the whole cloth")
	assert_false(app.cloth_page().cloth().is_unrolling(), "only the first time")
	assert_null(_button(app, "Next weaving"))
	app._on_back()
	assert_eq(app.home_page().shown(), 1)


func test_the_last_cloth_says_thanks() -> void:
	_finish_weavings(12)
	var app := _app()
	app.show_cloth(11, true)
	assert_string_contains(_texts(app), "Thanks for playing")
	assert_null(_button(app, "Next weaving"))


func test_restart_asks_first() -> void:
	var app := _app()
	app.play_page().tap(3)
	_press(app, "Restart")
	assert_eq(app.play_page().state().marks[3], PlayState.WOVEN)
	_press(app.sheet(), "Restart")
	assert_true(app.play_page().state().is_untouched())
	assert_eq(GameStore.new(path).progress(0, 0), "")


func test_a_hint_explains_then_does_it_and_back_puts_it_away() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var page := app.play_page()
	page.press_hint()
	assert_ne(page.text(), "")
	assert_true(page.state().is_untouched())
	app._on_back()
	assert_eq(app.play_page(), page)
	assert_eq(page.text(), "")
	page.press_hint()
	page.press_hint()
	assert_false(page.state().is_untouched())


func test_the_keyboard_plays_too() -> void:
	var page := _app().play_page()
	for code: Key in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_SPACE, KEY_RIGHT, KEY_X]:
		page.key(code)
	assert_eq(page.state().marks[11], PlayState.WOVEN)
	assert_eq(page.state().marks[12], PlayState.OUT)
	page.key(KEY_U)
	assert_eq(page.state().marks[12], PlayState.NONE)


func test_changing_the_language_keeps_the_panel() -> void:
	var app := _app()
	app.play_page().tap(3)
	app.change_language("es")
	assert_string_contains(app.play_page().text(), "Esta fila dice 5")
	assert_eq(app.play_page().state().marks[3], PlayState.WOVEN)


func test_every_text_is_in_both_languages() -> void:
	var keys := ["TITLE", "ALL_DONE", "HINT_WRONG"]
	for w in Weavings.all():
		keys.append("NAME_" + w.id.to_upper())
	for panel in Lesson.STEPS.size():
		for step in Lesson.STEPS[panel].size() + 1:
			keys.append(Lesson.text_key(panel, step))
	for hint in ["FITS", "OVERLAP", "TIGHT", "LINE", "FAR"]:
		keys.append_array(["HINT_" + hint, "HINT_" + hint + "_COLUMN"])
	for language in ["es", "en"]:
		TranslationServer.set_locale(language)
		for key: String in keys:
			assert_ne(tr(key), key, "%s in %s" % [key, language])


func test_every_sound_asked_for_has_a_name() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var heard: Array[StringName] = []
	app.play_page().sounded.connect(func(e: StringName) -> void: heard.append(e))
	app.play_page().tap(6)
	app.play_page().tap(6)
	app.play_page().tap(6, PlayState.OUT)
	app.play_page().undo()
	app.play_page().press_hint()
	_solve(app)
	for effect in [&"weave", &"erase", &"rule_out", &"undo", &"hint", &"line"]:
		assert_has(heard, effect)
	for effect in heard:
		assert_has(App.EFFECTS, effect)


func test_in_the_lesson_one_press_does_the_step_on_screen() -> void:
	var page := _app().play_page()
	assert_not_null(_button(page, "Do it"), "the text already explains it")
	for step in Lesson.STEPS[0].size():
		assert_eq(Lesson.step(0, 0, page.state()), step)
		page.press_hint()
	assert_true(page.state().is_solved(), "its four steps finish the first panel")


func test_an_open_hint_stands_out_and_shows_what_it_would_do() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var page := app.play_page()
	assert_false(page.is_hint_card_shown())
	page.press_hint()
	assert_true(page.is_hint_card_shown())
	assert_not_null(_button(page, "Do it"))
	assert_eq(page.board().preview, page.shown_hint().marks)
	assert_eq(page.board().lit_line, Vector2i(page.shown_hint().axis, page.shown_hint().index))
	var cells := page.shown_hint().cells
	page.press_hint()
	assert_false(page.is_hint_card_shown())
	assert_eq(page.board().flashing, cells, "what it did shines for a moment")
	page.board().advance(BoardView.FLASH_TIME + 0.1)
	assert_true(page.board().flashing.is_empty())
