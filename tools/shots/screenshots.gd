extends SceneTree
## Every screen as a PNG, for reviews. Needs a window (no --headless):
##   $GODOT --path . -s tools/shots/screenshots.gd -- <out_dir> <es|en> [WxH ...]

const BASE := Vector2(720, 1280)
const SCENES: Array[StringName] = [
	&"first",
	&"lesson",
	&"small",
	&"half",
	&"broken",
	&"hint",
	&"coloured",
	&"win",
	&"loom",
	&"unroll",
	&"cloth",
	&"loom_square"
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sizes: Array[Vector2i] = []
	for a in args.slice(2):
		sizes.append(Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1))))
	if sizes.is_empty():
		sizes = [Vector2i(720, 1280)]
	DirAccess.make_dir_recursive_absolute(args[0])
	_run.call_deferred(args[0], args[1], sizes)


func _run(out: String, language: String, sizes: Array[Vector2i]) -> void:
	for px in sizes:
		for i in SCENES.size():
			var image := await _shot(px, language, SCENES[i])
			image.convert(Image.FORMAT_RGB8)
			image.save_png(out.path_join("%dx%d-%02d-%s.png" % [px.x, px.y, i + 1, SCENES[i]]))
	quit()


func _shot(px: Vector2i, language: String, scene: StringName) -> Image:
	var path := "user://shots/%s_%d.json" % [language, px.x]
	DirAccess.remove_absolute(path)
	var store := GameStore.new(path)
	store.set_setting("language", language)
	if not scene in [&"first", &"lesson"]:
		for w in 8:
			for i in Weavings.all()[w].count():
				if w < 7 or w == 7 and i in [0, 2, 3]:
					store.solve(w, i)
	if scene in [&"unroll", &"cloth"]:
		for i in 6:
			store.solve(7, i)
	var view := SubViewport.new()
	view.size = px
	var scale := minf(px.x / BASE.x, px.y / BASE.y)
	view.size_2d_override = Vector2i((Vector2(px) / scale).round())
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var app: App = load("res://src/screen/app.tscn").instantiate()
	app.store_path = path
	app.store_override = &"play"
	view.add_child(app)
	for i in 3:
		await process_frame
	_act(app, scene)
	for i in 6:
		await process_frame
	var image := view.get_texture().get_image()
	view.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	return image


func _act(app: App, scene: StringName) -> void:
	match scene:
		&"lesson":
			for cell in 5:
				app.play_page().tap(cell)
			for cell in [7, 12, 17, 22]:
				app.play_page().tap(cell)
		&"half", &"broken", &"hint", &"coloured", &"win":
			app.open_panel(7, 1 if scene != &"half" else 5)
			var s := app.play_page().state()
			var most := 45 if scene in [&"half", &"broken", &"hint"] else 100
			for cell in most:
				if s.patch.is_woven(cell):
					app.play_page().tap(cell)
				elif cell % 3 == 0:
					app.play_page().tap(cell, PlayState.OUT)
			if scene == &"broken":
				app.play_page().tap(90, PlayState.WOVEN)
				app.play_page().tap(92, PlayState.WOVEN)
				app.play_page().tap(94, PlayState.WOVEN)
				app.play_page().tap(96, PlayState.WOVEN)
				app.play_page().tap(98, PlayState.WOVEN)
			if scene == &"hint":
				app.play_page().press_hint()
			if scene == &"coloured":
				app.play_page().board().set_process(false)
				app.play_page().board().advance(0.6)
			if scene == &"win":
				app.play_page().board().advance(2.0)
		&"small":
			app._store = _without(app, "condor/3")
			app.open_panel(2, 3)
			for cell in 30:
				if app.play_page().state().patch.is_woven(cell):
					app.play_page().tap(cell)
		&"unroll":
			app.show_cloth(7, true)
			app.cloth_page().cloth().set_process(false)
			app.cloth_page().cloth().advance(1.6)
		&"loom_square":
			for w in range(7, 9):
				for i in Weavings.all()[w].count():
					app._store.solve(w, i)
			app._store.solve(9, 4)
			app.show_home()
		&"cloth":
			app.show_cloth(7)


func _without(app: App, id: String) -> GameStore:
	app._store._solved.erase(id)
	return app._store
