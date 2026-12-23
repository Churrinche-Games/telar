class_name ClothView
extends Control
## A weaving on its loom: finished panels in colour, the rest as bare threads. It can unroll whole.

signal panel_pressed(index: int)
signal unrolled

const UNROLL_TIME := 3.0
const BAR := 34.0
## How much of the llama's width has its head and front legs, and the room they get beside the loom.
const LLAMA_FRONT := 0.46
const LLAMA_LEAST := 110.0
const LLAMA_MOST := 184.0
const LLAMA_GAP := 24.0

var weaving: Weaving
## 1 for each finished panel.
var finished := PackedByteArray()
## Panels begun but not finished, and the one to go on with.
var begun := PackedByteArray()
var next := -1
## Without the loom's bars or the lines between panels: small pictures.
var plain := false
## The llama stands beside the loom, and may go on past the right edge.
var company := false

var _unroll := UNROLL_TIME
var _down := -1


func _init() -> void:
	Drawings.prepare(self)


func setup(w: Weaving, done: PackedByteArray) -> void:
	weaving = w
	finished = done
	queue_redraw()


## The cloth, as large as fits and centred: together with the llama, if it's there.
func cloth_rect() -> Rect2:
	var bars := 0.0 if plain else BAR * 2
	var ends := 0.0 if plain else 24.0
	var cells := Vector2(weaving.size())
	var beside := LLAMA_LEAST + LLAMA_GAP if company else 0.0
	var k := minf((size.x - ends - beside) / cells.x, (size.y - bars) / cells.y)
	var real := cells * k
	var at := (size - real) / 2.0
	if company:
		var side := minf(LLAMA_MOST, size.x - ends - real.x - LLAMA_GAP)
		at.x = (size.x - real.x - LLAMA_GAP - side) / 2.0
	return Rect2(at, real)


func panel_rect(index: int) -> Rect2:
	var cloth := cloth_rect()
	var side := cloth.size.x / weaving.cols
	var at := Vector2(index % weaving.cols, index / weaving.cols)
	return Rect2(cloth.position + at * side, Vector2(side, side))


## The llama's place: its head and front legs fit between the loom and the edge.
func llama_rect() -> Rect2:
	var cloth := cloth_rect()
	var left := cloth.end.x + LLAMA_GAP
	var wide := clampf(size.x - left, 0.0, LLAMA_MOST) / LLAMA_FRONT
	var tall := wide * Drawings.LLAMA.get_height() / Drawings.LLAMA.get_width()
	return Rect2(left, cloth.end.y + BAR - tall, wide, tall)


func unroll() -> void:
	_unroll = 0.0
	queue_redraw()


func is_unrolling() -> bool:
	return _unroll < UNROLL_TIME


func finish() -> void:
	if is_unrolling():
		_unroll = UNROLL_TIME
		queue_redraw()
		unrolled.emit()


func advance(dt: float) -> void:
	if not is_unrolling():
		return
	_unroll += dt
	queue_redraw()
	if not is_unrolling():
		unrolled.emit()


func _process(delta: float) -> void:
	advance(delta)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = _panel_at(event.position)
			finish()
		elif _down >= 0 and _panel_at(event.position) == _down:
			panel_pressed.emit(_down)


func _panel_at(at: Vector2) -> int:
	for i in weaving.count():
		if panel_rect(i).has_point(at):
			return i
	return -1


func _draw() -> void:
	if weaving == null:
		return
	var cloth := cloth_rect()
	# Slow at the start and at the end.
	var share := smoothstep(0.0, 1.0, clampf(_unroll / UNROLL_TIME, 0.0, 1.0))
	var shown := cloth.size.y * share
	var k := cloth.size.x / weaving.size().x
	for i in weaving.count():
		var box := panel_rect(i)
		if finished[i]:
			_draw_panel(i, k, cloth.position.y + shown)
		else:
			_draw_threads(box)
	if plain:
		return
	var bar := Rect2(cloth.position - Vector2(12, BAR), Vector2(cloth.size.x + 24, BAR))
	if company:
		Drawings.llama_beside(self, llama_rect())
	Drawings.bar(self, bar)
	bar.position.y = cloth.position.y + shown
	if is_unrolling():
		# The roll gets thinner as the cloth comes out of it.
		bar = bar.grow_individual(0, 0, 0, 50.0 * (1.0 - share))
	Drawings.bar(self, bar)


func _draw_panel(index: int, k: float, bottom: float) -> void:
	var corner := Vector2i(index % weaving.cols, index / weaving.cols) * weaving.n
	var box := panel_rect(index)
	box.size.y = minf(box.size.y, bottom - box.position.y)
	if box.size.y <= 0.0:
		return
	for y in weaving.n:
		var top := box.position.y + y * k
		if top >= box.end.y:
			break
		# A hair taller, so no seam shows between rows.
		var tall := minf(k + 0.6, box.end.y - top)
		var x := 0
		while x < weaving.n:
			var ink := weaving.colour(corner.x + x, corner.y + y)
			var from := x
			while x < weaving.n and weaving.colour(corner.x + x, corner.y + y) == ink:
				x += 1
			draw_rect(Rect2(box.position.x + from * k, top, (x - from) * k, tall), ink)
	if not plain:
		Drawings.weave(self, box, weaving.n)


func _draw_threads(box: Rect2) -> void:
	draw_rect(box, Drawings.BARE)
	var lines := 6 if plain else 18
	for i in lines:
		var x := box.position.x + box.size.x * (i + 0.5) / lines
		draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Drawings.WARP, 2.0)
	if plain:
		return
	draw_rect(box.grow(-1), Color(Drawings.INK, 0.5), false, 2.0)
	var index := roundi((box.position.y - cloth_rect().position.y) / box.size.y) * weaving.cols
	index += roundi((box.position.x - cloth_rect().position.x) / box.size.x)
	if index == next:
		draw_rect(box.grow(-6), Drawings.ACCENT, false, 6.0)
	var font_size := int(box.size.x * 0.24)
	Drawings.number(self, box.get_center(), str(index + 1), font_size, Drawings.INK)
	if index < begun.size() and begun[index]:
		draw_circle(
			box.get_center() + Vector2(0, box.size.y * 0.27), 9.0, Drawings.ACCENT, true, -1, true
		)
