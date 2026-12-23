class_name Lesson
extends RefCounted
## The first weaving teaches, a step at a time: some cells light up, the text says why, and the step
## is over when they have their marks. The board stays free: what the player does on their own counts.

## For each panel of the first weaving: the cells ("row" or "col", line, from, to), their mark, and
## the text's key, LESSON_<panel>_<step>. LESSON_<panel>_END follows until the panel is finished.
const STEPS: Array[Array] = [
	[
		["row", 0, 0, 4, PlayState.WOVEN],
		["col", 2, 0, 4, PlayState.WOVEN],
		["col", 1, 2, 4, PlayState.WOVEN],
		["row", 2, 0, 0, PlayState.WOVEN],
	],
	[
		["row", 0, 0, 4, PlayState.WOVEN],
		["col", 2, 1, 2, PlayState.WOVEN],
	],
	[
		["row", 0, 1, 3, PlayState.WOVEN],
	],
	[
		["col", 1, 0, 4, PlayState.WOVEN],
		["row", 2, 4, 4, PlayState.OUT],
	],
]


## The step the player is on; past the last one when they're done. -1 for panels without a lesson.
static func step(weaving: int, panel: int, state: PlayState) -> int:
	if weaving != 0:
		return -1
	for i in STEPS[panel].size():
		for cell in cells(panel, i, state.patch):
			if state.shown(cell) != mark(panel, i):
				return i
	return STEPS[panel].size()


static func cells(panel: int, index: int, patch: Patch) -> PackedInt32Array:
	var out := PackedInt32Array()
	if index < 0 or index >= STEPS[panel].size():
		return out
	var s: Array = STEPS[panel][index]
	for k in range(s[2], s[3] + 1):
		out.append(patch.cell(Patch.ROW if s[0] == "row" else Patch.COLUMN, s[1], k))
	return out


## A step as a hint: only the cells it still needs. Null without a step.
static func as_hint(panel: int, index: int, state: PlayState) -> Hint:
	if index < 0 or index >= STEPS[panel].size():
		return null
	var h := Hint.new()
	h.text_key = text_key(panel, index)
	for cell in cells(panel, index, state.patch):
		if state.shown(cell) != mark(panel, index):
			h.cells.append(cell)
			h.marks.append(mark(panel, index))
	return h


static func mark(panel: int, index: int) -> int:
	return STEPS[panel][index][4]


static func text_key(panel: int, index: int) -> String:
	if index >= STEPS[panel].size():
		return "LESSON_%d_END" % (panel + 1)
	return "LESSON_%d_%d" % [panel + 1, index + 1]
