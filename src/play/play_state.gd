class_name PlayState
extends RefCounted
## A panel being played: the marks, strokes, undo and hints. Lines that already match their numbers
## show the rest of their cells crossed out; those crosses aren't marks and come and go by themselves.

const NONE := 0
const WOVEN := 1
const OUT := 2

var patch: Patch
var marks := PackedByteArray()

var _history: Array[PackedByteArray] = []
## The stroke under the finger: {"mark", "first", "last", "axis", "saved", "moved"}; empty without one.
var _stroke := {}


static func start(p: Patch) -> PlayState:
	var s := PlayState.new()
	s.patch = p
	s.marks.resize(p.n * p.n)
	return s


# --- marks ----------------------------------------------------------------------------------------


## A finger on a cell. An empty one is woven at once. Any other waits: if the finger moves on, the
## stroke goes on with that mark; if it lifts, it was a tap (see end). True if something changed.
func begin(cell: int) -> bool:
	var fresh := marks[cell] == NONE
	_stroke = {"first": cell, "last": cell, "axis": -1, "saved": fresh, "moved": fresh}
	if fresh:
		_remember()
		marks[cell] = WOVEN
	_stroke.mark = marks[cell]
	return fresh


## The finger went on to this cell. The stroke keeps to one row or column and never touches cells
## with the other mark. How many cells changed.
func extend(cell: int) -> int:
	if _stroke.is_empty() or is_solved():
		return 0
	var n := patch.n
	var first := Vector2i(_stroke.first % n, _stroke.first / n)
	var last := Vector2i(_stroke.last % n, _stroke.last / n)
	var to := Vector2i(cell % n, cell / n)
	if _stroke.axis < 0:
		if to == first:
			return 0
		var way := (to - first).abs()
		_stroke.axis = Patch.ROW if way.x >= way.y else Patch.COLUMN
	if _stroke.axis == Patch.ROW:
		to.y = first.y
	else:
		to.x = first.x
	if to != first:
		_stroke.moved = true
	var changed := 0
	while last != to:
		last += (to - last).sign()
		var at := last.y * n + last.x
		if shown(at) == NONE:
			if not _stroke.saved:
				_remember()
				_stroke.saved = true
			marks[at] = _stroke.mark
			changed += 1
	_stroke.last = last.y * n + last.x
	return changed


## The finger lifts. A tap on a woven cell crosses it out, and on a crossed one empties it. True if
## that changed something.
func end() -> bool:
	var was := _stroke
	_stroke = {}
	if was.is_empty() or was.moved:
		return false
	_remember()
	marks[was.first] = OUT if was.mark == WOVEN else NONE
	return true


## Sets a mark, or clears it if the cell has it already: for the keyboard.
func put(cell: int, mark: int) -> void:
	_remember()
	marks[cell] = NONE if marks[cell] == mark else mark


func undo() -> bool:
	if _history.is_empty():
		return false
	marks = _history.pop_back()
	_stroke = {}
	return true


func can_undo() -> bool:
	return not _history.is_empty()


func restart() -> void:
	marks.fill(NONE)
	_history.clear()
	_stroke = {}


func is_untouched() -> bool:
	return marks.count(NONE) == marks.size()


# --- lines ----------------------------------------------------------------------------------------


## What the player sees in a cell: their mark, or the cross of a line that is done.
func shown(cell: int) -> int:
	if marks[cell] != NONE:
		return marks[cell]
	var done := is_done(Patch.ROW, cell / patch.n) or is_done(Patch.COLUMN, cell % patch.n)
	return OUT if done else NONE


## The cells of a line with this mark, as bits. `with_crosses` counts those of finished lines.
func bits(axis: int, index: int, mark: int, with_crosses := false) -> int:
	var out := 0
	for k in patch.n:
		var cell := patch.cell(axis, index, k)
		if (shown(cell) if with_crosses else marks[cell]) == mark:
			out |= 1 << k
	return out


## The woven cells match the numbers.
func is_done(axis: int, index: int) -> bool:
	return Line.clue_of(bits(axis, index, WOVEN), patch.n) == patch.clues[axis][index]


