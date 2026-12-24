extends RefCounted
## The gameplay clip's script: the last panel of the fox, half woven. The rest goes in row by row, each a
## finger's stroke; the panel takes its colours, and the whole cloth unrolls. Nothing is random.

const WEAVING := 8
const PANEL := 2
## Rows already woven when the clip starts.
const START_ROWS := 2
## Seconds: the first stroke, between the cells of one, and before the next.
const FIRST_AT := 0.9
const CELL_EVERY := 0.07
const STROKE_EVERY := 0.42
## Looking at the whole cloth, once it has unrolled.
const LOOK := 2.2
const LENGTH := 16.0
const CAPTIONS: Array[Dictionary] = [
	{
		"from": 0.3,
		"to": 4.0,
		"es": "Los números dicen qué tejer",
		"en": "The numbers say what to weave"
	},
	{"from": 4.3, "to": 8.0, "es": "Cada paño es un pedazo", "en": "Each panel is one piece"},
]


static func patch() -> Patch:
	return Weavings.all()[WEAVING].panel(PANEL)


## The woven cells of the first rows.
static func start_cells() -> PackedInt32Array:
	var p := patch()
	var out := PackedInt32Array()
	for cell in START_ROWS * p.n:
		if p.is_woven(cell):
			out.append(cell)
	return out


## The finger: {"at", "what" (press, drag, lift), "cell"}, in order.
static func moves() -> Array[Dictionary]:
	var p := patch()
	var out: Array[Dictionary] = []
	var at := FIRST_AT
	for y in range(START_ROWS, p.n):
		var down := false
		for x in p.n + 1:
			var cell := y * p.n + x
			if x < p.n and p.is_woven(cell):
				out.append({"at": at, "what": &"drag" if down else &"press", "cell": cell})
				at += CELL_EVERY
				down = true
			elif down:
				out.append({"at": at, "what": &"lift", "cell": -1})
				at += STROKE_EVERY
				down = false
	return out


## The caption on screen at time t; {} between captions.
static func caption_at(t: float) -> Dictionary:
	for c: Dictionary in CAPTIONS:
		if t >= float(c.from) and t < float(c.to):
			return c
	return {}
