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


func test_the_llama_wears_the_cloth_in_progress() -> void:
	_finish_weavings(4)
	var app := _app()
	app.open_panel(4, 3)
	_solve(app)
	var seen: TextureRect = app.sheet().find_children("*", "TextureRect", true, false)[0]
	var expected := Drawings.llama(Weavings.all()[4], [0, 0, 0, 1, 0, 0]).get_image()
	assert_eq(seen.texture.get_image().get_data(), expected.get_data())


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


func test_back_puts_a_hint_away_before_leaving() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var page := app.play_page()
	page.press_hint()
	assert_ne(page.text(), "")
	app._on_back()
	assert_eq(app.play_page(), page)
	assert_eq(page.text(), "")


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


func test_pressing_hint_again_and_again_never_plays() -> void:
	var app := _app()
	for i in 10:
		app.play_page().press_hint()
		assert_true(app.play_page().state().is_untouched())
	_finish_weavings(1)
	app = _app()
	app.open_panel(1, 0)
	for i in 10:
		app.play_page().press_hint()
		assert_true(app.play_page().state().is_untouched())


func test_a_hint_stays_until_the_player_has_done_it() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var page := app.play_page()
	assert_false(page.is_hint_card_shown())
	page.press_hint()
	assert_true(page.is_hint_card_shown())
	var hint := page.shown_hint()
	assert_eq(page.board().lit_line, Vector2i(hint.axis, hint.index))
	var cells := hint.cells.duplicate()
	for i in cells.size():
		assert_eq(page.board().lit.size(), page.board().preview.size())
		assert_has(page.board().lit, cells[i])
		page.tap(cells[i], hint.marks[i])
		assert_does_not_have(page.board().lit, cells[i], "done")
	assert_false(page.is_hint_card_shown())


func test_a_hint_about_wrong_marks_goes_once_they_are_changed() -> void:
	_finish_weavings(1)
	var app := _app()
	app.open_panel(1, 0)
	var page := app.play_page()
	page.tap(3)
	page.press_hint()
	assert_eq(Array(page.board().lit), [3])
	page.tap(3, PlayState.OUT)
	assert_false(page.is_hint_card_shown(), "crossed out is right too")


func test_in_the_lesson_a_hint_shows_the_step_on_screen() -> void:
	var page := _app().play_page()
	var lesson := page.text()
	page.press_hint()
	assert_true(page.is_hint_card_shown())
	assert_eq(page.text(), lesson)
	assert_eq(page.board().preview.size(), 5)
	for cell in 5:
		page.tap(cell)
	assert_false(page.is_hint_card_shown())
	assert_string_contains(page.text(), "Columns have numbers too")


func test_more_games_opens_the_sites_page() -> void:
	var app := _app()
	app.show_settings()
	var opened: Array[String] = []
	KitLinks.opener = func(url: String) -> void: opened.append(url)
	_button(app.sheet(), "More games").pressed.emit()
	KitLinks.opener = OS.shell_open
	assert_eq(
		opened,
		(
			["https://churrinche-games.github.io/mas-juegos/?game=telar&store=play&lang=en"]
			as Array[String]
		)
	)
