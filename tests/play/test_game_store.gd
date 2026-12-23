extends GutTest

var _path := "user://test_store/%d.json" % OS.get_process_id()


func before_each() -> void:
	DirAccess.remove_absolute(_path)


func after_each() -> void:
	DirAccess.remove_absolute(_path)


func test_weavings_open_one_after_another() -> void:
	var store := GameStore.new(_path)
	assert_true(store.is_open(0))
	assert_false(store.is_open(1))
	assert_eq(store.next_panel(0), 0)
	for i in 4:
		store.solve(0, i)
	assert_true(store.is_open(1))
	assert_eq(store.current(), 1)
	assert_eq(store.next_panel(0), -1)
	assert_true(GameStore.new(_path).is_finished(0), "it's kept")


func test_a_half_done_panel_goes_first_and_is_forgotten_once_solved() -> void:
	var store := GameStore.new(_path)
	store.save_progress(0, 2, "1".repeat(25))
	store = GameStore.new(_path)
	assert_eq(store.next_panel(0), 2)
	store.solve(0, 2)
	assert_eq(store.progress(0, 2), "")
	assert_eq(store.next_panel(0), 0)


func test_the_last_weaving_stays_on_the_loom() -> void:
	var store := GameStore.new(_path)
	assert_false(store.is_all_done())
	for w in Weavings.all().size():
		for i in Weavings.all()[w].count():
			store.solve(w, i)
	assert_eq(store.current(), 11)
	assert_true(store.is_all_done())


func test_a_file_with_nonsense_opens() -> void:
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(
		'{"version": 1, "data": {"solved": 3, "boards": {"llama/0": 4}, "settings": []}}'
	)
	file.close()
	var store := GameStore.new(_path)
	assert_eq(store.current(), 0)
	assert_eq(store.progress(0, 0), "")
	assert_true(store.settings().music)
