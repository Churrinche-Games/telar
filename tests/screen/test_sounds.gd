extends "res://tests/screen/screen_test_base.gd"

var _heard: Array[StringName] = []


## A panel of the second weaving, listening.
func _listen() -> App:
	_finish_weavings(1)
	var app := _app()
	app.instant_win = false
	app.open_panel(1, 0)
	_heard.clear()
	app.sound.played.connect(_heard.append)
	return app


func test_each_touch_has_its_sound() -> void:
	var app := _listen()
	var page := app.play_page()
	page.tap(6)
	page.tap(6)
	page.tap(6, PlayState.OUT)
	page.undo()
	page.press_hint()
	page.board().pressed.emit(11)
	page.board().dragged.emit(12)
	page.board().released.emit()
	for effect: StringName in [&"weave", &"erase", &"rule_out", &"undo", &"hint", &"weave_soft"]:
		assert_has(_heard, effect)


func test_finished_lines_climb_to_the_top_note() -> void:
	assert_eq(PlayPage.line_sound(1, 10), &"line_1")
	assert_eq(PlayPage.line_sound(9, 10), &"line_9")
	assert_eq(PlayPage.line_sound(1, 20), &"line_1")
	assert_eq(PlayPage.line_sound(20, 20), &"line_10")
	_solve(_listen())
	var steps := _heard.filter(func(e: StringName) -> bool: return e.begins_with("line_"))
	assert_gt(steps.size(), 3)
	var last := 0
	for step: StringName in steps:
		var now := int(step.trim_prefix("line_"))
		assert_gte(now, last)
		last = now


func test_a_finished_panel_has_the_shuttle_and_then_its_end() -> void:
	var app := _listen()
	_solve(app)
	assert_has(_heard, &"shuttle")
	assert_does_not_have(_heard, &"win")
	app.play_page().board().advance(BoardView.COLOUR_TIME + 0.1)
	assert_has(_heard, &"win")


func test_the_last_panel_unrolls_instead() -> void:
	var app := _listen()
	for i in [1, 2, 3]:
		app._store.solve(1, i)
	_solve(app)
	app.play_page().board().advance(BoardView.COLOUR_TIME + 0.1)
	assert_not_null(app.cloth_page())
	assert_has(_heard, &"unroll")
	assert_does_not_have(_heard, &"win")


func test_every_effect_and_the_music_are_there() -> void:
	var app := _app()
	for effect: StringName in App.EFFECT_FILES:
		for file: String in App.EFFECT_FILES[effect]:
			assert_true(ResourceLoader.exists("res://src/sound/%s.wav" % file), file)
	assert_true(app.sound.is_music_playing() or app.sound.music_on)


func test_the_mute_button_stops_both() -> void:
	var app := _app()
	app.toggle_mute()
	assert_false(app.sound.music_on)
	assert_false(app.sound.effects_on)
	app.toggle_mute()
	assert_true(app.sound.music_on)


func test_the_bombo_is_credited_in_the_game() -> void:
	var app := _app()
	app._show_about(KitGameInfo.from_file())
	assert_string_contains(_texts(app.sheet()), "CarlosCarty")
