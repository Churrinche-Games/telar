class_name BoardView
extends Control
## A panel being played: its numbers, its cells, and the finger on them.

signal pressed(cell: int)
signal dragged(cell: int)
signal released
## The finished panel has taken its colours.
signal coloured

const MAX_CELL := 104.0
const GAP := 10.0
## Seconds to colour the whole panel.
const COLOUR_TIME := 1.0

var locked := false
## The cells a lesson or a hint lights up.
var lit := PackedInt32Array():
	set(value):
		lit = value
		_over.queue_redraw()
## What a hint would put in the lit cells, one mark each; empty without a hint.
var preview := PackedByteArray()
## The line a hint looks at, as (axis, index); axis -1 without one.
var lit_line := Vector2i(-1, -1)
## For the keyboard; -1 while it isn't used.
var cursor := -1:
	set(value):
		cursor = value
		_over.queue_redraw()

var _state: PlayState
var _weaving: Weaving
## Where the panel starts in the picture.
var _corner: Vector2i
var _cell := 40.0
var _board := Rect2()
## The room for the numbers, left of the board and above it.
var _gutter := Vector2.ZERO
var _touched := -1
var _colour := -1.0
var _clock := 0.0
## What the marks look like now, worked out once per change.
var _shown := PackedByteArray()
var _placed: Array[Array] = [[], []]
var _broken: Array[Array] = [[], []]
## What pulses goes on top, so the board isn't drawn again every frame.
var _over := Control.new()


func _init() -> void:
	Drawings.prepare(self)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)


func setup(state: PlayState, weaving: Weaving, panel: int) -> void:
	_state = state
	_weaving = weaving
	_corner = Vector2i(panel % weaving.cols, panel / weaving.cols) * weaving.n
	resized.connect(_arrange)
	refresh()


## How tall it is at this width, with cells no taller than fit in `most`.
func height_for(width: float, most: float) -> float:
	_measure(Vector2(width, most))
	return _board.end.y


func cell_size() -> float:
	return _cell


func cell_rect(cell: int) -> Rect2:
	var at := Vector2(cell % _state.patch.n, cell / _state.patch.n)
	return Rect2(_board.position + at * _cell, Vector2(_cell, _cell))


## Behind a line's numbers, as wide as the line and up to the board.
func band(axis: int, index: int) -> Rect2:
	var at := _cell * index
	if axis == Patch.COLUMN:
		return Rect2(_board.position + Vector2(at, -_gutter.y), Vector2(_cell, _gutter.y))
	return Rect2(_board.position + Vector2(-_gutter.x, at), Vector2(_gutter.x, _cell))


func refresh() -> void:
	_shown.clear()
	for cell in _state.marks.size():
		_shown.append(_state.shown(cell))
	for axis in 2:
		_placed[axis].clear()
		_broken[axis].clear()
		for i in _state.patch.n:
			_placed[axis].append(_state.placed(axis, i))
			_broken[axis].append(_state.is_broken(axis, i))
	queue_redraw()


func is_colouring() -> bool:
	return _colour >= 0.0 and _colour < COLOUR_TIME


func colour(at_once: bool) -> void:
	_colour = COLOUR_TIME if at_once else 0.0
	queue_redraw()
	if at_once:
		coloured.emit()


func advance(dt: float) -> void:
	_clock += dt
	if is_colouring():
		_colour += dt
		if _colour >= COLOUR_TIME:
			coloured.emit()
		queue_redraw()
	elif not lit.is_empty():
		_over.queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


# --- layout ---------------------------------------------------------------------------------------


func _arrange() -> void:
	_measure(size)
	queue_redraw()


func _measure(room: Vector2) -> void:
	var n := _state.patch.n
	var across := _state.patch.widest(Patch.ROW)
	var down := _state.patch.widest(Patch.COLUMN)
	# A number takes a share of a cell, so both grow together.
	var share := 0.62
	_cell = minf((room.x - GAP * 2) / (n + across * share), (room.y - GAP * 2) / (n + down * share))
	_cell = floorf(clampf(_cell, 8.0, MAX_CELL))
	_gutter = Vector2(across, down) * _cell * share + Vector2(GAP, GAP)
	var side := _cell * n
	var left := maxf(0.0, (room.x - _gutter.x - side - GAP) / 2.0)
	_board = Rect2(Vector2(left, 0) + _gutter, Vector2(side, side))


# --- touches --------------------------------------------------------------------------------------


func _cell_at(at: Vector2) -> int:
	var spot := ((at - _board.position) / _cell).floor()
	var n := _state.patch.n
	if spot.x < 0 or spot.y < 0 or spot.x >= n or spot.y >= n:
		return -1
	return int(spot.y) * n + int(spot.x)


func press(at: Vector2) -> void:
	var cell := _cell_at(at)
	if locked or cell < 0:
		return
	cursor = -1
	_touched = cell
	pressed.emit(cell)
	queue_redraw()


