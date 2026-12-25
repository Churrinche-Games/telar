extends Node
## Plays the gameplay clip (clip_plan.gd) on the real game, for Godot's Movie Maker:
##   godot --path . --write-movie out.avi --fixed-fps 30 --resolution 1080x1920 \
##     res://tools/clip/clip.tscn -- <es|en>
## Time is counted in frames' deltas, which Movie Maker fixes, so every run is the same.
## Lives in tools/, which the export presets leave out.

const Plan := preload("res://tools/clip/clip_plan.gd")
const DIR := "user://clip"
## Where the caption card sits (canvas pixels).
const TOP_Y := 24.0

var _lang := "es"
var _time := 0.0
var _next := 0
var _moves := Plan.moves()
var _app: App
var _caption: Label


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_lang = args[0]
	var path := _fresh_store()
	_app = load("res://src/screen/app.tscn").instantiate()
	_app.store_path = path
	add_child(_app)
	_app.sound.clock = func() -> float: return _time
	# Before the clip: straight on the panel, so nothing sounds.
	_app.sound.effects_on = false
	_app.open_panel(Plan.WEAVING, Plan.PANEL)
	_app.sound.effects_on = true
	_build_caption()


func _process(delta: float) -> void:
	# A hidden or covered window isn't drawn, and Movie Maker then repeats the last image while
	# the sound goes on: a frozen clip. Fail instead (clip.sh keeps the window on top).
	if not DisplayServer.window_can_draw():
		push_error("clip: the window stopped drawing at %.2f s; the recording is frozen" % _time)
		get_tree().quit(1)
		return
	while _next < _moves.size() and _time >= float(_moves[_next].at):
		var board := _app.play_page().board()
		# As a finger would, so its row and column light up.
		match _moves[_next].what:
			&"press":
				board.press(board.cell_rect(_moves[_next].cell).get_center())
			&"drag":
				board.drag(board.cell_rect(_moves[_next].cell).get_center())
			&"lift":
				board.release()
		_next += 1
	var caption := Plan.caption_at(_time)
	var card := _caption.get_parent() as Control
	card.visible = not caption.is_empty()
	if card.visible:
		_caption.text = caption[_lang]
		# A card never gets narrower by itself.
		card.reset_size()
		card.position.y = TOP_Y
	if _time >= Plan.LENGTH:
		# What was recorded must be what the plan's tests checked: the whole cloth, unrolled.
		var done := _app.cloth_page() and not _app.cloth_page().cloth().is_unrolling()
		if not done:
			push_error("clip: the recording drifted from the plan")
		get_tree().quit(0 if done else 1)
	_time += delta


## A save with only the clip's panel missing from its weaving.
func _fresh_store() -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR.path_join("%s.json" % _lang)
	for suffix in ["", ".tmp", ".broken"]:
		DirAccess.remove_absolute(path + suffix)
	var store := GameStore.new(path)
	store.set_setting("language", _lang)
	for w in Plan.WEAVING + 1:
		for i in Weavings.all()[w].count():
			if w != Plan.WEAVING or i != Plan.PANEL:
				store.solve(w, i)
	return path


## A dark card centred across the screen; _process sets its text and height.
func _build_caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var card := PanelContainer.new()
	card.theme = KitTheme.make(App.PALETTE)
	var style := StyleBoxFlat.new()
	style.bg_color = App.PALETTE.line
	style.set_corner_radius_all(16)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", style)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(card)
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 44)
	_caption.add_theme_color_override("font_color", App.PALETTE.paper)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(_caption)
