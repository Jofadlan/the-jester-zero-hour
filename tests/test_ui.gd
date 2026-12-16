extends SceneTree

## Jalankan: godot --headless --path . --script res://tests/test_ui.gd

var _failed := false

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error("FAIL: " + message)
		print("FAIL: " + message)

func _run() -> void:
	var gm = root.get_node_or_null("GameManager")
	var pause = root.get_node_or_null("PauseMenu")
	if gm == null or pause == null:
		print("FAIL: autoload GameManager/PauseMenu tidak tersedia")
		quit(1)
		return

	# --- Inventory: sort by rank dan by suit ---
	var by_rank: Array = pause.get_sorted_cards("rank")
	_check(by_rank.size() == 52, "Inventory harus berisi 52 kartu")
	var rank_ok := true
	for i in range(1, by_rank.size()):
		if by_rank[i - 1].rank > by_rank[i].rank:
			rank_ok = false
		elif by_rank[i - 1].rank == by_rank[i].rank and by_rank[i - 1].suit > by_rank[i].suit:
			rank_ok = false
	_check(rank_ok, "Sort by rank harus urut rank lalu suit")
	_check(by_rank[0].rank == Card.Rank.TWO and by_rank[51].rank == Card.Rank.ACE,
		"Sort by rank harus mulai 2 dan berakhir A")

	var by_suit: Array = pause.get_sorted_cards("suit")
	var suit_ok := true
	for i in range(1, by_suit.size()):
		if by_suit[i - 1].suit > by_suit[i].suit:
			suit_ok = false
		elif by_suit[i - 1].suit == by_suit[i].suit and by_suit[i - 1].rank > by_suit[i].rank:
			suit_ok = false
	_check(suit_ok, "Sort by suit harus urut suit lalu rank")
	_check(by_suit[0].suit == Card.Suit.HEARTS and by_suit[51].suit == Card.Suit.SPADES,
		"Sort by suit harus mulai Hearts dan berakhir Spades")

	pause._set_sort_mode("rank")
	_check(pause._sort_label.text == "Urutan: Rank", "Label sort rank salah")
	_check(pause._inv_grid.get_child_count() == 52, "Grid inventory harus menampilkan 52 kartu")
	pause._set_sort_mode("suit")
	_check(pause._sort_label.text == "Urutan: Suit", "Label sort suit salah")

	# --- Pause menu buka/tutup dan inventory ---
	pause._open_pause()
	_check(paused and pause._root.visible, "Pause harus menghentikan tree dan menampilkan menu")
	pause._open_inventory()
	_check(pause._inv_center.visible and not pause._menu_center.visible, "Inventory harus terbuka dari pause")
	pause._show_menu_panel()
	_check(pause._menu_center.visible and not pause._inv_center.visible, "Kembali harus ke panel pause")
	pause._resume()
	_check(not paused and not pause._root.visible, "Resume harus melanjutkan game")

	# --- Endless: profil persist dan pilih maksimal 2 Joker ---
	var old_profile_path = gm.profile_path
	gm.profile_path = "user://test_ui_profile.cfg"
	gm.clear_profile()
	gm.unlock_joker(JokerData.JokerType.NIGHTLY_PROWESS)
	gm.unlock_joker(JokerData.JokerType.THE_OILY_TORCH)
	gm.unlock_joker(JokerData.JokerType.HIDDEN_SINEW)
	gm.unlocked_jokers.clear()
	gm.load_profile()
	_check(gm.unlocked_jokers.size() == 3, "Profile harus menyimpan 3 Joker unlocked")
	_check(gm.unlocked_jokers.has(JokerData.JokerType.NIGHTLY_PROWESS), "Unlocked Joker harus ter-load")

	var setup = load("res://scenes/screens/EndlessSetup.tscn").instantiate()
	root.add_child(setup)
	await process_frame
	_check(setup._joker_buttons.size() == 3, "Endless harus menampilkan Joker yang sudah didapat")
	setup._toggle_joker(JokerData.JokerType.NIGHTLY_PROWESS)
	setup._toggle_joker(JokerData.JokerType.THE_OILY_TORCH)
	_check(setup._selected.size() == 2, "Endless harus bisa pilih 2 Joker")
	_check(setup._btn_start.text.contains("2 Joker"), "Tombol mulai harus menampilkan jumlah Joker")
	setup._toggle_joker(JokerData.JokerType.HIDDEN_SINEW)
	_check(setup._selected.size() == 2, "Endless tidak boleh memilih lebih dari 2 Joker")
	setup._toggle_joker(JokerData.JokerType.NIGHTLY_PROWESS)
	_check(setup._selected == [JokerData.JokerType.THE_OILY_TORCH], "Toggle Joker harus bisa dilepas")
	setup.queue_free()
	await process_frame

	gm.clear_profile()
	gm.profile_path = old_profile_path

	if _failed:
		print("FAIL: test_ui")
		quit(1)
	else:
		print("OK: PauseMenu + Inventory sort + Endless Joker picker")
		quit(0)
