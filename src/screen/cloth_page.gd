class_name ClothPage
extends Page
## A finished weaving, whole. Fresh from the loom it unrolls first; a tap skips that.

signal next_pressed
signal home_pressed
signal sounded(effect: StringName)

var _cloth: ClothView
var _below: VBoxContainer


## `after`: there's another weaving to go to; `thanks`: this was the last one.
func setup(w: Weaving, unrolls: bool, after: bool, thanks: bool) -> void:
	_add_header(tr("NAME_" + w.id.to_upper()), true)
	_cloth = ClothView.new()
	var all := PackedByteArray()
	all.resize(w.count())
	all.fill(1)
	_cloth.setup(w, all)
	_cloth.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_cloth)
	_below = VBoxContainer.new()
	_below.add_theme_constant_override("separation", GAP)
	add_child(_below)
	if thanks:
		var text := _new_label(tr("ALL_DONE"), 28)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size = Vector2(0, 120)
		_below.add_child(text)
	if after:
		_below.add_child(_new_button(tr("NEXT_WEAVING"), next_pressed.emit))
	_below.add_child(_new_button(tr("BACK_TO_LOOM"), home_pressed.emit))
	for b in _below.get_children():
		if b is Button:
			b.custom_minimum_size = Vector2(0, BUTTON_H)
	if unrolls:
		# Its room stays, so the cloth doesn't jump when they appear.
		_show_buttons(false)
		_cloth.unrolled.connect(_show_buttons.bind(true))
		_cloth.unroll()


func start() -> void:
	if _cloth.is_unrolling():
		sounded.emit(&"unroll")


func cloth() -> ClothView:
	return _cloth


func _show_buttons(on: bool) -> void:
	_below.modulate.a = 1.0 if on else 0.0
	for b in _below.get_children():
		if b is Button:
			b.disabled = not on
