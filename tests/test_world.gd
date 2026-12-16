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
	_check(hall.btn_choice_1.visible and hall.btn_choice_2.visible, "Dua pilihan swap slot harus tampil")
	_check(hall.btn_choice_1.text.begins_with("Ganti Slot 1"), "Choice 1 harus ganti slot 1: " + hall.btn_choice_1.text)
	_check(hall.btn_choice_2.text.begins_with("Ganti Slot 2"), "Choice 2 harus ganti slot 2: " + hall.btn_choice_2.text)
	hall._on_choice_pressed(1)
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
	# Dua slot kosong: pilihan pasang di slot 1.
	hall2._advance_dialogue()
	_check(hall2.btn_choice_1.visible and not hall2.btn_choice_2.visible,
		"Dengan dua slot kosong hanya satu pilihan pasang")
	hall2._on_choice_pressed(0)
	_check(gm.joker_slots[0] != null and gm.joker_slots[0].joker_type == JokerData.JokerType.THE_INVISIBLE_SEMUT,
		"Joker hadiah harus masuk slot 1")
	_check(gm.pending_joker_reward == -1, "Hadiah harus dikosongkan setelah dipasang")
	hall2.queue_free()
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
