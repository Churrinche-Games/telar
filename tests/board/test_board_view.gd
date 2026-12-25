extends GutTest


func test_the_band_behind_the_numbers_goes_on_from_its_line() -> void:
	var weaving := Weavings.all()[7]
	var board: BoardView = add_child_autofree(BoardView.new())
	board.setup(PlayState.start(weaving.panel(5)), weaving, 5)
	board.size = Vector2(680, 900)
	for i in weaving.n:
		var row := board.band(Patch.ROW, i)
		var first := board.cell_rect(i * weaving.n)
		assert_eq(Vector2(row.position.y, row.end.y), Vector2(first.position.y, first.end.y))
		assert_almost_eq(row.end.x, first.position.x, 0.01, "it touches the board")
		assert_gte(row.position.x, 0.0)
		var column := board.band(Patch.COLUMN, i)
		var top := board.cell_rect(i)
		assert_eq(Vector2(column.position.x, column.end.x), Vector2(top.position.x, top.end.x))
		assert_almost_eq(column.end.y, top.position.y, 0.01)
		assert_gte(column.position.y, 0.0)