func done_lines() -> int:
	var count := 0
	for axis in 2:
		for i in patch.n:
			count += 1 if is_done(axis, i) else 0
	return count


## The player's marks can't match the numbers any more.
func is_broken(axis: int, index: int) -> bool:
	var found := Line.solve(
		patch.n, patch.clues[axis][index], bits(axis, index, WOVEN), bits(axis, index, OUT)
	)
	return found == Line.IMPOSSIBLE


## 1 for each number whose place the marks leave settled.
func placed(axis: int, index: int) -> PackedByteArray:
	return Line.placed(
		patch.n,
		patch.clues[axis][index],
		bits(axis, index, WOVEN, true),
		bits(axis, index, OUT, true)
	)


func is_solved() -> bool:
	return done_lines() == patch.n * 2


# --- hints ----------------------------------------------------------------------------------------


## The wrong marks if there are any; if not, the easiest line that gives something new. Null once
## solved.
func hint() -> Hint:
	if is_solved():
		return null
	var wrong := Hint.new()
	for cell in marks.size():
		if marks[cell] != NONE and (marks[cell] == WOVEN) != patch.is_woven(cell):
			wrong.cells.append(cell)
			wrong.marks.append(NONE)
	if not wrong.cells.is_empty():
		wrong.text_key = "HINT_WRONG"
		return wrong
	var best: Hint
	var best_rank := 0
	for axis in 2:
		for i in patch.n:
			var h := _line_hint(axis, i)
			if h == null:
				continue
			# The easiest reason first, then the one that gives more.
			var rank := _ease(h.text_key) * 100 - h.cells.size()
			if best == null or rank < best_rank:
				best = h
				best_rank = rank
	return best


## What the player still has to do of a hint, as places in its lists.
func left_of(h: Hint) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in h.cells.size():
		var cell := h.cells[i]
		var done := shown(cell) == h.marks[i]
		if h.marks[i] == NONE:
			done = marks[cell] == NONE or (marks[cell] == WOVEN) == patch.is_woven(cell)
		if not done:
			out.append(i)
	return out


func _line_hint(axis: int, index: int) -> Hint:
	var n := patch.n
	var clue: PackedInt32Array = patch.clues[axis][index]
	var woven := bits(axis, index, WOVEN, true)
	var out := bits(axis, index, OUT, true)
	var found := Line.solve(n, clue, woven, out)
	if found == Line.IMPOSSIBLE:
		return null
	var fresh := found.x & ~woven
	var bare := found.y & ~out
	if fresh | bare == 0:
		return null
	var h := Hint.new()
	h.axis = axis
	h.index = index
	for k in n:
		if (fresh | bare) >> k & 1:
			h.cells.append(patch.cell(axis, index, k))
			h.marks.append(WOVEN if fresh >> k & 1 else OUT)
	var length := clue.size() - 1
	for group in clue:
		length += group
	if length == n:
		h.text_key = "HINT_FITS"
	elif woven | out == 0:
		h.text_key = "HINT_OVERLAP" if clue.size() == 1 else "HINT_TIGHT"
		h.number = clue[0]
	elif fresh == 0:
		h.text_key = "HINT_FAR"
	else:
		h.text_key = "HINT_LINE"
	if axis == Patch.COLUMN:
		h.text_key += "_COLUMN"
	return h


static func _ease(text_key: String) -> int:
	return ["HINT_FITS", "HINT_OVERLAP", "HINT_TIGHT", "HINT_LINE", "HINT_FAR"].find(
		text_key.trim_suffix("_COLUMN")
	)


# --- saving ---------------------------------------------------------------------------------------


## A digit per cell.
func to_text() -> String:
	var out := ""
	for mark in marks:
		out += str(mark)
	return out


## Undo isn't kept. A text that isn't this panel's gives a fresh start.
static func from_text(p: Patch, text: String) -> PlayState:
	var s := PlayState.start(p)
	if text.length() != p.n * p.n:
		return s
	for i in text.length():
		var mark := "012".find(text[i])
		if mark < 0:
			return PlayState.start(p)
		s.marks[i] = mark
	return s


func _remember() -> void:
	_history.append(marks.duplicate())
