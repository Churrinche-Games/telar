extends "res://tests/screen/screen_test_base.gd"
## Everything fits, the cells are large enough for a finger, and real touches reach them.


func test_every_screen_fits_at_every_size() -> void:
	_finish_weavings(11)
	for size in SIZES:
		var app := _app(size)
		await wait_process_frames(2)
		_check(app, "home %s" % size)
		app.open_panel(11, 4)
		await wait_process_frames(2)
		_check(app, "panel %s" % size)
		app.show_cloth(9)
		await wait_process_frames(2)
		_check(app, "cloth %s" % size)


func test_titles_are_never_cut() -> void:
	_finish_weavings(11)
	for language in ["en", "es"]:
		GameStore.new(path).set_setting("language", language)
		for size in SIZES:
			var app := _app(size)
			app.open_panel(11, 8)
			await wait_process_frames(2)
			var title: Label = app.page()._title
			var wide := title.get_theme_font("font").get_string_size(
				title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")
			)
			assert_lte(wide.x, title.size.x, "%s %s: %s" % [language, size, title.text])
			assert_gte(title.get_theme_font_size("font_size"), 32, "still easy to read")


func _check(app: App, what: String) -> void:
	var page := app.page()
	assert_lte(page.get_combined_minimum_size().y, page.size.y + 0.5, "%s: height" % what)
	assert_lte(page.get_combined_minimum_size().x, page.size.x + 0.5, "%s: width" % what)
	assert_true(Rect2(Vector2.ZERO, app.size).encloses(page.get_rect()), "%s: inside" % what)


## On a 360 dp phone the 720 canvas has two units per dp.
func test_the_smallest_cells_are_near_27_dp() -> void:
	_finish_weavings(11)
	var app := _app()
	await wait_process_frames(2)
	for w in range(5, 12):
		for i in Weavings.all()[w].count():
			var view: BoardView = autofree(BoardView.new())
			view.setup(PlayState.start(Weavings.all()[w].panel(i)), Weavings.all()[w], i)
			view.height_for(app.page().size.x, app.page().size.y - PlayPage.CHROME)
			assert_gte(view.cell_size(), 50.0, "%s %d" % [Weavings.all()[w].id, i + 1])


func test_a_real_drag_weaves_a_row_in_one_undo() -> void:
	var app := _app()
	await wait_process_frames(2)
	var view := app.play_page().board()
	var from := view.get_global_transform() * view.cell_rect(0).get_center()
	var to := view.get_global_transform() * view.cell_rect(4).get_center()
	_mouse(app, from, true)
	var move := InputEventMouseMotion.new()
	move.position = to
	move.global_position = to
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	app.get_viewport().push_input(move, true)
	_mouse(app, to, false)
	assert_eq(Array(app.play_page().state().marks.slice(0, 5)), [1, 1, 1, 1, 1])
	app.play_page().undo()
	assert_true(app.play_page().state().is_untouched())


func test_real_taps_weave_then_cross_out_then_empty() -> void:
	var app := _app()
	await wait_process_frames(2)
	var view := app.play_page().board()
	var at := view.get_global_transform() * view.cell_rect(6).get_center()
	for mark in [PlayState.WOVEN, PlayState.OUT, PlayState.NONE]:
		_mouse(app, at, true)
		_mouse(app, at, false)
		assert_eq(app.play_page().state().marks[6], mark)


func test_a_real_tap_on_the_loom_opens_that_panel() -> void:
	_finish_weavings(1)
	var app := _app()
	await wait_process_frames(2)
	var loom := app.home_page().loom()
	var at := loom.get_global_transform() * loom.panel_rect(2).get_center()
	_mouse(app, at, true)
	_mouse(app, at, false)
	assert_not_null(app.play_page())
	assert_string_contains(_texts(app), "panel 3")


func _mouse(app: App, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	app.get_viewport().push_input(e, true)


func test_the_llama_never_covers_a_cloth_and_shows_its_face() -> void:
	_finish_weavings(12)
	for size in SIZES:
		var app := _app(size)
		for w in 12:
			app.show_home(w)
			await wait_process_frames(2)
			var loom := app.home_page().loom()
			var llama := loom.llama_rect()
			assert_gt(llama.position.x, loom.cloth_rect().end.x, "%s, weaving %d" % [size, w + 1])
			assert_lte(llama.position.x + llama.size.x * ClothView.LLAMA_FRONT, loom.size.x + 1.0)
			assert_gte(loom.cloth_rect().position.x, 11.0, "the loom's ends fit")
			assert_gt(llama.size.x, 150.0, "%s, weaving %d: large enough" % [size, w + 1])
			assert_gt(llama.position.y, 0.0)
