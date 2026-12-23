extends GutTest
## Every shipped panel: solved one line at a time, readable, and never twice the same.


func test_the_table_of_weavings() -> void:
	var got := []
	var panels := 0
	for w in Weavings.all():
		got.append([w.cols, w.rows, w.n])
		panels += w.count()
	var want := []
	want.append_array([[2, 2, 5], [2, 2, 5]])
	want.append_array([[2, 3, 8], [2, 3, 8], [2, 3, 8]])
	want.append_array([[2, 3, 10], [2, 3, 10], [2, 3, 10], [2, 3, 10]])
	want.append_array([[3, 3, 10], [3, 3, 10], [3, 3, 10]])
	assert_eq(got, want)
	assert_eq(panels, 77)


func test_every_panel_is_solved_without_guessing() -> void:
	for w in Weavings.all():
		for i in w.count():
			assert_gt(w.panel(i).passes(), 0, "%s, panel %d" % [w.id, i + 1])


func test_every_panel_is_readable() -> void:
	for w in Weavings.all():
		for i in w.count():
			var p := w.panel(i)
			var empty := 0
			for axis in 2:
				assert_lte(p.widest(axis), 4, "%s, panel %d: numbers in a line" % [w.id, i + 1])
				for clue: PackedInt32Array in p.clues[axis]:
					empty += 1 if clue.is_empty() else 0
			assert_lte(empty, 2, "%s, panel %d: empty lines" % [w.id, i + 1])


func test_no_panel_is_another_one_turned_or_mirrored() -> void:
	var seen := {}
	for w in Weavings.all():
		for i in w.count():
			var p := w.panel(i)
			var looks: Array[String] = []
			for flip in 2:
				for turn in 4:
					looks.append(_look(p, flip == 1, turn))
			looks.sort()
			var name := "%s %d" % [w.id, i + 1]
			assert_false(seen.has(looks[0]), "%s is like %s" % [name, seen.get(looks[0])])
			seen[looks[0]] = name


func test_the_colours_of_each_cloth() -> void:
	for w in Weavings.all():
		assert_between(w.inks.size(), 3, 4, "%s: the cloth and two or three threads" % w.id)
		assert_eq(w.art.size(), w.size().y)
		for row in w.art:
			assert_eq(row.length(), w.size().x)
			for letter in row:
				assert_true(w.inks.has(letter), "%s: %s" % [w.id, letter])


func _look(p: Patch, flip: bool, turns: int) -> String:
	var out := ""
	for y in p.n:
		for x in p.n:
			var at := Vector2i(p.n - 1 - x if flip else x, y)
			for t in turns:
				at = Vector2i(p.n - 1 - at.y, at.x)
			out += "#" if p.is_woven(at.y * p.n + at.x) else "."
	return out
