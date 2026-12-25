extends RefCounted
## The gameplay clip's script: the last panel of the fox, from nothing. The finger works it out as a
## person would, in the order of the game's hints: a row that says 10, the columns it settles, and so on.
## The first lines go slowly enough to follow. Then the panel takes its colours, and the whole cloth
## unrolls. Nothing is random.

const WEAVING := 8
const PANEL := 4
const FIRST_AT := 0.9
## Lines at the slow pace; the rest go quickly.
const SLOW_LINES := 4
## Seconds, slow and quick: on the first cell, with its line lit; between cells; before the next stroke
## of the line; before the next line.
const HOLD: Array[float] = [0.3, 0.1]
const CELL_EVERY: Array[float] = [0.07, 0.05]
const STROKE_EVERY: Array[float] = [0.2, 0.12]
const LINE_EVERY: Array[float] = [0.45, 0.16]
## Looking at the whole cloth, once it has unrolled.
const LOOK := 2.2
const LENGTH := 17.5
const CAPTIONS: Array[Dictionary] = [
	{
		"from": 0.3,
		"to": 4.0,
		"es": "Los números dicen qué tejer",
		"en": "Numbers say what to weave"
	},
	{"from": 4.3, "to": 8.0, "es": "Cada línea ayuda a la otra", "en": "Each line helps the next"},
]


static func patch() -> Patch:
	return Weavings.all()[WEAVING].panel(PANEL)


## The finger: {"at", "what" (press, drag, lift), "cell"}, in order.
static func moves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := FIRST_AT
	var known := PlayState.start(patch())
	var line := 0
	while not known.is_solved():
		var hint := known.hint()
		var strokes := _strokes(known, hint)
		for i in hint.cells.size():
			known.put(hint.cells[i], hint.marks[i])
		if strokes.is_empty():
			continue
		var pace := 0 if line < SLOW_LINES else 1
		for stroke in strokes:
			for k in stroke.size():
				out.append({"at": at, "what": &"drag" if k else &"press", "cell": stroke[k]})
				at += CELL_EVERY[pace] if k else HOLD[pace]
			out.append({"at": at, "what": &"lift", "cell": -1})
			at += STROKE_EVERY[pace]
		at += LINE_EVERY[pace] - STROKE_EVERY[pace]
		line += 1
	return out


## The hint's threads, as strokes along its line: over cells already woven, never over bare ones.
static func _strokes(known: PlayState, hint: Hint) -> Array[PackedInt32Array]:
	var p := known.patch
	var out: Array[PackedInt32Array] = []
	var stroke := PackedInt32Array()
	# Up to the last new cell: what's woven after it only counts if there's another one.
	var over := PackedInt32Array()
	for k in p.n + 1:
		var cell := p.cell(hint.axis, hint.index, k) if k < p.n else -1
		var place := hint.cells.find(cell)
		if place >= 0 and hint.marks[place] == PlayState.WOVEN:
			stroke.append_array(over)
			stroke.append(cell)
			over.clear()
		elif k < p.n and known.marks[cell] == PlayState.WOVEN:
			if not stroke.is_empty():
				over.append(cell)
		else:
			if not stroke.is_empty():
				out.append(stroke)
			stroke = PackedInt32Array()
			over.clear()
	return out


## The caption on screen at time t; {} between captions.
static func caption_at(t: float) -> Dictionary:
	for c: Dictionary in CAPTIONS:
		if t >= float(c.from) and t < float(c.to):
			return c
	return {}
