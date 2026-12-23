extends GutTest
## Shared setup and helpers for the screen tests (not a test file itself).

const SIZES: Array[Vector2i] = [
	Vector2i(720, 1280), Vector2i(1080, 2400), Vector2i(960, 1280), Vector2i(2276, 1280)
]

## One per process, so test files can run side by side.
static var path := "user://test_screen/%d.json" % OS.get_process_id()


func before_each() -> void:
	for f in ["", ".tmp", ".broken"]:
		DirAccess.remove_absolute(path + f)
	GameStore.new(path).set_setting("language", "en")


func after_each() -> void:
	DirAccess.remove_absolute(path)
	TranslationServer.set_locale("en")


## The first `count` weavings finished.
func _finish_weavings(count: int) -> void:
	var store := GameStore.new(path)
	for w in count:
		for i in Weavings.all()[w].count():
			store.solve(w, i)


func _app(size := Vector2i(720, 1280), build: StringName = &"play") -> App:
	var viewport: SubViewport = autofree(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	var app: App = load("res://src/screen/app.tscn").instantiate()
	app.store_path = path
	app.store_override = build
	app.instant_win = true
	viewport.add_child(app)
	return app


func _solve(app: App) -> void:
	var page := app.play_page()
	for cell in page.state().marks.size():
		if page.state().patch.is_woven(cell) and page.state().marks[cell] != PlayState.WOVEN:
			page.tap(cell, PlayState.WOVEN)


func _button(node: Node, text: String) -> Button:
	for b: Button in node.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func _press(node: Node, text: String) -> void:
	var b := _button(node, text)
	assert_not_null(b, "a button that says '%s'" % text)
	if b:
		b.pressed.emit()


func _texts(node: Node) -> String:
	var out := PackedStringArray()
	for child in node.find_children("*", "", true, false):
		if child is Label or child is Button:
			out.append(child.text)
	return "\n".join(out)
