extends SceneTree

## Jalankan: godot --headless --path . --script res://tests/test_story.gd
## Cek alur cerita baru (Act 1 → Act 3 → Act 0), Peta Wilayah, Arcana, Devil's Bargain,
## gold, potion, endless leaderboard, MusicManager, dan GameplaySfx.

var _failed := false

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error("FAIL: " + message)
		print("FAIL: " + message)

func _add(scene_path: String):
	var scene = load(scene_path).instantiate()
	root.add_child(scene)
	await process_frame
	return scene

func _advance_cutscene(scene, max_steps: int = 200) -> void:
	for i in max_steps:
		if scene._finished:
			return
		if scene._choice_box.visible:
			return
		scene._advance()
		await process_frame

func _open_special_choices(area) -> void:
	area._open_special_menu()
	await process_frame
	# Maju satu langkah agar pilihan menu muncul.
	if area._dialogue_panel.visible and not area._choices_active:
		area._advance_dialogue()
		await process_frame

func _run() -> void:
	var gm = root.get_node_or_null("GameManager")
	if gm == null:
		print("FAIL: GameManager tidak tersedia")
		quit(1)
		return
	var old_path: String = gm.save_path
	var old_profile: String = gm.profile_path
	gm.save_path = "user://test_story_save.cfg"
	gm.profile_path = "user://test_story_profile.cfg"
	gm.clear_save()
	gm.clear_profile()
	gm.reset_progress()
	gm.story_mode = true

	# ── Autoload baru ──
	_check(root.get_node_or_null("MusicManager") != null, "Autoload MusicManager harus ada")
	_check(root.get_node_or_null("GameplaySfx") != null, "Autoload GameplaySfx harus ada")
	var mm = root.get_node("MusicManager")
	_check(mm.has_track("menu"), "Track menu harus ada")
	_check(mm.has_track("act1"), "Track act1 harus ada")
	_check(mm.has_track("act0"), "Track act0 harus ada")
	_check(mm.has_track("ending_joker"), "Track ending_joker harus ada")
	_check(mm.has_track("ending_jester"), "Track ending_jester harus ada")
	_check(mm.has_track("infinity"), "Track infinity harus ada")
	mm.play_track("menu")
	_check(mm.get_current_track() == "menu", "MusicManager harus mencatat track aktif")
	var sfx = root.get_node("GameplaySfx")
	_check(sfx.has_sound("card_play"), "SFX card_play harus ada")
	_check(sfx.has_sound("victory_sting"), "SFX victory_sting harus ada")

	# ── Data boss arcana ──
	for mode in ["boss", "boss_chariot", "boss_justice", "boss_death", "boss_judgement"]:
		var boss: BossData = BossData.get_boss_for_mode(mode)
		_check(boss != null and boss.stages.size() >= 2, "Boss untuk mode " + mode + " harus punya >= 2 stage")
		_check(BossData.get_narrative_phases_for_mode(mode).size() >= 2,
			"Boss mode " + mode + " harus punya narrative phase")
	_check(BossData.is_arcana_mode("boss_death"), "boss_death harus terdeteksi arcana")
	_check(not BossData.is_arcana_mode("boss"), "boss Lovers bukan arcana mode")
	_check(BossData.get_arcana_id_for_mode("boss_chariot") == "chariot", "Arcana id chariot salah")

	# ── Act 1 Prologue ──
	gm.reset_progress()
	gm.story_mode = true
	var act1 = await _add("res://scenes/screens/Act1Prologue.tscn")
	_check(act1._bg_tex.texture != null, "Act1 harus punya background")
	await _advance_cutscene(act1)
	_check(act1._finished, "Act1 harus selesai setelah semua step dilalui")
	_check(gm.act1_done, "act1_done harus true setelah Act1 selesai")
	_check(gm.has_save(), "Act1 harus membuat save")
	act1.queue_free()
	await process_frame

	# ── ExploreArea: Joker discovery sekali per run ──
	gm.reset_progress()
	gm.story_mode = true
	gm.current_area = "halaman"
	var area = await _add("res://scenes/world/ExploreArea.tscn")
	_check(area._area_id == "halaman", "ExploreArea harus memuat area current_area")
	area._interact()
	for i in 20:
		if area._dialogue_panel.visible and not area._choices_active:
			area._advance_dialogue()
		elif area._choices_active:
			break
		await process_frame
	_check(area._choices_active, "Tawaran Joker area harus muncul setelah intro")
	# Pilih "Ambil kartu"
	area._on_choice_pressed(0)
	_check(gm.is_area_discovered("halaman"), "Area harus ditandai discovered setelah ambil Joker")
	var got_joker = false
	for j in gm.joker_slots:
		if j != null and j.joker_type == JokerData.JokerType.THE_INVISIBLE_SEMUT:
			got_joker = true
	if gm.joker_inventory != null and gm.joker_inventory.joker_type == JokerData.JokerType.THE_INVISIBLE_SEMUT:
		got_joker = true
	_check(got_joker, "Joker area (The Invisible Semut) harus didapat")
	# Tutup semua dialog lanjutan (hasil + menu jika ada)
	for i in 12:
		if not area._dialogue_panel.visible:
			break
		if area._choices_active:
			area._on_choice_pressed(area._pending_choices.size() - 1)
		else:
			area._advance_dialogue()
		await process_frame
	_check(not area._dialogue_panel.visible and not area._busy,
		"Interaksi halaman harus selesai (tanpa menu khusus)")
	# Interaksi kedua: Joker tidak boleh ditawarkan lagi
	area._interact()
	for i in 20:
		if area._choices_active:
			break
		if not area._dialogue_panel.visible:
			break
		area._advance_dialogue()
		await process_frame
	_check(not area._choices_active, "Joker area tidak boleh ditawarkan dua kali")
	area._end_interaction()
	area.queue_free()
	await process_frame

	# ── ExploreArea: toko Potion JP ──
	gm.reset_progress()
	gm.story_mode = true
	gm.current_area = "pasar"
	gm.gold = 50
	gm.discovered_areas.append("pasar")
	var shop = await _add("res://scenes/world/ExploreArea.tscn")
	await _open_special_choices(shop)
	_check(shop._choices_active, "Menu toko harus muncul")
	var bought := false
	for i in shop._pending_choices.size():
		if str(shop._pending_choices[i]["text"]).begins_with("Beli Potion"):
			shop._on_choice_pressed(i)
			bought = true
			break
	_check(bought, "Harus ada pilihan beli Potion JP")
	_check(gm.gold == 20, "Beli potion harus mengurangi 30 gold (sisa 20), dapat " + str(gm.gold))
	_check(gm.potion_jp == 1, "Potion JP harus bertambah 1")
	shop.queue_free()
	await process_frame

	# ── ExploreArea: Wheel of Fortune + Devil's Bargain ──
	gm.reset_progress()
	gm.story_mode = true
	gm.current_area = "judi"
	gm.discovered_areas.append("judi")
	var gamble = await _add("res://scenes/world/ExploreArea.tscn")
	# Roda
	gamble._spin_wheel()
	_check(gm.wheel_spins_left == 2, "Wheel of Fortune harus mengurangi sisa putaran")
	var gold_before: int = gm.gold
	await _open_special_choices(gamble)
	var devil_idx := -1
	for i in gamble._pending_choices.size():
		if str(gamble._pending_choices[i]["text"]).begins_with("The Devil's Bargain"):
			devil_idx = i
			break
	_check(devil_idx >= 0, "Menu judi harus punya The Devil's Bargain")
	gamble._on_choice_pressed(devil_idx)
	await process_frame
	if gamble._dialogue_panel.visible and not gamble._choices_active:
		gamble._advance_dialogue()
		await process_frame
	_check(gamble._choices_active, "Dialog Devil's Bargain harus muncul")
	gamble._devil_climb()
	_check(gm.devil_step == 1, "Devil's Bargain harus naik ke tangga 1")
	_check(gm.gold == gold_before + 12, "Tangga 1 memberi 12 gold")
	_check(gm.corruption == 1, "Tangga 1 menaikkan corruption 1")
	gm.devil_step = 6
	gm.devil_done = false
	var potion_before: int = gm.potion_jp
	var res = DevilsBargain.climb(gm)
	_check(bool(res.get("finished", false)), "Tangga ke-7 harus menyelesaikan Devil's Bargain")
	_check(gm.devil_done, "devil_done harus true setelah tangga 7")
	_check(gm.potion_jp == potion_before + 1, "Tangga ke-7 harus memberi Potion JP")
	_check(not DevilsBargain.can_climb(gm), "Tidak boleh mendaki lagi setelah selesai")
	gamble.queue_free()
	await process_frame

	# ── ExploreArea: Altar Arcana → combat mode ──
	gm.reset_progress()
	gm.story_mode = true
	gm.current_area = "kuil"
	var altar = await _add("res://scenes/world/ExploreArea.tscn")
	await _open_special_choices(altar)
	_check(altar._choices_active, "Menu altar Arcana harus muncul")
	var found_chariot := false
	for i in altar._pending_choices.size():
		if str(altar._pending_choices[i]["text"]).contains("The Chariot"):
			found_chariot = true
	_check(found_chariot, "Altar harus menampilkan The Chariot")
	altar.queue_free()
	await process_frame

	# ── CombatScene: mode boss arcana ──
	gm.reset_progress()
	gm.story_mode = true
	gm.combat_mode = "boss_chariot"
	gm.combat_tutorial_done = true
	var c1 = await _add("res://scenes/combat/CombatScene.tscn")
	_check(c1.is_boss_fight, "Combat mode boss_chariot harus boss fight")
	_check(c1.boss_data.display_name == "THE CHARIOT", "Boss harus The Chariot")
	_check(c1.narrative_phases.size() >= 2, "Narrative phase Chariot harus termuat")
	# Efek hands_3 di stage 2
	c1.current_boss_stage = 1
	c1._apply_boss_stage(1)
	_check(c1.max_hands == 3, "Efek hands_3 harus membatasi 3 hands")
	# Menang arcana → mark arcana, gold
	c1._show_overlay_boss_defeated()
	_check(gm.is_arcana_defeated("chariot"), "Arcana chariot harus tercatat defeated")
	_check(gm.gold == gm.GOLD_REWARD_BOSS, "Menang boss arcana harus memberi gold")
	c1.queue_free()
	await process_frame

	# ── CombatScene: Death mark visual ──
	gm.reset_progress()
	gm.story_mode = true
	gm.combat_mode = "boss_death"
	gm.combat_tutorial_done = true
	var c2 = await _add("res://scenes/combat/CombatScene.tscn")
	c2._show_overlay_boss_defeated()
	_check(gm.death_marked, "Menang Death harus mengubah visual Jester permanen")
	_check(gm.is_arcana_defeated("death"), "Arcana death harus tercatat")
	c2.queue_free()
	await process_frame

	# ── Potion JP di combat ──
	gm.reset_progress()
	gm.story_mode = true
	gm.combat_mode = "normal"
	gm.combat_tutorial_done = true
	gm.potion_jp = 1
	var c3 = await _add("res://scenes/combat/CombatScene.tscn")
	_check(c3.btn_potion != null, "Tombol Potion harus ada di combat")
	var jp_before: int = c3.jp_manager.jp_current
	c3._on_potion_pressed()
	_check(gm.potion_jp == 0, "Potion harus berkurang setelah dipakai")
	_check(c3.jp_manager.jp_current == min(c3.jp_manager.jp_max, jp_before + 5), "Potion harus memulihkan 5 JP")
	c3.queue_free()
	await process_frame

	# ── Menang normal story → gold ──
	gm.reset_progress()
	gm.story_mode = true
	gm.combat_mode = "normal"
	gm.combat_tutorial_done = true
	var c4 = await _add("res://scenes/combat/CombatScene.tscn")
	c4.current_score = 999
	c4._show_overlay_win()
	_check(gm.gold == gm.GOLD_REWARD_NORMAL, "Menang combat normal story harus memberi gold")
	_check(gm.normal_combat_cleared, "normal_combat_cleared harus true")
	c4.queue_free()
	await process_frame

	# ── Endless: leaderboard ──
	gm.reset_progress()
	gm.story_mode = false
	gm.combat_mode = "normal"
	gm.combat_tutorial_done = true
	var c5 = await _add("res://scenes/combat/CombatScene.tscn")
	c5.current_score = 500
	c5._show_overlay_win()
	c5.stage = 3
	c5._on_stop_pressed()
	await process_frame
	_check(gm.endless_leaderboard.size() == 1, "Endless harus mencatat hasil ke leaderboard")
	_check(int(gm.endless_leaderboard[0]["stage"]) == 3, "Leaderboard harus menyimpan stage")
	# Profil persist
	gm.unlocked_jokers.clear()
	gm.endless_leaderboard.clear()
	gm.load_profile()
	_check(gm.endless_leaderboard.size() == 1, "Leaderboard harus tersimpan di profile")
	c5.queue_free()
	await process_frame

	# ── Act 3 Nadir ──
	gm.reset_progress()
	gm.story_mode = true
	var act3 = await _add("res://scenes/screens/Act3Nadir.tscn")
	_check(act3._bg_tex.texture != null, "Act3 harus punya background")
	await _advance_cutscene(act3)
	_check(act3._finished, "Act3 harus selesai")
	_check(gm.act3_done, "act3_done harus true")
	_check(gm.combat_mode == "boss", "Act3 harus mengarahkan ke boss The Lovers")
	act3.queue_free()
	await process_frame

	# ── Act 0: pilihan ending sesuai tier corruption ──
	# tier jester: hanya Jester
	gm.reset_progress()
	gm.story_mode = true
	gm.corruption = 10
	var act0 = await _add("res://scenes/screens/Act0Ending.tscn")
	await _advance_cutscene(act0)
	_check(act0._choice_box.visible, "Act0 harus menampilkan pilihan ending")
	_check(act0._choice_buttons.size() == 2, "Act0 harus punya 2 pilihan ending")
	_check(act0._choice_buttons[0].disabled, "Tier jester: pilihan Joker harus disabled")
	_check(not act0._choice_buttons[1].disabled, "Tier jester: pilihan Jester harus aktif")
	# pilih Jester
	act0._on_choice_pressed(act0._steps[act0._step_index]["choices"][1])
	await _advance_cutscene(act0)
	_check(act0._finished, "Act0 ending Jester harus selesai")
	_check(gm.ending_seen == "jester", "ending_seen harus jester")
	_check(gm.endings_unlocked.has("jester"), "Ending jester harus unlock di profil")
	_check(not gm.has_save(), "Save harus dihapus setelah ending")
	act0.queue_free()
	await process_frame

	# tier joker: hanya Joker
	gm.reset_progress()
	gm.story_mode = true
	gm.corruption = 85
	var act0b = await _add("res://scenes/screens/Act0Ending.tscn")
	await _advance_cutscene(act0b)
	_check(act0b._choice_buttons[0].disabled == false, "Tier joker: pilihan Joker harus aktif")
	_check(act0b._choice_buttons[1].disabled, "Tier joker: pilihan Jester harus disabled")
	act0b._on_choice_pressed(act0b._steps[act0b._step_index]["choices"][0])
	await _advance_cutscene(act0b)
	_check(gm.ending_seen == "joker", "ending_seen harus joker")
	_check(gm.endings_unlocked.has("joker"), "Ending joker harus unlock")
	act0b.queue_free()
	await process_frame

	# tier grey: keduanya aktif
	gm.reset_progress()
	gm.story_mode = true
	gm.corruption = 50
	var act0c = await _add("res://scenes/screens/Act0Ending.tscn")
	await _advance_cutscene(act0c)
	_check(not act0c._choice_buttons[0].disabled and not act0c._choice_buttons[1].disabled,
		"Tier grey: kedua pilihan harus aktif")
	act0c.queue_free()
	await process_frame

	# ── ExploreMenu ──
	gm.reset_progress()
	gm.story_mode = true
	var menu = await _add("res://scenes/screens/ExploreMenu.tscn")
	_check(menu._buttons.size() == 8, "ExploreMenu harus menampilkan 8 area")
	menu._on_area_pressed("pasar")
	await process_frame
	_check(gm.current_area == "pasar", "Memilih area harus menyimpan current_area")
	menu.queue_free()
	await process_frame

	# ── Save/load roundtrip untuk field baru ──
	gm.reset_progress()
	gm.story_mode = true
	gm.gold = 77
	gm.potion_jp = 2
	gm.act1_done = true
	gm.act3_done = true
	gm.death_marked = true
	gm.arcana_defeated.clear()
	gm.arcana_defeated.append("chariot")
	gm.arcana_defeated.append("justice")
	gm.discovered_areas.clear()
	gm.discovered_areas.append("halaman")
	gm.wheel_spins_left = 1
	gm.devil_step = 3
	gm.devil_done = false
	gm.current_area = "kuil"
	gm.save_progress()
	gm.reset_progress()
	_check(gm.load_progress(), "load_progress harus berhasil")
	_check(gm.gold == 77, "Gold harus tersimpan")
	_check(gm.potion_jp == 2, "Potion JP harus tersimpan")
	_check(gm.act1_done and gm.act3_done, "Flag Act harus tersimpan")
	_check(gm.death_marked, "death_marked harus tersimpan")
	_check(gm.arcana_defeated.size() == 2, "arcana_defeated harus tersimpan")
	_check(gm.discovered_areas == ["halaman"], "discovered_areas harus tersimpan")
	_check(gm.wheel_spins_left == 1, "wheel_spins_left harus tersimpan")
	_check(gm.devil_step == 3, "devil_step harus tersimpan")
	_check(gm.current_area == "kuil", "current_area harus tersimpan")

	gm.clear_save()
	gm.save_path = old_path
	gm.clear_profile()
	gm.profile_path = old_profile

	if _failed:
		print("FAIL: test_story")
		quit(1)
	else:
		print("OK: Story Acts + Explore + Arcana + Devil's Bargain + Endless leaderboard")
		quit(0)
