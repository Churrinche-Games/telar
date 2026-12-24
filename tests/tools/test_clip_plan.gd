extends GutTest
## The gameplay clip's script (tools/clip): threads go in at once, the last one finishes the panel, and
## there's time to see the whole cloth (docs: kit gameplay-clip.md).

const Plan := preload("res://tools/clip/clip_plan.gd")


## Plays the finger's moves on the rules: when the first cell and the win come.
func _play() -> Dictionary:
	var s := PlayState.start(Plan.patch())
	for cell in Plan.start_cells():
		s.put(cell, PlayState.WOVEN)
	var out := {"first": -1.0, "win": -1.0, "last": 0.0}
	for move: Dictionary in Plan.moves():
		assert_gte(float(move.at), float(out.last), "in order")
		out.last = move.at
		match move.what:
			&"press":
				assert_true(s.begin(move.cell))
			&"drag":
				assert_eq(s.extend(move.cell), 1)
			&"lift":
				s.end()
		if out.first < 0.0:
			out.first = move.at
		if s.is_solved() and out.win < 0.0:
			out.win = move.at
	return out


func test_threads_go_in_within_two_seconds() -> void:
	assert_between(float(_play().first), 0.0, 2.0)


func test_it_ends_looking_at_the_whole_cloth() -> void:
	var win: float = _play().win
	assert_gt(win, 0.0, "it's solved")
	var unrolled := win + BoardView.COLOUR_TIME + ClothView.UNROLL_TIME
	assert_between(Plan.LENGTH - unrolled, Plan.LOOK, 5.0)


func test_the_clip_is_15_to_30_seconds() -> void:
	assert_between(Plan.LENGTH, 15.0, 30.0)


func test_captions_are_short_in_both_languages_and_never_overlap() -> void:
	var last_end := 0.0
	for c: Dictionary in Plan.CAPTIONS:
		assert_gte(float(c.from), last_end)
		assert_gt(float(c.to), float(c.from))
		assert_lte(float(c.to), Plan.LENGTH)
		last_end = c.to
		for lang in ["es", "en"]:
			assert_between(String(c[lang]).length(), 1, 34)
