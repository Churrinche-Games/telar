extends GutTest


func _bits(text: String) -> int:
	var mask := 0
	for i in text.length():
		if text[i] == "#":
			mask |= 1 << i
	return mask


func _clue(numbers: Array) -> PackedInt32Array:
	return PackedInt32Array(numbers)


func test_the_numbers_of_a_line() -> void:
	assert_eq(Line.clue_of(_bits("##.#."), 5), _clue([2, 1]))
	assert_eq(Line.clue_of(_bits("#####"), 5), _clue([5]))
	assert_eq(Line.clue_of(0, 5), _clue([]))


func test_every_way_to_place_the_groups() -> void:
	assert_eq(Line.places(5, _clue([2, 1])).size(), 3)
	assert_eq(Line.places(5, _clue([1, 3])).size(), 1)
	assert_eq(Line.places(5, _clue([])), PackedInt32Array([0]))


func test_what_always_happens() -> void:
	var found := Line.solve(5, _clue([4]), 0, 0)
	assert_eq(found, Vector2i(_bits(".###."), 0))
	found = Line.solve(5, _clue([3]), _bits("#...."), 0)
	assert_eq(found, Vector2i(_bits("###.."), _bits("...##")))
	found = Line.solve(5, _clue([2]), 0, _bits(".#..."))
	assert_eq(found, Vector2i(_bits("...#."), _bits("##...")))


func test_marks_that_cannot_be() -> void:
	assert_eq(Line.solve(5, _clue([2]), _bits("#..#."), 0), Line.IMPOSSIBLE)


func test_a_group_is_placed_when_it_has_one_place_and_is_woven() -> void:
	assert_eq(Array(Line.placed(5, _clue([1, 3]), _bits("#...."), 0)), [1, 0])
	assert_eq(Array(Line.placed(5, _clue([1, 1]), _bits("#...."), 0)), [1, 0])
	assert_eq(Array(Line.placed(5, _clue([1, 1]), _bits("..#.."), 0)), [0, 0], "which one is it?")
	assert_eq(Array(Line.placed(5, _clue([2]), _bits("#..#."), 0)), [0], "impossible")
