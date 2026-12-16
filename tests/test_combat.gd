extends SceneTree

## Jalankan: godot --headless --path . --script res://tests/test_combat.gd

var _failed := false

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error("FAIL: " + message)
		print("FAIL: " + message)

func _make_scene():
	var scene = load("res://scenes/combat/CombatScene.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	return scene

func _select(scene, cards: Array) -> void:
	scene.selected_cards.clear()
	for card in cards:
		scene.selected_cards.append(card)

func _eval(scene, cards: Array) -> Dictionary:
	var typed: Array[Card] = []
	for card in cards:
		typed.append(card)
	return scene.evaluator.evaluate(typed)

func _run() -> void:
	var gm = root.get_node_or_null("GameManager")
	if gm == null:
		print("FAIL: GameManager autoload tidak tersedia")
		quit(1)
		return
	var old_path = gm.save_path
	gm.save_path = "user://test_combat_save.cfg"
	var old_profile_path = gm.profile_path
	gm.profile_path = "user://test_combat_profile.cfg"
	gm.clear_profile()
	gm.clear_save()
	gm.reset_progress()
	gm.story_mode = false
	gm.combat_mode = "normal"
	gm.combat_tutorial_done = true

	# --- efek Joker dan label ---
	gm.joker_slots = [
		JokerFactory.create_by_type(JokerData.JokerType.TACTICIANS_SATIRE),
		JokerFactory.create_by_type(JokerData.JokerType.SHADOW_MENTOR),
	]
	for j in gm.joker_slots:
		j.reveal()
	var scene = await _make_scene()
	var card = scene.deck_manager.hand[0]

	# Tactician's Satire: label tidak boleh tertimpa
	scene.jp_manager.reset_for_duel(2)
	_check(scene.activate_joker(0), "Tactician's Satire harus bisa aktif")
	_check(scene.hand_type_label.text.begins_with("Stage berikutnya"),
		"Label Tactician's Satire tertimpa: " + scene.hand_type_label.text)

	# Shadow Mentor: label tidak boleh tertimpa
	_check(scene.activate_joker(1), "Shadow Mentor harus bisa aktif")
	_check(scene.hand_type_label.text.begins_with("Deck:"),
		"Label Shadow Mentor tertimpa: " + scene.hand_type_label.text)

	# Nightly Prowess: skor naik satu tier dan label tetap
	scene.current_score = 0
	scene.hands_played = 0
	scene.target_score = 300
	scene.nightly_prowess_active = true
	_select(scene, [card])
	var base_eval: Dictionary = _eval(scene, [card])
	var upgraded_type: int = min(base_eval["hand_type"] + 1, 9)
	var upgraded_base: Dictionary = HandEvaluator.HAND_DATA[upgraded_type]
	var card_chips: int = base_eval["chips"] - HandEvaluator.HAND_DATA[base_eval["hand_type"]]["chips"]
	var expected: int = (upgraded_base["chips"] + card_chips) * upgraded_base["mult"]
	scene._on_play_pressed()
	_check(scene.current_score == expected, "Skor Nightly Prowess salah: " + str(scene.current_score) + " != " + str(expected))
	_check(scene.hand_type_label.text.begins_with("✦ Upgraded!"),
		"Label Nightly Prowess tertimpa: " + scene.hand_type_label.text)

	# Late Arrival tidak boleh memakan Nightly Prowess / menambah hands_played
	scene.current_score = 0
	scene.hands_played = 0
	scene.nightly_prowess_active = true
	scene.late_arrival_active = true
	_select(scene, [scene.deck_manager.hand[0]])
	scene._on_play_pressed()
	_check(scene.hands_played == 0, "Late Arrival tidak boleh menambah hands_played")
	_check(scene.current_score == 0, "Late Arrival tidak boleh menambah skor")
	_check(scene.nightly_prowess_active, "Late Arrival tidak boleh memakan Nightly Prowess")
	_check(not scene.late_arrival_active, "Late Arrival harus terkonsumsi")
	scene.nightly_prowess_active = false

	# Hidden Sinew: kartu rendah 2-5 kasih +15 per kartu
	scene.current_score = 0
	scene.hands_played = 0
	scene.hidden_sinew_active = true
	var low_card = scene.deck_manager.hand[0]
	var original_rank = low_card.rank
	low_card.rank = Card.Rank.THREE
	var low_eval: Dictionary = _eval(scene, [low_card])
	_select(scene, [low_card])
	scene._on_play_pressed()
	low_card.rank = original_rank
	_check(scene.current_score == low_eval["score"] + 15, "Hidden Sinew bonus salah")
	_check(not scene.hidden_sinew_active, "Hidden Sinew harus terkonsumsi")

	# The Oily Torch: skor x2 dan flag target berikutnya x2
	scene.current_score = 0
	scene.hands_played = 0
	scene.oily_torch_used = true
	var torch_card = scene.deck_manager.hand[0]
	var torch_eval: Dictionary = _eval(scene, [torch_card])
	_select(scene, [torch_card])
	scene._on_play_pressed()
	_check(scene.current_score == torch_eval["score"] * 2, "The Oily Torch harus melipatgandakan skor")
	_check(scene.oily_torch_pending, "The Oily Torch harus menandai target berikutnya x2")
	_check(not scene.oily_torch_used, "The Oily Torch harus terkonsumsi")

	# The Invisible Semut: menahan efek discard_random_2
	scene.current_score = 0
	scene.hands_played = 0
	scene.current_stage_effect = "discard_random_2"
	scene.invisible_semut_active = true
	scene.deck_manager.discard_pile.clear()
	_select(scene, [scene.deck_manager.hand[0]])
	scene._on_play_pressed()
	_check(scene.deck_manager.discard_pile.size() == 1,
		"Invisible Semut harus menahan discard paksa, discard pile = " + str(scene.deck_manager.discard_pile.size()))
	_check(not scene.invisible_semut_active, "Invisible Semut harus terkonsumsi")
	scene.current_stage_effect = ""

	# Vain Preservation: corruption +8
	gm.corruption = 0
	gm.joker_slots[0] = JokerFactory.create_by_type(JokerData.JokerType.VAIN_PRESERVATION)
	gm.joker_slots[0].reveal()
	gm.joker_slots[1] = null
	scene.jp_manager.reset_for_duel(1)
	scene._update_joker_display()
	_check(scene.activate_joker(0), "Vain Preservation harus bisa aktif")
	_check(gm.corruption == 8, "Vain Preservation harus menambah corruption 8, dapat " + str(gm.corruption))

	# --- kalah normal: tombol Kembali, corruption tidak naik ---
	scene._show_overlay_lose()
	_check(scene.overlay.visible, "Overlay kalah harus tampil")
	_check(scene.btn_stop.text == "Kembali", "Tombol kalah normal harus Kembali")
	_check(gm.corruption == 8, "Kalah normal tidak boleh menambah corruption")

	# --- menang normal (story): flag, hadiah joker, dan save ---
	gm.story_mode = true
	gm.corruption = 0
	gm.combat_wins = 0
	gm.pending_joker_reward = -1
	gm.joker_slots = [null, null]
	scene.overlay.visible = false
	scene.current_score = 299
	scene.hands_played = 0
	scene.max_hands = 4
	_select(scene, [scene.deck_manager.hand[0]])
	scene._on_play_pressed()
	_check(scene.overlay.visible and scene.overlay_title.text == "VICTORY", "Harus menang saat skor >= target")
	_check(gm.normal_combat_cleared, "normal_combat_cleared harus true")
	_check(gm.pending_joker_reward >= 0, "Hadiah Joker harus diantrikan")
	_check(gm.has_save(), "Save harus dibuat setelah menang")

	var expected_reward = gm.pending_joker_reward
	gm.reset_progress()
	_check(not gm.normal_combat_cleared, "reset_progress harus membersihkan flag")
	_check(gm.load_progress(), "load_progress harus berhasil")
	_check(gm.normal_combat_cleared, "load_progress harus memulihkan normal_combat_cleared")
	_check(gm.pending_joker_reward == expected_reward, "load_progress harus memulihkan hadiah Joker")

	# --- reward joker masuk slot yang dipilih ---
	var reward_joker = gm.take_pending_joker(1)
	_check(reward_joker != null, "Hadiah Joker harus bisa diambil")
	_check(gm.joker_slots[1] != null and gm.joker_slots[0] == null, "Joker hadiah harus masuk slot pilihan")
	_check(gm.pending_joker_reward == -1, "Hadiah Joker harus dikosongkan setelah diambil")
	_check(gm.unlocked_jokers.has(expected_reward), "Joker hadiah harus tercatat di profile")
	gm.unlocked_jokers.clear()
	gm.load_profile()
	_check(gm.unlocked_jokers.has(expected_reward), "Unlocked Joker harus tersimpan di profile")

	gm.clear_save()
	gm.save_path = old_path
	gm.clear_profile()
	gm.profile_path = old_profile_path
	scene.queue_free()
	await process_frame

	if _failed:
		print("FAIL: test_combat")
		quit(1)
	else:
		print("OK: CombatScene joker effects + save/load")
		quit(0)
