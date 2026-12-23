extends SceneTree
## Turns the pictures (tools/weavings/*.txt) into src/weavings/weavings.json, and says which panels
## would need guessing: $GODOT --headless --path . -s tools/weavings/build_weavings.gd
## With "-- --check" it only says whether the file is up to date.
## A picture's file: "panels <across>x<down> of <cells>", a line per colour ("." is the bare cloth),
## an empty line, and the picture, one letter per cell.

const FROM := "res://tools/weavings"


func _initialize() -> void:
	var out := []
	var bad := 0
	var files := Array(DirAccess.get_files_at(FROM)).filter(
		func(f: String) -> bool: return f.ends_with(".txt")
	)
	files.sort()
	for file: String in files:
		var data := _read(file)
		out.append(data)
		var w := Weaving.from_dict(data)
		var passes: Array[int] = []
		for i in w.count():
			passes.append(w.panel(i).passes())
		bad += passes.count(0)
		print("%-12s %dx%d of %d, passes %s" % [w.id, w.cols, w.rows, w.n, passes])
	var text := JSON.stringify(out, "\t") + "\n"
	if bad > 0:
		push_error("%d panels need guessing (0 passes)" % bad)
	elif "--check" in OS.get_cmdline_user_args():
		bad = 0 if FileAccess.get_file_as_string(Weavings.FILE) == text else 1
	else:
		var f := FileAccess.open(Weavings.FILE, FileAccess.WRITE)
		f.store_string(text)
	quit(1 if bad else 0)


func _read(file: String) -> Dictionary:
	var parts := FileAccess.get_file_as_string(FROM.path_join(file)).strip_edges().split("\n\n")
	var head := parts[0].split("\n")
	var layout := head[0].split(" ")
	var inks := {}
	for line in head.slice(1):
		inks[line[0]] = line.substr(2)
	return {
		"id": file.get_basename().substr(3),
		"cols": int(layout[1].get_slice("x", 0)),
		"rows": int(layout[1].get_slice("x", 1)),
		"n": int(layout[3]),
		"inks": inks,
		"art": Array(parts[1].split("\n")),
	}
