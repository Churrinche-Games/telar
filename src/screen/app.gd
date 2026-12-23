class_name App
extends Control
## The whole game: one page at a time (the loom, a panel, a finished cloth), the sheets over it, the
## saves and the Android back button. Pages only show things and emit signals; the store changes here.

const PALETTE := {
	"paper": Color("#f1e6d6"),
	"line": Color("#4a3b2e"),
	"accent": Color("#b5532a"),
	"error": Color("#c0392b"),
}
const SLUG := "telar"
const MAX_COLUMN := 720.0
const PAD := 20.0
const MARGIN := 12.0
## Every effect's recordings (made from sound/ by Payada): with several, each play picks one. The lines
## climb in order, so each is an effect of its own.
const EFFECT_FILES := {
	&"weave": ["weave_1", "weave_2", "weave_3", "weave_4", "weave_5", "weave_6"],
	&"weave_soft":
	[
		"weave_soft_1",
		"weave_soft_2",
		"weave_soft_3",
		"weave_soft_4",
		"weave_soft_5",
		"weave_soft_6"
	],
	&"rule_out": ["rule_out_1", "rule_out_2", "rule_out_3", "rule_out_4"],
	&"erase": ["erase_1", "erase_2"],
	&"undo": ["undo"],
	&"hint": ["hint"],
	&"shuttle": ["shuttle"],
	&"win": ["win"],
	&"unroll": ["unroll"],
	&"line_1": ["line_1"],
	&"line_2": ["line_2"],
	&"line_3": ["line_3"],
	&"line_4": ["line_4"],
	&"line_5": ["line_5"],
	&"line_6": ["line_6"],
	&"line_7": ["line_7"],
	&"line_8": ["line_8"],
	&"line_9": ["line_9"],
	&"line_10": ["line_10"],
}
## The bombo's recording asks for this credit wherever the game is played.
const BOMBO_URL := "https://freesound.org/people/CarlosCarty/sounds/451314/"

## Tests replace these before the app enters the tree.
var store_path := "user://telar.json"
var store_override: StringName = &""
var quit_handler: Callable
## Tests skip the colouring of a finished panel.
var instant_win := false

var sound: KitSound

var _store: GameStore
var _language: String
var _page: Page
## Builds the current page again in another language.
var _build_page: Callable
var _sheet: KitSheet
## The weaving being played.
var _weaving := 0


