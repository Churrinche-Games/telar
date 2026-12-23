class_name Weavings
extends RefCounted
## Every weaving, in order. The file is made by tools/weavings/build_weavings.gd from the pictures
## beside it.

const FILE := "res://src/weavings/weavings.json"

static var _all: Array[Weaving] = []


static func all() -> Array[Weaving]:
	if _all.is_empty():
		for data: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(FILE)):
			_all.append(Weaving.from_dict(data))
	return _all
