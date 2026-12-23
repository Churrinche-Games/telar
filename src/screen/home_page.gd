class_name HomePage
extends Page
## The loom with a weaving on it, the shelf with all of them, and the way on.

signal panel_picked(weaving: int, panel: int)
signal weaving_picked(weaving: int)
signal cloth_pressed(weaving: int)

const SHELF_COLUMNS := 6
const SHELF_H := 132.0

var _shown: int
var _loom: ClothView


func setup(store: GameStore, shown: int) -> void:
	_shown = shown
	var w := Weavings.all()[shown]
	var done := store.solved_panels(shown)
	var finished := store.is_finished(shown)
	_add_header(tr("TITLE"), false)
	var name := _new_label(tr("WEAVING_NUMBER") % (shown + 1), 32)
	if finished:
		name.text += ": " + tr("NAME_" + w.id.to_upper())
	else:
		name.text += " · " + tr("PANELS_COUNT") % [done.count(1), w.count()]
	add_child(name)
	_loom = ClothView.new()
	_loom.setup(w, done)
	for i in w.count():
		_loom.begun.append(1 if store.progress(shown, i) else 0)
	_loom.next = store.next_panel(shown)
	_loom.company = true
	_loom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_loom.panel_pressed.connect(_on_panel)
	add_child(_loom)
	var next := store.next_panel(shown)
	var go := _new_button(tr("KEEP_WEAVING"), _go_on.bind(next))
	if finished:
		go.text = tr("SEE_CLOTH")
	elif next == 0 and done.count(1) == 0:
		go.text = tr("START_WEAVING")
	go.custom_minimum_size = Vector2(0, BUTTON_H)
	add_child(go)
	_add_shelf(store)


func loom() -> ClothView:
	return _loom


func shown() -> int:
	return _shown


func _go_on(next: int) -> void:
	if next < 0:
		cloth_pressed.emit(_shown)
	else:
		panel_picked.emit(_shown, next)


## A finished cloth opens whole from any of its panels.
func _on_panel(index: int) -> void:
	if _loom.finished.has(0):
		panel_picked.emit(_shown, index)
	else:
		cloth_pressed.emit(_shown)


func _add_shelf(store: GameStore) -> void:
	var shelf := GridContainer.new()
	shelf.columns = SHELF_COLUMNS
	shelf.add_theme_constant_override("h_separation", 10)
	shelf.add_theme_constant_override("v_separation", 10)
	add_child(shelf)
	for i in Weavings.all().size():
		var b := _new_button("", weaving_picked.emit.bind(i))
		b.custom_minimum_size = Vector2(0, SHELF_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not store.is_open(i)
		b.tooltip_text = tr("WEAVING_NUMBER") % (i + 1)
		shelf.add_child(b)
		if store.is_open(i):
			var small := ClothView.new()
			small.plain = true
			small.setup(Weavings.all()[i], store.solved_panels(i))
			small.mouse_filter = Control.MOUSE_FILTER_IGNORE
			small.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				small.set_offset(side, 12.0 if side in [SIDE_LEFT, SIDE_TOP] else -12.0)
			b.add_child(small)
		else:
			b.draw.connect(func() -> void: Drawings.lock(b, b.size / 2.0, 20.0))
		if i == _shown:
			b.draw.connect(
				func() -> void:
					b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(-2), Drawings.ACCENT, false, 5.0)
			)
