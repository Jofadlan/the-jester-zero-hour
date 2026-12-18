extends SceneTree

## Jalankan: godot --headless --path . --script res://tests/test_world.gd

var _failed := false

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error("FAIL: " + message)
		print("FAIL: " + message)

func _make_royal_hall():
	var scene = load("res://scenes/world/RoyalHall.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	return scene

func _run() -> void:
	var gm = root.get_node_or_null("GameManager")
	if gm == null:
		print("FAIL: GameManager autoload tidak tersedia")
		quit(1)
		return
	var old_path = gm.save_path
	gm.save_path = "user://test_world_save.cfg"
	var old_profile_path = gm.profile_path
	gm.profile_path = "user://test_world_profile.cfg"
	gm.clear_profile()
	gm.clear_save()
	gm.reset_progress()
	gm.story_mode = true

	# Hadiah Joker menawarkan ganti slot saat dua slot penuh.
	gm.joker_slots = [
		JokerFactory.create_by_type(JokerData.JokerType.NIGHTLY_PROWESS),
		JokerFactory.create_by_type(JokerData.JokerType.THE_OILY_TORCH),
	]
	for j in gm.joker_slots:
		j.reveal()
	gm.pending_joker_reward = JokerData.JokerType.TACTICIANS_SATIRE
	var hall = await _make_royal_hall()
	_check(hall.dialogue_box.visible, "Dialog hadiah Joker harus tampil")
	hall._advance_dialogue()
	_check(hall._choice_buttons.size() == 4, "Harus ada 4 pilihan: 2 ganti slot, simpan, tolak")
	_check(hall._choice_buttons[0].text.begins_with("Ganti Slot 1"), "Choice 1 harus ganti slot 1: " + hall._choice_buttons[0].text)
	_check(hall._choice_buttons[1].text.begins_with("Ganti Slot 2"), "Choice 2 harus ganti slot 2: " + hall._choice_buttons[1].text)
	_check(hall._choice_buttons[2].text == "Simpan di Inventori", "Harus ada pilihan simpan di inventori")
	_check(hall._choice_buttons[3].text == "Tolak Kartu", "Harus ada pilihan tolak kartu")
	_check(hall.get_viewport().gui_get_focus_owner() == hall._choice_buttons[0],
		"Choice pertama harus fokus supaya Enter langsung memilih")
	# Enter pada tombol pilihan harus memicu aksi.
	hall._choice_buttons[1].grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	Input.parse_input_event(enter)
	await process_frame
	var enter_up := InputEventKey.new()
	enter_up.keycode = KEY_ENTER
	enter_up.physical_keycode = KEY_ENTER
	enter_up.pressed = false
	Input.parse_input_event(enter_up)
	await process_frame
	_check(gm.joker_slots[1] != null and gm.joker_slots[1].joker_type == JokerData.JokerType.TACTICIANS_SATIRE,
		"Joker hadiah harus mengganti slot 2")
	_check(gm.pending_joker_reward == -1, "Hadiah harus dikosongkan setelah swap")
	_check(gm.unlocked_jokers.has(JokerData.JokerType.TACTICIANS_SATIRE),
		"Joker hadiah harus masuk koleksi unlock")
	_check(hall.popup_panel.visible and hall.popup_text.text.contains("Tactician's Satire"),
		"Popup konfirmasi Joker terpasang harus tampil")
	hall.queue_free()
	await process_frame

	# Popup combat cleared -> tutup -> dialog hadiah muncul.
	gm.reset_progress()
	gm.story_mode = true
	gm.normal_combat_cleared = true
	gm.combat_cleared_popup_shown = false
	gm.pending_joker_reward = JokerData.JokerType.THE_INVISIBLE_SEMUT
	var hall2 = await _make_royal_hall()
	_check(hall2.popup_panel.visible, "Popup combat cleared harus tampil")
	_check(not hall2.dialogue_box.visible, "Dialog hadiah menunggu popup ditutup")
	hall2._on_popup_close()
	_check(hall2.dialogue_box.visible, "Dialog hadiah harus muncul setelah popup ditutup")
	# Dua slot kosong: pasang slot 1, pasang slot 2, simpan, tolak.
	hall2._advance_dialogue()
	_check(hall2._choice_buttons.size() == 4,
		"Dengan dua slot kosong: 2 pilihan pasang, simpan, tolak; dapat " + str(hall2._choice_buttons.size()))
	_check(hall2._choice_buttons[0].text.begins_with("Pasang di Slot 1"), "Pilihan pertama pasang slot 1")
	hall2._on_choice_pressed(0)
	_check(gm.joker_slots[0] != null and gm.joker_slots[0].joker_type == JokerData.JokerType.THE_INVISIBLE_SEMUT,
		"Joker hadiah harus masuk slot 1")
	_check(gm.pending_joker_reward == -1, "Hadiah harus dikosongkan setelah dipasang")
	hall2.queue_free()
	await process_frame

	# Popup "Mengerti" harus bisa ditutup dengan Enter (ui_accept).
	gm.reset_progress()
	gm.story_mode = true
	gm.normal_combat_cleared = true
	gm.combat_cleared_popup_shown = false
	gm.pending_joker_reward = JokerData.JokerType.HIDDEN_SINEW
	var hall3 = await _make_royal_hall()
	_check(hall3.popup_panel.visible, "Popup combat cleared harus tampil")
	_check(hall3.get_viewport().gui_get_focus_owner() == hall3.btn_popup_close,
		"Tombol Mengerti harus fokus supaya Enter menutup popup")
	var accept := InputEventKey.new()
	accept.keycode = KEY_ENTER
	accept.physical_keycode = KEY_ENTER
	accept.pressed = true
	Input.parse_input_event(accept)
	await process_frame
	var accept_up := InputEventKey.new()
	accept_up.keycode = KEY_ENTER
	accept_up.physical_keycode = KEY_ENTER
	accept_up.pressed = false
	Input.parse_input_event(accept_up)
	await process_frame
	_check(hall3.dialogue_box.visible and not hall3.popup_panel.visible,
		"Enter harus menutup popup Mengerti lalu membuka dialog hadiah")
	# Simpan ke inventori.
	hall3._advance_dialogue()
	var store_idx := -1
	for i in hall3._choice_buttons.size():
		if hall3._choice_buttons[i].text == "Simpan di Inventori":
			store_idx = i
	_check(store_idx >= 0, "Harus ada pilihan Simpan di Inventori")
	if store_idx >= 0:
		hall3._on_choice_pressed(store_idx)
	_check(gm.joker_inventory != null and gm.joker_inventory.joker_type == JokerData.JokerType.HIDDEN_SINEW,
		"Hadiah harus masuk slot inventori")
	_check(gm.pending_joker_reward == -1, "Pending harus kosong setelah disimpan")
	hall3.queue_free()
	await process_frame

	# Dialog Magician: pilihan "Belum sekarang" harus bisa dipilih dengan Enter,
	# dan player tidak bisa jalan saat dialog/popup terbuka.
	gm.reset_progress()
	gm.story_mode = true
	var hall4 = await _make_royal_hall()
	var player = hall4._player
	_check(player != null, "Player harus ditemukan di RoyalHall")
	hall4._talk_magician()
	_check(hall4.dialogue_box.visible, "Dialog Magician harus tampil")
	_check(player.movement_locked, "Player harus terkunci saat dialog terbuka")
	# Maju sampai pilihan muncul.
	for i in 10:
		if hall4._choice_buttons.size() > 0:
			break
		hall4._advance_dialogue()
	_check(hall4._choice_buttons.size() == 2, "Dialog Magician harus punya 2 pilihan")
	_check(hall4._choice_buttons[0].text == "\"Iya. Aku siap.\"", "Choice 1 harus Iya Aku Siap")
	_check(hall4._choice_buttons[1].text == "\"Belum sekarang.\"", "Choice 2 harus Belum Sekarang")
	_check(hall4.get_viewport().gui_get_focus_owner() == hall4._choice_buttons[0],
		"Choice dialog harus fokus supaya Enter bisa memilih")
	hall4._on_choice_pressed(1)
	_check(not hall4.dialogue_box.visible, "Belum sekarang harus menutup dialog")
	_check(not player.movement_locked, "Player harus bebas lagi setelah dialog tertutup")
	_check(gm.talked_to_magician, "Talk Magician selesai setelah dialog ditutup")
	# Player tidak boleh pindah ke prison saat dialog/popup/hadiah masih aktif.
	gm.pending_joker_reward = JokerData.JokerType.NIGHTLY_PROWESS
	_check(not hall4._can_enter_prison(), "Tidak boleh ke prison saat hadiah Joker belum diputuskan")
	gm.pending_joker_reward = -1
	hall4._show_popup("test")
	_check(hall4.popup_panel.visible and not hall4._can_enter_prison() and player.movement_locked,
		"Popup aktif harus mengunci player dan memblokir pindah area")
	hall4._on_popup_close()
	_check(hall4._can_enter_prison() and not player.movement_locked,
		"Setelah popup ditutup player bebas lagi")
	hall4.queue_free()
	await process_frame

	# NPC (Priestess) menawarkan Joker dan bisa ditolak.
	gm.reset_progress()
	gm.story_mode = true
	var hall5 = await _make_royal_hall()
	hall5._talk_priestess()
	for i in 30:
		if gm.pending_joker_reward >= 0 and hall5._current_speaker == "The Jester":
			break
		hall5._advance_dialogue()
	_check(gm.talked_to_priestess, "Talk Priestess harus selesai")
	_check(gm.pending_joker_reward == JokerData.JokerType.NIGHTLY_PROWESS,
		"Joker Priestess harus ditawarkan dulu, bukan auto masuk slot")
	_check(gm.joker_slots[0] == null and gm.joker_slots[1] == null,
		"Joker Priestess tidak boleh auto terpasang")
	hall5._advance_dialogue()
	var reject_idx := -1
	for i in hall5._choice_buttons.size():
		if hall5._choice_buttons[i].text == "Tolak Kartu":
			reject_idx = i
	_check(reject_idx >= 0, "Tawaran Joker Priestess harus punya pilihan Tolak Kartu")
	if reject_idx >= 0:
		hall5._on_choice_pressed(reject_idx)
	_check(gm.pending_joker_reward == -1, "Pending harus kosong setelah menolak")
	_check(gm.joker_slots[0] == null and gm.joker_inventory == null,
		"Joker ditolak tidak boleh masuk slot/inventori")
	_check(not gm.unlocked_jokers.has(JokerData.JokerType.NIGHTLY_PROWESS),
		"Joker ditolak tidak boleh masuk koleksi")
	hall5.queue_free()
	await process_frame

	gm.clear_save()
	gm.save_path = old_path
	gm.clear_profile()
	gm.profile_path = old_profile_path

	if _failed:
		print("FAIL: test_world")
		quit(1)
	else:
		print("OK: RoyalHall joker reward flow")
		quit(0)
