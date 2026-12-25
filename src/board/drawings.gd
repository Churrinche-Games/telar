class_name Drawings
extends RefCounted
## EVERY drawing of the game goes through here: the engraved ones (src/art, by tools/art) and the lines
## and marks of the board.

const INK := Color("#4a3b2e")
const PAPER := Color("#f1e6d6")
const ACCENT := Color("#b5532a")
const ERROR := Color("#c0392b")
const BARE := Color("#e6d8c2")
const WARP := Color("#c9b698")
const BEAM := preload("res://src/art/beam.svg")
const LLAMA := preload("res://src/art/llama.svg")
const WEAVE_PX := 32
## Where the cloth hangs on the llama, as shares of its picture.
const BLANKET := Rect2(0.47, 0.305, 0.23, 0.36)

static var _weave: Texture2D


## A cell with its thread.
static func woven(on: CanvasItem, box: Rect2, ink: Color) -> void:
	on.draw_rect(box, ink)
	weave(on, box, 1.0)


## The threads going over and under each other, over a coloured area `cells` wide.
static func weave(on: CanvasItem, box: Rect2, cells: float) -> void:
	var by := box.size.x / (cells * WEAVE_PX)
	if by <= 0.0:
		return
	on.draw_set_transform(box.position, 0.0, Vector2(by, by))
	on.draw_texture_rect(_weave_texture(), Rect2(Vector2.ZERO, box.size / by), true)
	on.draw_set_transform(Vector2.ZERO)


## One cell of plain weave, four threads each way: lights and shades with no colour of their own.
static func _weave_texture() -> Texture2D:
	if _weave == null:
		var image := Image.create(WEAVE_PX, WEAVE_PX, false, Image.FORMAT_RGBA8)
		for y in WEAVE_PX:
			for x in WEAVE_PX:
				var thread := WEAVE_PX / 4
				var across := (x / thread + y / thread) % 2 == 0
				var side := float((y if across else x) % thread) + 0.5
				# 0 in the middle of the thread, 1 at its edges.
				var edge := absf(side / thread - 0.5) * 2.0
				var shade := edge * edge * 0.42 + (0.0 if across else 0.1)
				var light := maxf(0.0, 0.2 - edge * 0.4) if across else 0.0
				var ink := Color(1, 1, 1, light) if light > shade else Color(0, 0, 0, shade)
				image.set_pixel(x, y, ink)
		image.generate_mipmaps()
		_weave = ImageTexture.create_from_image(image)
	return _weave


## A cell without thread: the warp shows.
static func bare(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box, BARE)
	for k in 4:
		var x := box.position.x + box.size.x * (k + 0.5) / 4.0
		# Faint: they must not be taken for the lines between columns.
		var ink := Color(WARP, 0.45)
		on.draw_line(
			Vector2(x, box.position.y), Vector2(x, box.end.y), ink, maxf(1.0, box.size.x * 0.03)
		)


## `own`: the player's mark; the crosses of finished lines are fainter.
static func cross(on: CanvasItem, box: Rect2, own: bool) -> void:
	var r := box.size.x * 0.2
	var c := box.get_center()
	var ink := Color(INK, 0.75 if own else 0.35)
	var w := maxf(2.0, box.size.x * 0.06)
	on.draw_line(c - Vector2(r, r), c + Vector2(r, r), ink, w, true)
	on.draw_line(c - Vector2(r, -r), c + Vector2(r, -r), ink, w, true)


## The lines between cells, thicker every five.
static func grid(on: CanvasItem, box: Rect2, n: int) -> void:
	var cell := box.size.x / n
	for i in n + 1:
		var thick := 5.0 if i % 5 == 0 or i == n else 2.0
		var ink := Color(INK, 1.0 if thick > 2.0 else 0.6)
		var at := cell * i
		on.draw_line(
			box.position + Vector2(at, 0), box.position + Vector2(at, box.size.y), ink, thick
		)
		on.draw_line(
			box.position + Vector2(0, at), box.position + Vector2(box.size.x, at), ink, thick
		)


## Around the cells a lesson or a hint talks about.
static func ring(on: CanvasItem, box: Rect2, beat: float) -> void:
	on.draw_rect(box.grow(-3), Color(ACCENT, 0.12 + 0.14 * beat))
	on.draw_rect(box.grow(-3), Color(ACCENT, 0.6 + 0.4 * beat), false, 5.0)


