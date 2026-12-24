extends SceneTree
## Store screenshots: the game's scenes at the stores' sizes, in one language.
##   $GODOT --path . -s tools/shots/screenshots.gd -- <out_dir> <es|en> [WxH ...] [--all]
## Writes <out_dir>/<store lang>-<W>x<H>-<n>-<scene>.png: the store language is the folder's name
## (es-419, en-US) and n the scene's place in the store, from 1. With --all, also the scenes that
## don't go in the stores (for reviews). Needs a window (no --headless).

const BASE := Vector2(720, 1280)
## In the order they go in the stores.
const SCENES: Array[StringName] = [&"cloth", &"half", &"loom", &"win", &"lesson"]
const EXTRA: Array[StringName] = [
	&"first", &"small", &"broken", &"hint", &"coloured", &"unroll", &"loom_square"
]
## Phone 9:16 (also Play's tablet slots), a tall phone at Play's 2:1 limit, a 4:3 tablet in
## portrait (the game is portrait-locked), and a 16:9 desktop window.
const SIZES: Array[Vector2i] = [
	Vector2i(1080, 1920), Vector2i(1080, 2160), Vector2i(1536, 2048), Vector2i(1920, 1080)
]
## One save per language, so two runs can go side by side.
var _path: String


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sizes: Array[Vector2i] = []
	var scenes := SCENES.duplicate()
	for a in args.slice(2):
		if a == "--all":
			scenes.append_array(EXTRA)
			continue
		sizes.append(Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1))))
	if sizes.is_empty():
		sizes = SIZES
	_path = "user://shots/store_%s.json" % args[1]
	DirAccess.make_dir_recursive_absolute(args[0])
	_run.call_deferred(args[0], args[1], sizes, scenes)


func _run(out: String, language: String, sizes: Array[Vector2i], scenes: Array[StringName]) -> void:
	for px in sizes:
		for i in scenes.size():
			var image := await _shot(px, language, scenes[i])
			image.convert(Image.FORMAT_RGB8)
			var file := "%s-%dx%d-%d-%s.png" % [out.get_file(), px.x, px.y, i + 1, scenes[i]]
			image.save_png(out.path_join(file))
	quit()


func _shot(px: Vector2i, language: String, scene: StringName) -> Image:
	var path := _path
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
			app.show_cloth(6)


func _without(app: App, id: String) -> GameStore:
	app._store._solved.erase(id)
	return app._store
