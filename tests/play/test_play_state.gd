extends GutTest
## Panel: # # . / # # # / . . #    rows 2, 3, 1; columns 2, 2, 2

const ROWS := ["aa.", "aaa", "..a"]

var _s: PlayState


func before_each() -> void:
	_s = PlayState.start(Patch.make(PackedStringArray(ROWS)))


func _do(state: PlayState, h: Hint) -> void:
	for i in h.cells.size():
		state.marks[h.cells[i]] = h.marks[i]


func _tap(cell: int) -> void:
	_s.begin(cell)
	_s.end()


func test_taps_go_from_woven_to_crossed_out_to_empty() -> void:
	assert_true(_s.begin(0), "it weaves as soon as the finger lands")
	assert_false(_s.end())
	assert_eq(_s.marks[0], PlayState.WOVEN)
	assert_false(_s.begin(0), "it may be the start of a drag")
	assert_true(_s.end())
	assert_eq(_s.marks[0], PlayState.OUT)
	_tap(0)
	assert_eq(_s.marks[0], PlayState.NONE)


func test_a_drag_paints_one_line_and_jumps_no_cell() -> void:
	_s.begin(3)
	assert_eq(_s.extend(5), 2)
	assert_eq(_s.extend(8), 0, "it stays in its row")
	assert_false(_s.end())
	assert_eq(Array(_s.marks), [0, 0, 0, 1, 1, 1, 0, 0, 0])


func test_a_drag_goes_on_with_what_its_first_cell_has() -> void:
	_tap(3)
	_s.begin(3)
	assert_eq(_s.extend(4), 1)
	_s.end()
	assert_eq(Array(_s.marks.slice(3, 6)), [1, 1, 0], "from a woven cell it weaves on")
	_s.restart()
	_tap(3)
	_tap(3)
	_s.begin(3)
	_s.extend(5)
	_s.end()
	assert_eq(Array(_s.marks.slice(3, 6)), [2, 2, 2], "from a crossed one it crosses out")


func test_a_drag_never_changes_the_other_mark() -> void:
	_s.put(4, PlayState.OUT)
	_s.begin(3)
	_s.extend(5)
	assert_eq(Array(_s.marks.slice(3, 6)), [1, 2, 1])


func test_undo_takes_back_a_whole_stroke() -> void:
	_tap(3)
	_s.begin(3)
	_s.extend(5)
	_s.end()
	assert_true(_s.undo())
	assert_eq(Array(_s.marks.slice(3, 6)), [1, 0, 0])
	assert_true(_s.undo())
	assert_true(_s.is_untouched())
	assert_false(_s.undo())


func test_a_drag_that_changes_nothing_leaves_nothing_to_undo() -> void:
	_s.put(3, PlayState.WOVEN)
	_s.put(4, PlayState.OUT)
	_s.undo()
	_s.undo()
	_s.put(4, PlayState.OUT)
	_s.put(3, PlayState.WOVEN)
	_s.begin(3)
	_s.extend(4)
	_s.end()
	_s.undo()
	assert_eq(Array(_s.marks.slice(3, 6)), [0, 2, 0])


func test_a_finished_line_crosses_out_the_rest_and_takes_it_back() -> void:
	_s.begin(0)
	_s.extend(1)
	_s.end()
	assert_eq(_s.shown(2), PlayState.OUT)
	assert_eq(_s.marks[2], PlayState.NONE)
	_s.put(2, PlayState.WOVEN)
	assert_eq(_s.marks[2], PlayState.WOVEN, "it can still be woven")
	assert_true(_s.is_broken(Patch.ROW, 0))
	assert_false(_s.is_broken(Patch.ROW, 1))


func test_numbers_settle_from_the_players_marks_only() -> void:
	assert_eq(Array(_s.placed(Patch.ROW, 1)), [0])
	_s.begin(3)
	_s.extend(5)
	assert_eq(Array(_s.placed(Patch.ROW, 1)), [1])
	_s.restart()
	# Wrong, but it could be: the number doesn't tell.
	_s.begin(1)
	_s.extend(2)
	assert_eq(Array(_s.placed(Patch.ROW, 0)), [1])


func test_solved_by_the_numbers_without_any_cross() -> void:
	for cell in 9:
		assert_false(_s.is_solved())
		if _s.patch.is_woven(cell):
			_s.put(cell, PlayState.WOVEN)
	assert_true(_s.is_solved())
	assert_null(_s.hint())


func test_hints_start_with_the_easiest_line_and_solve_every_weaving() -> void:
	assert_eq(_s.hint().text_key, "HINT_FITS")
	for w in Weavings.all():
		for i in w.count():
			var s := PlayState.start(w.panel(i))
			for turn in 100:
				if s.is_solved():
					break
				var h := s.hint()
				assert_not_null(h)
				assert_gt(h.cells.size(), 0)
				_do(s, h)
				for cell in h.cells.size():
					var right := s.patch.is_woven(h.cells[cell])
					if right != (h.marks[cell] == PlayState.WOVEN):
						fail_test("%s %d: a wrong hint" % [w.id, i])
			assert_true(s.is_solved(), "%s %d" % [w.id, i])


func test_a_hint_points_at_wrong_marks_first() -> void:
	_s.put(2, PlayState.WOVEN)
	_s.put(0, PlayState.WOVEN)
	var h := _s.hint()
	assert_eq(h.text_key, "HINT_WRONG")
	assert_eq(Array(h.cells), [2])
	_do(_s, h)
	assert_eq(_s.marks[2], PlayState.NONE)
	assert_eq(_s.marks[0], PlayState.WOVEN)


func test_the_saved_text_comes_back_and_a_broken_one_starts_clean() -> void:
	_s.put(0, PlayState.WOVEN)
	_s.put(2, PlayState.OUT)
	assert_eq(PlayState.from_text(_s.patch, _s.to_text()).marks, _s.marks)
	for bad in ["", "111", "1120000x0", "119000000"]:
		assert_true(PlayState.from_text(_s.patch, bad).is_untouched(), bad)


func test_the_lessons_are_right_and_lead_to_the_end() -> void:
	for panel in Lesson.STEPS.size():
		var s := PlayState.start(Weavings.all()[0].panel(panel))
		for i in Lesson.STEPS[panel].size():
			assert_eq(Lesson.step(0, panel, s), i, "panel %d waits for step %d" % [panel, i])
			for cell in Lesson.cells(panel, i, s.patch):
				var woven := Lesson.mark(panel, i) == PlayState.WOVEN
				assert_eq(s.patch.is_woven(cell), woven, "panel %d step %d" % [panel, i])
				if s.shown(cell) != Lesson.mark(panel, i):
					s.put(cell, Lesson.mark(panel, i))
		assert_eq(Lesson.text_key(panel, Lesson.step(0, panel, s)), "LESSON_%d_END" % (panel + 1))
	assert_eq(Lesson.step(1, 0, PlayState.start(Weavings.all()[1].panel(0))), -1)
