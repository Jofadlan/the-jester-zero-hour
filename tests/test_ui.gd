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
	_check(root.get_node_or_null("CrispSfx") != null, "Autoload CrispSfx harus tersedia")
	_check(pause._btn_resume.has_meta(&"crisp_sfx_connected"), "Tombol pause harus terhubung SFX")

	# --- Pause menu buka/tutup ---
	pause._open_pause()
	_check(paused and pause._root.visible, "Pause harus menghentikan tree dan menampilkan menu")
	pause._resume()
	_check(not paused and not pause._root.visible, "Resume harus melanjutkan game")

	# --- Inventory berisi Joker + slot inventori, bukan deck kartu ---
	var old_save = gm.save_path
	gm.save_path = "user://test_ui_save.cfg"
	gm.clear_save()
	gm.reset_progress()
	gm.story_mode = true
	gm.joker_slots = [
		JokerFactory.create_by_type(JokerData.JokerType.NIGHTLY_PROWESS),
		null,
	]
	gm.joker_slots[0].reveal()
	gm.joker_inventory = JokerFactory.create_by_type(JokerData.JokerType.THE_OILY_TORCH)
	gm.joker_inventory.reveal()
	pause._open_inventory()
	_check(pause._inv_center.visible and not pause._menu_center.visible, "Inventory harus terbuka dari pause")
	var inv_text := ""
	for child in pause._inv_content.get_children():
		if child is Label:
			inv_text += child.text + "\n"
		for sub in child.get_children():
			if sub is Label:
				inv_text += sub.text + "\n"
	_check(inv_text.contains("Nightly Prowess"), "Inventory harus menampilkan Joker terpasang")
	_check(inv_text.contains("The Oily Torch"), "Inventory harus menampilkan Joker di slot inventori")
	_check(inv_text.contains("Belum ada item"), "Inventory harus punya bagian item")
	_check(not inv_text.contains("2♥") and not inv_text.contains("A♠"),
		"Inventory tidak boleh menampilkan isi deck kartu")

	# Tukar Joker inventori ke slot kosong.
	pause._on_equip_inventory(1)
	_check(gm.joker_slots[1] != null and gm.joker_slots[1].joker_type == JokerData.JokerType.THE_OILY_TORCH,
		"Joker inventori harus bisa dipasang ke slot 2")
	_check(gm.joker_inventory == null, "Slot inventori harus kosong setelah dipasang ke slot kosong")
	# Simpan Joker slot 1 ke inventori.
	pause._on_slot_to_inventory(0)
	_check(gm.joker_inventory != null and gm.joker_inventory.joker_type == JokerData.JokerType.NIGHTLY_PROWESS,
		"Joker slot 1 harus bisa disimpan ke inventori")
	_check(gm.joker_slots[0] == null, "Slot 1 harus kosong setelah disimpan")

	pause._show_menu_panel()
	_check(pause._menu_center.visible and not pause._inv_center.visible, "Kembali harus ke panel pause")
	pause._resume()
	_check(not paused and not pause._root.visible, "Resume harus melanjutkan game")

	gm.clear_save()
	gm.save_path = old_save
	gm.reset_progress()
	gm.story_mode = false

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
		print("OK: PauseMenu + Inventory Joker + Endless Joker picker")
		quit(0)
