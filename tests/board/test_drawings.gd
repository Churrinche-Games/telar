extends GutTest


func test_the_llama_wears_a_cloth_of_its_colours() -> void:
	var bare := Drawings.llama(null).get_image()
	var worn := Drawings.llama(Weavings.all()[7]).get_image()
	assert_eq(worn.get_size(), bare.get_size())
	var at := Vector2i(Drawings.BLANKET.get_center() * Vector2(worn.get_size()))
	var inks := Weavings.all()[7].inks.values()
	var seen := worn.get_pixelv(at)
	assert_true(inks.any(func(c: Color) -> bool: return c.is_equal_approx(seen)), "%s" % seen)


func test_every_weaving_fits_on_its_back() -> void:
	for w in Weavings.all():
		assert_not_null(Drawings.llama(w), w.id)
