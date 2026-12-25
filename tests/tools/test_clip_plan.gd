extends GutTest
## The gameplay clip's script (tools/clip): threads go in at once, each where a person could work it out,
## the last one finishes the panel, and there's time to see the whole cloth (docs: kit gameplay-clip.md).

const Plan := preload("res://tools/clip/clip_plan.gd")


## Plays the finger's moves on the rules: when the first cell and the win come.
func _play() -> Dictionary:
	var s := PlayState.start(Plan.patch())
	var out := {"first": -1.0, "win": -1.0, "last": 0.0}
	for move: Dictionary in Plan.moves():
		assert_gte(float(move.at), float(out.last), "in order")
		out.last = move.at
		match move.what:
			&"press":
				assert_true(s.begin(move.cell))
			&"drag":
				assert_lte(s.extend(move.cell), 1, "no cell is skipped")
			&"lift":
				s.end()
		if out.first < 0.0:
			out.first = move.at
		if s.is_solved() and out.win < 0.0:
			out.win = move.at
	return out


## The cells of each stroke.
func _strokes() -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var cells := PackedInt32Array()
	for move: Dictionary in Plan.moves():
		if move.what == &"lift":
			out.append(cells)
			cells = PackedInt32Array()
		else:
			cells.append(move.cell)
	return out


func test_every_stroke_follows_from_a_line_and_what_is_known() -> void:
	var known := PlayState.start(Plan.patch())
	for stroke in _strokes():
		assert_true(_follows(known, stroke), "%s" % stroke)


## Whether a row or column settles these cells, with the crosses the game shows; then all it settles is known.
func _follows(known: PlayState, stroke: PackedInt32Array) -> bool:
	var p := known.patch
	for axis in 2:
		var index := stroke[0] / p.n if axis == Patch.ROW else stroke[0] % p.n
		var found := Line.solve(
			p.n,
			p.clues[axis][index],
			known.bits(axis, index, PlayState.WOVEN, true),
			known.bits(axis, index, PlayState.OUT, true)
		)
		var settled := PackedInt32Array()
		for k in p.n:
			var cell := p.cell(axis, index, k)
			if found.x >> k & 1:
				settled.append(cell)
		if not Array(stroke).all(func(cell: int) -> bool: return cell in settled):
			continue
		for k in p.n:
			if found.x >> k & 1:
				known.marks[p.cell(axis, index, k)] = PlayState.WOVEN
			elif found.y >> k & 1:
				known.marks[p.cell(axis, index, k)] = PlayState.OUT
		return true
	return false


func test_it_starts_with_a_whole_row_and_then_a_column() -> void:
	var strokes := _strokes()
	var n := Plan.patch().n
	assert_eq(strokes[0].size(), n)
	assert_eq(strokes[0][1] - strokes[0][0], 1)
	assert_eq(strokes[1][1] - strokes[1][0], n)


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
