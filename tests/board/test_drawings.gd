extends GutTest


func test_the_llama_wears_the_finished_panels_and_bare_thread() -> void:
	var weaving := Weavings.all()[4]
	var worn := Drawings.llama(weaving, [0, 0, 0, 1, 0, 0]).get_image()
	assert_eq(worn.get_size(), Vector2i(Drawings.LLAMA.get_size()))
	var on := Drawings.blanket(weaving)
	var cell := on.size.x / weaving.size().x
	for y in weaving.size().y:
		for x in weaving.size().x:
			var seen := worn.get_pixelv(Vector2i(on.position + Vector2(x + 0.5, y + 0.5) * cell))
			var where := "%d, %d: %s" % [x, y, seen]
			if x >= weaving.n and y >= weaving.n and y < weaving.n * 2:
				assert_true(_near(seen, weaving.colour(x, y)), where)
			else:
				assert_true(_near(seen, Drawings.BARE) or _near(seen, Drawings.WARP), where)


func test_every_weaving_fits_whole_on_its_back() -> void:
	var size := Drawings.LLAMA.get_size()
	var back := Rect2(Drawings.BLANKET.position * size, Drawings.BLANKET.size * size)
	for w in Weavings.all():
		var on := Drawings.blanket(w)
		assert_true(back.grow(0.01).encloses(on), w.id)
		assert_almost_eq(on.size.y / on.size.x, float(w.size().y) / w.size().x, 0.001, w.id)


## An image keeps 8 bits a colour.
func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02