## A mark not made yet.
static func ghost(on: CanvasItem, box: Rect2, mark: int) -> void:
	if mark == PlayState.WOVEN:
		on.draw_rect(box, Color(INK, 0.45))
	elif mark == PlayState.OUT:
		cross(on, box, true)


static func cursor(on: CanvasItem, box: Rect2) -> void:
	on.draw_rect(box.grow(1), INK, false, 6.0)


static func number(on: CanvasItem, middle: Vector2, text: String, size: int, ink: Color) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var down := (font.get_ascent(size) - font.get_descent(size)) / 2.0
	on.draw_string(
		font, middle + Vector2(-wide / 2.0, down), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink
	)


## The loom's beam, or the roll of cloth still to come. Its ends keep their shape.
static func bar(on: CanvasItem, box: Rect2) -> void:
	var k := box.size.y / BEAM.get_height()
	var cap := BEAM.get_width() * 60.0 / 640.0
	var across := BEAM.get_width() - cap * 2.0
	var tall := float(BEAM.get_height())
	var wide := cap * k
	var middle := Rect2(box.position.x + wide, box.position.y, box.size.x - wide * 2.0, box.size.y)
	on.draw_texture_rect_region(BEAM, middle, Rect2(cap, 0, across, tall))
	var left := Rect2(box.position, Vector2(wide, box.size.y))
	on.draw_texture_rect_region(BEAM, left, Rect2(0, 0, cap, tall).grow(-1.0))
	left.position.x = box.end.x - wide
	on.draw_texture_rect_region(BEAM, left, Rect2(cap + across, 0, cap, tall).grow(-1.0))


static func llama_beside(on: CanvasItem, box: Rect2) -> void:
	# A hair inside its edges: canvases here repeat their textures, and the far edge would show.
	var whole := Rect2(Vector2.ZERO, LLAMA.get_size()).grow(-3.0)
	on.draw_texture_rect_region(LLAMA, box, whole)


## The llama wearing a weaving: the panels in `finished` in their colours, the others bare thread.
static func llama(cloth: Weaving, finished: PackedByteArray) -> Texture2D:
	var image := LLAMA.get_image()
	image.clear_mipmaps()
	var size := Vector2(image.get_size())
	var whole := blanket(cloth)
	var cell := whole.size.x / cloth.size().x
	# A fringe below, and the same outline as the drawing.
	for i in range(0, cloth.size().x * 2, 2):
		var x := whole.position.x + (i + 0.5) * cell / 2.0
		image.fill_rect(Rect2i(Rect2(x, whole.end.y, cell * 0.4, size.y * 0.03)), INK)
	image.fill_rect(Rect2i(whole.grow(size.x * 0.007)), INK)
	for y in cloth.size().y:
		for x in cloth.size().x:
			var from := Vector2i(whole.position + Vector2(x, y) * cell)
			var to := Vector2i(whole.position + Vector2(x + 1, y + 1) * cell)
			var ink := cloth.colour(x, y)
			if not finished[y / cloth.n * cloth.cols + x / cloth.n]:
				ink = WARP if x % 2 else BARE
			image.fill_rect(Rect2i(from, to - from), ink)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Where a weaving hangs in the llama's picture, whole and in the middle of its back.
static func blanket(cloth: Weaving) -> Rect2:
	var size := LLAMA.get_size()
	var back := Rect2(BLANKET.position * size, BLANKET.size * size)
	var cells := Vector2(cloth.size())
	var hangs := cells * minf(back.size.x / cells.x, back.size.y / cells.y)
	return Rect2(back.position + Vector2((back.size.x - hangs.x) / 2.0, 0), hangs)


static func lock(on: CanvasItem, middle: Vector2, r: float) -> void:
	var ink := Color(INK, 0.4)
	on.draw_arc(middle - Vector2(0, r * 0.2), r * 0.45, PI, TAU, 16, ink, r * 0.18, true)
	on.draw_rect(Rect2(middle + Vector2(-r * 0.65, -r * 0.2), Vector2(r * 1.3, r)), ink)


## What a canvas needs for the weave to repeat and stay smooth when small.
static func prepare(on: CanvasItem) -> void:
	on.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
