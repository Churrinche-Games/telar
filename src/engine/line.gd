class_name Line
extends RefCounted
## One row or column: what its numbers allow. Cells are bits of an int, bit 0 the first cell.

const IMPOSSIBLE := Vector2i(-1, -1)

## [length, clue] to every way of placing its groups. Few and small: at most 84 for ten cells.
static var _places := {}


## The lengths of the groups of ones.
static func clue_of(mask: int, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var run := 0
	for i in n + 1:
		if i < n and mask >> i & 1:
			run += 1
		elif run > 0:
			out.append(run)
			run = 0
	return out


static func places(n: int, clue: PackedInt32Array) -> PackedInt32Array:
	var key := [n, clue]
	if not _places.has(key):
		var out := PackedInt32Array()
		_place(n, clue, 0, 0, 0, out)
		_places[key] = out
	return _places[key]


## The cells every placement that agrees with the marks weaves (x) and leaves bare (y).
static func solve(n: int, clue: PackedInt32Array, woven: int, out: int) -> Vector2i:
	var all := (1 << n) - 1
	var always := all
	var never := all
	var any := false
	for mask in places(n, clue):
		if mask & out == 0 and woven & ~mask == 0:
			any = true
			always &= mask
			never &= ~mask
	return Vector2i(always, never) if any else IMPOSSIBLE


## For each group, 1 when the marks leave it a single place and it's all woven there.
static func placed(n: int, clue: PackedInt32Array, woven: int, out: int) -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(clue.size())
	var spans: Array[PackedInt32Array] = []
	for mask in places(n, clue):
		if mask & out == 0 and woven & ~mask == 0:
			spans.append(_starts(mask, n))
	if spans.is_empty():
		return result
	for g in clue.size():
		var start := spans[0][g]
		var cells := ((1 << clue[g]) - 1) << start
		var one := spans.all(func(s: PackedInt32Array) -> bool: return s[g] == start)
		result[g] = 1 if one and cells & ~woven == 0 else 0
	return result


static func _place(
	n: int, clue: PackedInt32Array, group: int, from: int, mask: int, out: PackedInt32Array
) -> void:
	if group == clue.size():
		out.append(mask)
		return
	var need := clue.size() - group - 1
	for g in range(group, clue.size()):
		need += clue[g]
	for at in range(from, n - need + 1):
		var cells := ((1 << clue[group]) - 1) << at
		_place(n, clue, group + 1, at + clue[group] + 1, mask | cells, out)


static func _starts(mask: int, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in n:
		if mask >> i & 1 and (i == 0 or not (mask >> (i - 1) & 1)):
			out.append(i)
	return out
