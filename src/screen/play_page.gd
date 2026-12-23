class_name PlayPage
extends Page
## A panel being played: the board, a line of text (the lesson or the hint) and the buttons.

## After every change.
signal changed
signal solved
## The panel has its colours: time for the win sheet.
signal celebrated
signal sounded(effect: StringName)
signal restart_pressed

const TEXT_H := 168.0
const LINE_NOTES := 10
## Everything but the board, gaps included.
const CHROME := HEADER_H + TEXT_H + BUTTON_H + GAP * 5

var _state: PlayState
var _weaving: int
var _panel: int
var _view: BoardView
var _text: Label
var _undo: Button
var _hint_button: Button
var _hint: Hint
var _card: Panel
var _lines := 0
## The cell the finger landed on.
var _touched := -1


func setup(state: PlayState, weaving: int, panel: int, title: String) -> void:
	_state = state
	_weaving = weaving
	_panel = panel
	_add_header(title, true)
	_add_spacer()
	_view = BoardView.new()
	_view.setup(state, Weavings.all()[weaving], panel)
	_view.pressed.connect(_on_pressed)
	_view.dragged.connect(_on_dragged)
	_view.released.connect(_on_released)
	_view.coloured.connect(celebrated.emit)
	add_child(_view)
	# A plain Control keeps the text's height from pushing the page: before its first layout, a
	# wrapping label asks for a line per word.
	var text_box := Control.new()
	text_box.custom_minimum_size = Vector2(0, TEXT_H)
	add_child(text_box)
	# Behind the text while a hint is open.
	_card = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Drawings.ACCENT, 0.12)
	style.border_color = Drawings.ACCENT
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	text_box.add_child(_card)
	_text = _new_label("", 28)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.offset_left = 20
	_text.offset_right = -20
	text_box.add_child(_text)
	_add_spacer()
	var tools := _add_row(BUTTON_H)
	_undo = _new_button(tr("UNDO"), undo)
	_hint_button = _new_button(tr("HINT"), press_hint)
	for b: Button in [_undo, _hint_button, _new_button(tr("RESTART"), restart_pressed.emit)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools.add_child(b)
	_hint_button.draw.connect(
		func() -> void:
			if _hint:
				var whole := Rect2(Vector2.ZERO, _hint_button.size)
				_hint_button.draw_rect(whole.grow(-3), Drawings.ACCENT, false, 6.0)
	)
	_view.locked = state.is_solved()
	_lines = state.done_lines()
	_refresh()


func fit(room: Vector2) -> void:
	_view.custom_minimum_size = Vector2(0, _view.height_for(room.x, room.y - CHROME))


func state() -> PlayState:
	return _state


func board() -> BoardView:
	return _view


func text() -> String:
	return _text.text


## Sets or clears a mark without a finger.
func tap(cell: int, mark := PlayState.WOVEN) -> void:
	if _view.locked:
		return
	_state.put(cell, mark)
	_changed(cell)


func undo() -> void:
	if not _view.locked and _state.undo():
		sounded.emit(&"undo")
		_moved()


func restart() -> void:
	_state.restart()
	_view.locked = false
	_moved()


func shown_hint() -> Hint:
	return _hint


func is_hint_card_shown() -> bool:
	return _card.visible


## Explains the next step, and never plays it: the player does. Pressing again puts it away.
func press_hint() -> void:
	if _view.locked or close_hint():
		return
	_hint = _lesson_hint()
	if _hint == null:
		_hint = _state.hint()
	sounded.emit(&"hint")
	_refresh()


## True if there was a hint to put away.
func close_hint() -> bool:
	if _hint == null:
		return false
	_hint = null
	_refresh()
	return true


func key(code: Key) -> void:
	var n := _state.patch.n
	var arrows := {
		KEY_LEFT: Vector2i.LEFT,
		KEY_RIGHT: Vector2i.RIGHT,
		KEY_UP: Vector2i.UP,
		KEY_DOWN: Vector2i.DOWN
	}
	if arrows.has(code):
		# The first arrow only shows where the cursor is.
		if _view.cursor < 0:
			_view.cursor = 0
			return
		var at: Vector2i = Vector2i(_view.cursor % n, _view.cursor / n) + arrows[code]
		at = at.clamp(Vector2i.ZERO, Vector2i(n - 1, n - 1))
		_view.cursor = at.y * n + at.x
		return
	match code:
		KEY_SPACE, KEY_ENTER:
			if _view.cursor >= 0:
				tap(_view.cursor, PlayState.WOVEN)
		KEY_X:
			if _view.cursor >= 0:
				tap(_view.cursor, PlayState.OUT)
		KEY_U:
			undo()
		KEY_H:
			press_hint()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if event.keycode == KEY_Z and event.is_command_or_control_pressed():
		undo()
	else:
		key(event.keycode)


func _on_pressed(cell: int) -> void:
	_touched = cell
	if _state.begin(cell):
		_changed(cell)


func _on_dragged(cell: int) -> void:
	if _state.extend(cell) > 0:
		var woven := _state.marks[_touched] == PlayState.WOVEN
		sounded.emit(&"weave_soft" if woven else &"rule_out")
		_moved()


func _on_released() -> void:
	if _state.end():
		_changed(_touched)


func _changed(cell: int) -> void:
	sounded.emit([&"erase", &"weave", &"rule_out"][_state.marks[cell]])
	_moved()


## A finished line's note: the more lines are done, the higher.
static func line_sound(done: int, lines: int) -> StringName:
	return StringName("line_%d" % clampi(ceili(float(done) * LINE_NOTES / lines), 1, LINE_NOTES))


func _moved() -> void:
	# A hint stays until it's done.
	if _hint and _state.left_of(_hint).is_empty():
		_hint = null
	var lines := _state.done_lines()
	var done := _state.is_solved()
	if lines > _lines and not done:
		sounded.emit(line_sound(lines, _state.patch.n * 2))
	_lines = lines
	_view.locked = done
	_refresh()
	changed.emit()
	if done:
		solved.emit()


func _lesson_hint() -> Hint:
	if _weaving != 0:
		return null
	return Lesson.as_hint(_panel, Lesson.step(_weaving, _panel, _state), _state)


func _refresh() -> void:
	_undo.disabled = not _state.can_undo()
	_hint_button.queue_redraw()
	_card.visible = _hint != null
	_text.text = ""
	_view.preview = PackedByteArray()
	_view.lit_line = Vector2i(_hint.axis, _hint.index) if _hint else Vector2i(-1, -1)
	_view.lit = PackedInt32Array()
	if _hint:
		_text.text = tr(_hint.text_key)
		if "%d" in _text.text:
			_text.text = _text.text % _hint.number
		var lit := PackedInt32Array()
		for i in _state.left_of(_hint):
			lit.append(_hint.cells[i])
			_view.preview.append(_hint.marks[i])
		_view.lit = lit
	elif _weaving == 0 and not _view.locked:
		var step := Lesson.step(_weaving, _panel, _state)
		_text.text = tr(Lesson.text_key(_panel, step))
		_view.lit = Lesson.cells(_panel, step, _state.patch)
	_view.refresh()
