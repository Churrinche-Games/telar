class_name Patch
extends RefCounted
## One puzzle: a square of cells, each bare (".") or woven with a thread (a letter), and the numbers
## of its rows and columns.

const ROW := 0
const COLUMN := 1

var n: int
## One letter per cell, row by row.
var threads: String
## clues[axis][index]
var clues: Array[Array] = [[], []]

var _lines: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


static func make(rows: PackedStringArray) -> Patch:
	var p := Patch.new()
	p.n = rows.size()
	p.threads = "".join(rows)
	assert(p.threads.length() == p.n * p.n)
	for axis in 2:
		for i in p.n:
			var mask := 0
			for k in p.n:
				if p.is_woven(p.cell(axis, i, k)):
					mask |= 1 << k
			p._lines[axis].append(mask)
			p.clues[axis].append(Line.clue_of(mask, p.n))
	return p


func is_woven(at: int) -> bool:
	return threads[at] != "."


## The k-th cell of a row or column.
func cell(axis: int, index: int, k: int) -> int:
	return index * n + k if axis == ROW else k * n + index


## The solution of a line, as bits.
func line(axis: int, index: int) -> int:
	return _lines[axis][index]


## The most numbers a row (or column) has.
func widest(axis: int) -> int:
	var most := 1
	for clue: PackedInt32Array in clues[axis]:
		most = maxi(most, clue.size())
	return most


## How many passes over all the lines solve it, one line at a time; 0 if that isn't enough.
func passes() -> int:
	var woven: Array[PackedInt32Array] = [_zeros(), _zeros()]
	var out: Array[PackedInt32Array] = [_zeros(), _zeros()]
	var left := n * n
	var count := 0
	while left > 0:
		count += 1
		var before := left
		for axis in 2:
			for i in n:
				var found := Line.solve(n, clues[axis][i], woven[axis][i], out[axis][i])
				var fresh := found.x & ~woven[axis][i]
				var bare := found.y & ~out[axis][i]
				for k in n:
					if fresh >> k & 1:
						woven[axis][i] |= 1 << k
						woven[1 - axis][k] |= 1 << i
						left -= 1
					elif bare >> k & 1:
						out[axis][i] |= 1 << k
						out[1 - axis][k] |= 1 << i
						left -= 1
		if left == before:
			return 0
	return count


func _zeros() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(n)
	return out