## Outside the board it goes on along the edge.
func drag(at: Vector2) -> void:
	if _touched < 0 or locked:
		return
	var inside := at.clamp(_board.position, _board.end - Vector2.ONE)
	var cell := _cell_at(inside)
	if cell >= 0 and cell != _touched:
		_touched = cell
		dragged.emit(cell)
		queue_redraw()


func release() -> void:
	if _touched >= 0:
		_touched = -1
		released.emit()
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Touches arrive as the mouse too (emulated from the first finger), so one path is enough.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(event.position)
		else:
			release()
	elif event is InputEventMouseMotion:
		drag(event.position)


# --- drawing --------------------------------------------------------------------------------------


func _draw() -> void:
	var p := _state.patch
	var shown_colour := maxf(0.0, _colour) / COLOUR_TIME
	for cell in p.n * p.n:
		var box := cell_rect(cell)
		var spot := Vector2i(cell % p.n, cell / p.n)
		# The shuttle goes row by row, left to right.
		if _colour >= 0.0 and float(cell + 1) / (p.n * p.n) <= shown_colour:
			Drawings.woven(self, box, _weaving.colour(_corner.x + spot.x, _corner.y + spot.y))
			continue
		match _shown[cell]:
			PlayState.WOVEN:
				Drawings.woven(self, box, Drawings.INK)
				# So that dark neighbours can still be counted.
				draw_rect(box.grow(-1.5), Color(Drawings.PAPER, 0.3), false, 1.5)
			PlayState.OUT:
				Drawings.bare(self, box)
				Drawings.cross(self, box, _state.marks[cell] == PlayState.OUT)
			_:
				Drawings.bare(self, box)
	Drawings.grid(self, _board, p.n)
	for axis in 2:
		for i in p.n:
			# Every other line has a band, to follow it from its numbers.
			if i % 2 == 0:
				draw_rect(band(axis, i), Color(Drawings.WARP, 0.4))
			if _touched >= 0 and i == (_touched / p.n if axis == Patch.ROW else _touched % p.n):
				# The finger's own row and column stand out.
				draw_rect(_whole_line(axis, i), Color(Drawings.ACCENT, 0.22))
			_draw_clue(axis, i)


func _draw_over() -> void:
	if lit_line.x >= 0:
		_draw_lit_line()
	for i in lit.size():
		var box := cell_rect(lit[i])
		if i < preview.size():
			Drawings.ghost(_over, box, preview[i])
		Drawings.ring(_over, box, 0.5 + 0.5 * sin(_clock * 4.0))
	if cursor >= 0:
		Drawings.cursor(_over, cell_rect(cursor))


## A frame around the whole line and its numbers: the hint says "this row".
func _draw_lit_line() -> void:
	var box := _whole_line(lit_line.x, lit_line.y)
	_over.draw_rect(box, Color(Drawings.ACCENT, 0.13))
	_over.draw_rect(box, Drawings.ACCENT, false, 4.0)


## From its numbers to the far edge.
func _whole_line(axis: int, index: int) -> Rect2:
	var line := band(axis, index)
	line.size += Vector2(_board.size.x, 0) if axis == Patch.ROW else Vector2(0, _board.size.y)
	return line


func _draw_clue(axis: int, index: int) -> void:
	var p := _state.patch
	var clue: PackedInt32Array = p.clues[axis][index]
	var numbers := clue if not clue.is_empty() else PackedInt32Array([0])
	var placed: PackedByteArray = _placed[axis][index]
	var broken: bool = _broken[axis][index]
	var step := _cell * 0.62
	var font_size := int(_cell * 0.56)
	var along := _board.position + Vector2(_cell, _cell) * (index + 0.5)
	for k in numbers.size():
		var back := (numbers.size() - k - 0.5) * step + GAP * 0.6
		var at := Vector2(_board.position.x - back, along.y)
		if axis == Patch.COLUMN:
			at = Vector2(along.x, _board.position.y - back)
		var ink := Drawings.INK
		if broken:
			ink = Drawings.ERROR
		elif clue.is_empty() or placed[k]:
			ink = Color(Drawings.INK, 0.35)
		Drawings.number(self, at, str(numbers[k]), font_size, ink)
	if broken:
		# Not only the colour: a line under the numbers.
		var length := step * numbers.size()
		if axis == Patch.ROW:
			var y := along.y + font_size * 0.52
			var x := _board.position.x - GAP * 0.6
			draw_line(Vector2(x - length, y), Vector2(x, y), Drawings.ERROR, 4.0)
		else:
			var x := along.x + font_size * 0.45
			var y := _board.position.y - GAP * 0.6
			draw_line(Vector2(x, y - length), Vector2(x, y), Drawings.ERROR, 4.0)
