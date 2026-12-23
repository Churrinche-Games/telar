class_name Weaving
extends RefCounted
## One cloth: a big picture cut into square panels, and its colours.

var id: String
var cols: int
var rows: int
## Cells along a panel's side.
var n: int
## The picture, a letter per cell, "." for bare.
var art: PackedStringArray
## Letter to colour, "." included.
var inks := {}


static func from_dict(data: Dictionary) -> Weaving:
	var w := Weaving.new()
	w.id = data.id
	w.cols = int(data.cols)
	w.rows = int(data.rows)
	w.n = int(data.n)
	w.art = PackedStringArray(data.art)
	for letter: String in data.inks:
		w.inks[letter] = Color(data.inks[letter])
	return w


func count() -> int:
	return cols * rows


## Its size in cells.
func size() -> Vector2i:
	return Vector2i(cols, rows) * n


func panel(index: int) -> Patch:
	var lines := PackedStringArray()
	for y in n:
		lines.append(art[index / cols * n + y].substr(index % cols * n, n))
	return Patch.make(lines)


func colour(x: int, y: int) -> Color:
	return inks[art[y][x]]
