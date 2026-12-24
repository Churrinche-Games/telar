extends SceneTree
## Rasterizes the Play store graphics from src/brand into a folder (default build/store):
##   icon-512.png                     the Play icon (opaque)
##   feature-es-419.png, feature-en-US.png   the feature graphic, 1024×500, opaque, with the name
##   cover-630x500.png                the itch.io cover: the name over the loom
##   adaptive-preview.png             the adaptive icon's layers composed, for a look (not uploaded)
## Needs a window (the name is drawn with the game's font), so no --headless:
##   godot --path . -s tools/art/render_store.gd -- [out_dir]

const PAPER := Color("#f1e6d6")
const LINE := Color("#4a3b2e")
const TAGLINES := {
	"es-419": "Los números esconden\nun tejido", "en-US": "A weaving hidden\nin the numbers"
}
## The weaving on the loom: the mate.
const SHOWN := 3

var _out := "build/store"
var _frames := 0
var _views: Dictionary = {}
var _cover: SubViewport
var _failed := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_opaque(_svg("icon.svg", 1.0)).save_png(_out.path_join("icon-512.png"))
	var preview := _svg("icon-background.svg", 1.0)
	preview.blend_rect(_svg("icon-foreground.svg", 1.0), Rect2i(0, 0, 432, 432), Vector2i.ZERO)
	preview.save_png(_out.path_join("adaptive-preview.png"))
	for lang: String in TAGLINES:
		_views[lang] = _feature(TAGLINES[lang])
	_cover = _cover_view()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 4:
		return false
	for lang: String in _views:
		var image: Image = _views[lang].get_texture().get_image()
		_opaque(image).save_png(_out.path_join("feature-%s.png" % lang))
	_opaque(_cover.get_texture().get_image()).save_png(_out.path_join("cover-630x500.png"))
	print("wrote the store graphics to ", _out)
	quit(1 if _failed else 0)
	return true


func _svg(file: String, scale: float) -> Image:
	var image := Image.new()
	var text := FileAccess.get_file_as_string("res://src/brand/" + file)
	var err := image.load_svg_from_string(text, scale)
	assert(err == OK, file)
	image.convert(Image.FORMAT_RGBA8)
	return image


func _opaque(image: Image) -> Image:
	image.convert(Image.FORMAT_RGB8)
	return image


func _cover_view() -> SubViewport:
	var view := _ground(Vector2i(630, 500))
	view.add_child(_loom(Rect2(150, 118, 400, 372)))
	var title := _title("Telar", 92)
	title.size = Vector2(630, 116)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 0)
	view.add_child(title)
	return view


func _feature(tagline: String) -> SubViewport:
	var view := _ground(Vector2i(1024, 500))
	view.add_child(_loom(Rect2(520, 14, 494, 472)))
	var title := _title("Telar", 140)
	title.position = Vector2(48, 90)
	view.add_child(title)
	var sub := Label.new()
	sub.text = tagline
	sub.add_theme_font_size_override("font_size", 38)
	sub.add_theme_color_override("font_color", LINE)
	sub.position = Vector2(56, 290)
	view.add_child(sub)
	# The name and the tagline stay clear of the loom.
	for label: Label in [title, sub]:
		var right := label.position.x + label.get_minimum_size().x
		if right > 500:
			push_error("feature graphic: '%s' reaches x = %d, into the loom" % [label.text, right])
			_failed = true
	return view


func _ground(size: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = false
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var paper := ColorRect.new()
	paper.color = PAPER
	paper.size = size
	view.add_child(paper)
	return view


## A finished cloth on the loom, and the llama beside it.
func _loom(box: Rect2) -> ClothView:
	var w := Weavings.all()[SHOWN]
	var all := PackedByteArray()
	all.resize(w.count())
	all.fill(1)
	var loom := ClothView.new()
	loom.company = true
	loom.setup(w, all)
	loom.position = box.position
	loom.size = box.size
	return loom


func _title(text: String, font_size: int) -> Label:
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.9
	var title := Label.new()
	title.text = text
	title.add_theme_font_override("font", bold)
	title.add_theme_font_size_override("font_size", font_size)
	title.add_theme_color_override("font_color", LINE)
	return title
