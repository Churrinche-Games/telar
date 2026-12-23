class_name GameStore
extends RefCounted
## Everything Telar keeps between sessions, in one versioned file: the panels finished, the ones
## half done, the cloths already unrolled, and the settings. A panel is "<weaving>/<number>".

const VERSION := 1
const DEFAULT_SETTINGS := {"language": "", "music": true, "effects": true, "muted": false}

var _store: SaveStore
var _solved := {}
var _boards := {}
var _settings: Dictionary


func _init(path: String = "user://telar.json") -> void:
	_store = SaveStore.new(path, VERSION)
	var data := _store.load_data({})
	if data.get("solved") is Array:
		for id: Variant in data.solved:
			_solved[str(id)] = true
	if data.get("boards") is Dictionary:
		for id: Variant in data.boards:
			if data.boards[id] is String:
				_boards[str(id)] = data.boards[id]
	_settings = DEFAULT_SETTINGS.duplicate()
	var saved: Variant = data.get("settings")
	for key: String in DEFAULT_SETTINGS:
		if saved is Dictionary and typeof(saved.get(key)) == typeof(DEFAULT_SETTINGS[key]):
			_settings[key] = saved[key]


static func id(weaving: int, panel: int) -> String:
	return "%s/%d" % [Weavings.all()[weaving].id, panel]


func is_solved(weaving: int, panel: int) -> bool:
	return _solved.has(id(weaving, panel))


func solve(weaving: int, panel: int) -> void:
	_solved[id(weaving, panel)] = true
	_boards.erase(id(weaving, panel))
	_save()


## 1 for each finished panel.
func solved_panels(weaving: int) -> PackedByteArray:
	var out := PackedByteArray()
	for i in Weavings.all()[weaving].count():
		out.append(1 if is_solved(weaving, i) else 0)
	return out


func is_finished(weaving: int) -> bool:
	return not solved_panels(weaving).has(0)


## The first is always open; each of the others, once the one before is finished.
func is_open(weaving: int) -> bool:
	return weaving == 0 or is_finished(weaving - 1)


## The weaving on the loom: the first that isn't finished, or the last one.
func current() -> int:
	for i in Weavings.all().size():
		if not is_finished(i):
			return i
	return Weavings.all().size() - 1


func is_all_done() -> bool:
	return is_finished(Weavings.all().size() - 1) and is_finished(current())


## The panel to go on with: one half done, or the first that isn't finished; -1 without any.
func next_panel(weaving: int) -> int:
	for i in Weavings.all()[weaving].count():
		if progress(weaving, i) and not is_solved(weaving, i):
			return i
	return solved_panels(weaving).find(0)


func progress(weaving: int, panel: int) -> String:
	return _boards.get(id(weaving, panel), "")


## An empty text forgets it.
func save_progress(weaving: int, panel: int, marks: String) -> void:
	if marks:
		_boards[id(weaving, panel)] = marks
	else:
		_boards.erase(id(weaving, panel))
	_save()


func settings() -> Dictionary:
	return _settings.duplicate()


func set_setting(key: String, value: Variant) -> void:
	_settings[key] = value
	_save()


func _save() -> void:
	var err := _store.save_data(
		{"solved": _solved.keys(), "boards": _boards, "settings": _settings}
	)
	if err != OK:
		push_warning("Telar: could not save (%s)" % error_string(err))