func _ready() -> void:
	theme = KitTheme.make(PALETTE)
	if not quit_handler.is_valid():
		quit_handler = get_tree().quit
	var paper := ColorRect.new()
	paper.color = PALETTE.paper
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	_store = GameStore.new(store_path)
	_language = KitLanguage.apply(_store.settings().language)
	sound = KitSound.new()
	add_child(sound)
	for effect: StringName in EFFECT_FILES:
		var takes: Array[AudioStream] = []
		for file: String in EFFECT_FILES[effect]:
			takes.append(load("res://src/sound/%s.wav" % file))
		sound.add_takes(effect, takes)
	sound.set_music(load("res://src/sound/huayno.ogg"))
	_apply_sound()
	if _store.solved_panels(0).has(1):
		show_home()
	else:
		open_panel(0, 0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED:
			_layout()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()


func _apply_sound() -> void:
	var s := _store.settings()
	sound.music_on = s.music and not s.muted
	sound.effects_on = s.effects and not s.muted
	if _page:
		_page.show_muted(s.muted)


func toggle_mute() -> void:
	_store.set_setting("muted", not _store.settings().muted)
	_apply_sound()


func _switch(on: bool, setting: String) -> void:
	_store.set_setting(setting, on)
	_apply_sound()


func page() -> Page:
	return _page


func home_page() -> HomePage:
	return _page as HomePage


func play_page() -> PlayPage:
	return _page as PlayPage


func cloth_page() -> ClothPage:
	return _page as ClothPage


func sheet() -> KitSheet:
	return _sheet


# --- pages ----------------------------------------------------------------------------------------


## The loom with a weaving on it: the current one unless another is asked for.
func show_home(weaving := -1) -> void:
	var shown := weaving if weaving >= 0 else _store.current()
	if _store.is_open(shown):
		_show_page(_new_home.bind(shown))


## Opens a panel; a finished one can't be played again without its marks, so it does nothing.
func open_panel(weaving: int, panel: int) -> void:
	if not _store.is_open(weaving) or _store.is_solved(weaving, panel):
		return
	_weaving = weaving
	var patch := Weavings.all()[weaving].panel(panel)
	var state := PlayState.from_text(patch, _store.progress(weaving, panel))
	_show_page(_new_play.bind(state, weaving, panel))


func show_cloth(weaving: int, unrolls := false) -> void:
	if _store.is_finished(weaving):
		_show_page(_new_cloth.bind(weaving, unrolls))
		cloth_page().start()


func _new_home(shown: int) -> Page:
	var home := HomePage.new()
	home.setup(_store, shown)
	home.panel_picked.connect(open_panel)
	home.weaving_picked.connect(show_home)
	home.cloth_pressed.connect(show_cloth)
	return home


func _new_play(state: PlayState, weaving: int, panel: int) -> Page:
	var play := PlayPage.new()
	play.setup(state, weaving, panel, tr("PANEL_TITLE") % [weaving + 1, panel + 1])
	play.changed.connect(_save_panel.bind(state, weaving, panel))
	play.solved.connect(_on_solved.bind(play, weaving, panel))
	play.sounded.connect(sound.play)
	play.restart_pressed.connect(_ask_restart.bind(play))
	return play


func _new_cloth(weaving: int, unrolls: bool) -> Page:
	var last := weaving == Weavings.all().size() - 1
	var cloth := ClothPage.new()
	cloth.setup(Weavings.all()[weaving], unrolls, unrolls and not last, last)
	cloth.next_pressed.connect(show_home)
	cloth.home_pressed.connect(show_home.bind(weaving))
	cloth.sounded.connect(sound.play)
	return cloth


func _show_page(build: Callable) -> void:
	_close_sheet()
	if _page:
		remove_child(_page)
		_page.queue_free()
	_build_page = build
	_page = build.call()
	_page.back_pressed.connect(_on_back)
	_page.settings_pressed.connect(show_settings)
	_page.mute_pressed.connect(toggle_mute)
	add_child(_page)
	_apply_sound()
	_layout()


func _layout() -> void:
	if _page == null:
		return
	var area := KitMobile.current_safe_rect(get_viewport()).intersection(Rect2(Vector2.ZERO, size))
	if _sheet:
		_sheet.area_rect = area
	var column := minf(area.size.x, MAX_COLUMN)
	var left := area.position.x + (area.size.x - column) / 2.0
	_page.position = Vector2(left + PAD, area.position.y + MARGIN)
	var room := Vector2(column - PAD * 2, area.size.y - MARGIN * 2)
	_page.fit(room)
	_page.size = room


# --- playing --------------------------------------------------------------------------------------


func _save_panel(state: PlayState, weaving: int, panel: int) -> void:
	if not state.is_solved():
		var marks := "" if state.is_untouched() else state.to_text()
		_store.save_progress(weaving, panel, marks)


func _ask_restart(play: PlayPage) -> void:
	if play.state().is_untouched() or play.state().is_solved():
		return
	var ask := _open_sheet()
	ask.add_title(tr("RESTART_TITLE"))
	ask.add_text(tr("RESTART_TEXT"))
	ask.add_button(tr("RESTART"), play.restart)
	ask.add_button(tr("KIT_CANCEL"))


## The win is saved at once; its sheet waits for the colours.
func _on_solved(play: PlayPage, weaving: int, panel: int) -> void:
	_store.solve(weaving, panel)
	play.celebrated.connect(_show_win.bind(play, weaving))
	sound.play(&"shuttle")
	play.board().colour(instant_win)


func _show_win(play: PlayPage, weaving: int) -> void:
	if _page != play:
		return
	if _store.is_finished(weaving):
		show_cloth(weaving, true)
		return
	sound.play(&"win")
	var left := _store.solved_panels(weaving).count(0)
	var win := _open_sheet()
	win.add_title(tr("WIN_TITLE"))
	# It wears the last cloth that was finished.
	var worn := Weavings.all()[weaving - 1] if weaving > 0 else null
	win.add_image(Drawings.llama(worn), 300.0)
	win.add_text(tr("WIN_LEFT_ONE") if left == 1 else tr("WIN_LEFT_MANY") % left)
	win.add_button(tr("WIN_NEXT"), open_panel.bind(weaving, _store.next_panel(weaving)))
	win.add_button(tr("BACK_TO_LOOM"), show_home.bind(weaving))
	win.closed.connect(_after_win.bind(play, weaving))


## Closing the win sheet any way but its buttons (Back) goes to the loom.
func _after_win(play: PlayPage, weaving: int) -> void:
	if _page == play and play.state().is_solved():
		show_home(weaving)


# --- sheets ---------------------------------------------------------------------------------------


func _open_sheet() -> KitSheet:
	_close_sheet()
	_sheet = KitSheet.new()
	var opened := _sheet
	_sheet.closed.connect(
		func() -> void:
			if _sheet == opened:
				_sheet = null
	)
	add_child(_sheet)
	_layout()
	return _sheet


func _close_sheet() -> void:
	if _sheet:
		var old := _sheet
		_sheet = null
		old.close()


func _on_back() -> void:
	if _sheet:
		_sheet.close()
	elif play_page():
		if not play_page().close_hint():
			show_home(_weaving)
	elif cloth_page():
		show_home()
	else:
		_ask_leave()


func _ask_leave() -> void:
	var ask := _open_sheet()
	ask.add_title(tr("KIT_LEAVE_TITLE") % tr("TITLE"))
	ask.add_text(tr("KIT_LEAVE_TEXT"))
	ask.add_button(tr("KIT_LEAVE_YES"), quit_handler)
	ask.add_button(tr("KIT_CANCEL"))


func show_settings() -> void:
	# The win sheet is on its way.
	if play_page() and play_page().board().is_colouring():
		return
	var s := _open_sheet()
	s.add_title(tr("SETTINGS_TITLE"))
	s.add_check(tr("KIT_MUSIC"), _store.settings().music, _switch.bind("music"))
	s.add_check(tr("KIT_EFFECTS"), _store.settings().effects, _switch.bind("effects"))
	s.add_text(tr("KIT_LANGUAGE"))
	var languages: Array[Dictionary] = []
	for code: String in KitLanguage.SUPPORTED:
		languages.append({"text": KitLanguage.display_name(code), "value": code})
	s.add_choice(languages, _language, _pick_language)
	s.add_button(tr("HOW_TO_PLAY"), _show_help)
	var info := KitGameInfo.from_file()
	var build := store_override if store_override else KitGameInfo.store()
	s.add_button(tr("KIT_ABOUT"), _show_about.bind(info))
	if KitPages.has_more_games(SLUG, build):
		s.add_button(tr("KIT_MORE_GAMES"), _fill_sheet.bind(KitPages.more_games.bind(SLUG, build)))
	if KitPages.has_feedback(info):
		s.add_button(tr("KIT_FEEDBACK"), _fill_sheet.bind(KitPages.feedback.bind(info)))
	if KitPages.has_support(info, build):
		s.add_button(tr("KIT_SUPPORT"), _fill_sheet.bind(KitPages.support.bind(info, build)))
	s.add_button(tr("KIT_CLOSE"))


func _pick_language(code: String) -> void:
	if code != _language:
		change_language(code)
		show_settings()


func change_language(code: String) -> void:
	_store.set_setting("language", code)
	_language = KitLanguage.apply(code)
	_show_page(_build_page)


func _show_help() -> void:
	var help := _open_sheet()
	help.add_title(tr("HOW_TO_PLAY"))
	for i in range(1, 6):
		help.add_text(tr("HELP_%d" % i))
	if not DisplayServer.is_touchscreen_available():
		help.add_text(tr("HELP_KEYS"))
	help.add_button(tr("KIT_CLOSE"))


func _show_about(info: KitGameInfo) -> void:
	var about := _open_sheet()
	KitPages.about(about, info, _fill_sheet.bind(KitPages.licenses))
	about.add_link(tr("BOMBO_CREDIT"), BOMBO_URL)


## Opens a sheet and lets fill(sheet) put a kit page in it.
func _fill_sheet(fill: Callable) -> void:
	fill.call(_open_sheet())
