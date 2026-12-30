extends Node2D

const INTERACT_RADIUS = 100.0

@onready var dialogue_box   : Control = $UI/DialogueBox
@onready var label_speaker  : Label   = $UI/DialogueBox/VBox/LabelSpeaker
@onready var label_text     : Label   = $UI/DialogueBox/VBox/LabelText
@onready var btn_next       : Button  = $UI/DialogueBox/VBox/HBox/BtnNext
@onready var btn_close      : Button  = $UI/DialogueBox/VBox/HBox/BtnClose
@onready var btn_choice_1   : Button  = $UI/DialogueBox/VBox/HBox/BtnChoice1
@onready var btn_choice_2   : Button  = $UI/DialogueBox/VBox/HBox/BtnChoice2
@onready var task_label     : RichTextLabel = $UIPopUp/TaskTracker
@onready var popup_panel    : PanelContainer = $UIPopUp/PopupPanel
@onready var popup_text     : Label = $UIPopUp/PopupPanel/Vbox/PopupText
@onready var btn_popup_close: Button = $UIPopUp/PopupPanel/Vbox/BtnClose

var _dialogue_queue  : Array[String] = []
var _current_speaker : String = ""
var _player          : Node   = null
var _pending_choices : Array  = []
var _after_popup_close: Callable = Callable()
var _choice_buttons : Array[Button] = []
var _gold_label : Label
var _btn_explore : Button

func _ready():
	if MusicManager != null:
		MusicManager.play_track("hub")
	$UI.visible = true
	dialogue_box.hide()
	popup_panel.hide()
	_build_hub_widgets()
	btn_close.grab_focus()
	btn_next.pressed.connect(_advance_dialogue)
	btn_close.pressed.connect(_close_dialogue)
	btn_choice_1.pressed.connect(_on_choice_pressed.bind(0))
	btn_choice_2.pressed.connect(_on_choice_pressed.bind(1))
	btn_choice_1.hide()
	btn_choice_2.hide()

	btn_popup_close.pressed.connect(_on_popup_close)

	_refresh_npc_states()
	_refresh_task_tracker()

	var offer_pending := GameManager.pending_joker_reward >= 0

	# Tampilkan popup sekali saat kembali dari combat yang menang
	if GameManager.normal_combat_cleared and not GameManager.combat_cleared_popup_shown:
		GameManager.combat_cleared_popup_shown = true
		GameManager.save_progress()
		_show_popup(POPUP_TEXTS["combat_cleared"])
		if offer_pending:
			_after_popup_close = _offer_pending_joker_reward
	elif offer_pending:
		call_deferred("_offer_pending_joker_reward")

func _build_hub_widgets() -> void:
	_gold_label = Label.new()
	_gold_label.position = Vector2(940, 18)
	_gold_label.size = Vector2(190, 24)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_gold_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_gold_label.add_theme_constant_override("shadow_offset_x", 2)
	_gold_label.add_theme_constant_override("shadow_offset_y", 2)
	_gold_label.text = "Gold: " + str(GameManager.gold) + "   Potion JP: " + str(GameManager.potion_jp)
	$UI.add_child(_gold_label)
	_btn_explore = Button.new()
	_btn_explore.text = "Jelajahi Istana & Kota"
	_btn_explore.position = Vector2(884, 46)
	_btn_explore.custom_minimum_size = Vector2(246, 34)
	_btn_explore.pressed.connect(_on_explore_pressed)
	$UI.add_child(_btn_explore)

func _on_explore_pressed() -> void:
	if dialogue_box.visible or popup_panel.visible or GameManager.pending_joker_reward >= 0:
		return
	get_tree().change_scene_to_file("res://scenes/screens/ExploreMenu.tscn")

func _get_player() -> Node:
	if _player != null and is_instance_valid(_player):
		return _player
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]
	return _player

func _update_player_lock() -> void:
	var p := _get_player()
	if p == null or not p.has_method("set_movement_locked"):
		return
	var locked := dialogue_box.visible or popup_panel.visible or GameManager.pending_joker_reward >= 0
	p.set_movement_locked(locked)

func _on_ready_deferred() -> void:
	_update_player_lock()

func _notification(what):
	if what == NOTIFICATION_READY:
		call_deferred("_on_ready_deferred")
		
func _refresh_npc_states() -> void:
	var magician = _get_npc("magician")
	var emperor  = _get_npc("emperor")
	var priestess = _get_npc("priestess")

	if priestess:
		priestess.set_locked(false)  # selalu unlock duluan
	if emperor:
		emperor.set_locked(not GameManager.talked_to_priestess)
	if magician:
		magician.set_locked(not GameManager.talked_to_emperor)

func _get_npc(type: String) -> Node:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.npc_type == type:
			return npc
	return null

func _process(_delta):
	if _player == null:
		return
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.is_locked:
			npc.hide_indicator()
			continue
		var dist = _player.global_position.distance_to(npc.global_position)
		if dist < INTERACT_RADIUS:
			npc.show_indicator()
		else:
			npc.hide_indicator()

func _input(event):
	if popup_panel.visible:
		return
	if event.is_action_pressed("interact") and dialogue_box.visible and _pending_choices.is_empty():
		_advance_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not dialogue_box.visible:
		_try_interact()
		get_viewport().set_input_as_handled()

func _try_interact():
	if _player == null or dialogue_box.visible or popup_panel.visible:
		return
	if GameManager.pending_joker_reward >= 0:
		return
	var closest_npc : Node  = null
	var closest_dist: float = INTERACT_RADIUS
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.is_locked:
			continue
		var dist = _player.global_position.distance_to(npc.global_position)
		if dist < closest_dist:
			closest_dist = dist
			closest_npc  = npc
	if closest_npc == null:
		return
	match closest_npc.npc_type:
		"magician":  _talk_magician()
		"emperor":   _talk_emperor()
		"priestess": _talk_priestess()

# ── NPC TALKS ─────────────────────────────────────

func _talk_priestess():
	var tier = GameManager.get_corruption_tier()
	var lines: Array[String] = []
	match tier:
		"jester":
			lines = [
				"...",
				"*Sang Peramal Bisu menatapmu — bukan dengan heran, tapi dengan sesuatu yang menyerupai pengenalan.*",
				"*Seperti ia sudah pernah melihat matamu sebelumnya. Berkali-kali.*",
				"*Tanpa kata, tanpa penjelasan, ia menyodorkan sebuah kartu ke tanganmu.*",
				"*Nightly Prowess — kekuatan yang hanya muncul di kegelapan.*",
				"*Ia berpaling. Audiensmu sudah selesai.*",
			]
		"grey":
			lines = [
				"...",
				"*Ia mengulurkan tangan sejenak — lalu berhenti.*",
				"*Matanya membaca sesuatu di wajahmu yang bahkan kau sendiri belum menyadarinya.*",
				"*Akhirnya ia menyerahkan kartu itu. Dengan ekspresi yang tidak bisa kau baca.*",
				"*Nightly Prowess. Hadiah, atau peringatan — kau tidak tahu.*",
			]
		"joker":
			lines = [
				"*Ia berpaling saat kau mendekat.*",
				"*Pertama kalinya.*",
				"*Namun tangannya — seperti gerak refleks — masih menyodorkan kartu itu ke belakang.*",
				"*Nightly Prowess. Mungkin kebiasaan lama yang tidak bisa ia hentikan.*",
			]

	_open_dialogue("The High Priestess", lines, [], func():
		if not GameManager.talked_to_priestess:
			GameManager.complete_talk("priestess")
			GameManager.offer_joker(JokerData.JokerType.NIGHTLY_PROWESS)
			_refresh_npc_states()
			_refresh_task_tracker()
			_offer_pending_joker_reward()
	)

func _talk_emperor():
	var tier = GameManager.get_corruption_tier()
	var lines: Array[String] = []
	match tier:
		"jester":
			lines = [
				"Badut! Sudah siang. Kau seharusnya menghibur, bukan melamun.",
				"...",
				"*Raja menatapmu lebih lama dari biasanya. Sesuatu di matamu membuatnya terdiam.*",
				"\"Kau tampak berbeda hari ini. Lebih... berat.\"",
				"*Dengan gerakan yang hampir terlihat malas, ia mendorong sesuatu ke tepi meja.*",
				"\"Ambil itu. Jangan tanya kenapa. Dan jangan ganggu aku lagi.\"",
				"*The Oily Torch — obor yang membakar lebih terang, tapi juga membakar lebih jauh.*",
			]
		"grey":
			lines = [
				"Kau tampak aneh belakangan ini.",
				"Para penasihat mulai membicarakanmu. Badut yang terlalu banyak tahu.",
				"*Ia membuka laci mejanya. Mengambil sesuatu.*",
				"\"Aku tidak tahu mengapa aku melakukan ini. Mungkin karena kau satu-satunya yang masih terlihat... peduli.\"",
				"*The Oily Torch berpindah tangan.*",
				"\"Gunakan dengan bijak. Atau jangan gunakan sama sekali.\"",
			]
		"joker":
			lines = [
				"Aku tidak mau melihatmu hari ini.",
				"*Namun amplop di mejanya sudah disiapkan — seolah ia tahu kau akan datang.*",
				"\"Ambil. Pergi. Jangan kembali sampai kau punya alasan yang lebih baik untuk ada di sini.\"",
				"*The Oily Torch. Bahkan dalam kemarahannya, ia masih menyiapkan ini.*",
			]

	_open_dialogue("The Emperor", lines, [], func():
		if not GameManager.talked_to_emperor:
			GameManager.complete_talk("emperor")
			GameManager.offer_joker(JokerData.JokerType.THE_OILY_TORCH)
			_refresh_npc_states()
			_refresh_task_tracker()
			_offer_pending_joker_reward()
	)
	
func _talk_magician():
	var tier = GameManager.get_corruption_tier()
	var lines: Array[String] = []
	match tier:
		"jester":
			lines = [
				"Ah, si pelawak malam.",
				"*Sang Alkemis tidak menyapamu seperti biasa. Ia menatap tanganmu.*",
				"\"Tangan itu... sudah berbeda dari terakhir kali. Kau berlatih.\"",
				"\"Aku tidak tahu apa yang kau tanggung. Tapi aku tahu cara membantumu mempersiapkan diri.\"",
				"\"Latihan malam — lawan dirimu sendiri dulu sebelum menghadapi yang lebih besar.\"",
			]
		"grey":
			lines = [
				"Matamu semakin berat hari ini.",
				"\"Aku pernah melihat mata seperti itu. Orang yang menanggung sesuatu terlalu lama.*",
				"\"Latihan tidak akan menghapus beban itu. Tapi mungkin... bisa memberimu cara untuk membawanya.\"",
			]
		"joker":
			lines = [
				"...",
				"\"Kau masih di sini.\"",
				"\"Aku kira kau sudah pergi ke tempat yang tidak bisa aku ikuti.\"",
				"\"Latihan masih tersedia. Jika kau masih mau.\"",
			]

	_open_dialogue("The Magician", lines, [
		{
			"text": "\"Iya. Aku siap.\"",
			"action": Callable(self, "_go_combat_normal")
		},
		{
			"text": "\"Belum sekarang.\"",
			"action": func(): pass
		},
	], func():
		if not GameManager.talked_to_magician:
			GameManager.complete_talk("magician")
			_refresh_task_tracker()
	)

func _give_joker_to_player(type: JokerData.JokerType) -> void:
	GameManager.unlock_joker(type)
	var joker = JokerFactory.create_by_type(type)
	if joker == null:
		return
	joker.reveal()
	for i in 2:
		if GameManager.joker_slots[i] == null:
			GameManager.joker_slots[i] = joker
			GameManager.save_progress()
			return
	if GameManager.joker_inventory == null:
		GameManager.joker_inventory = joker
	else:
		GameManager.joker_slots[0] = joker
	GameManager.save_progress()

# ── DIALOGUE ENGINE ────────────────────────────────

var _on_dialogue_end: Callable = Callable()

func _open_dialogue(speaker: String, lines: Array[String], choices: Array = [], on_end: Callable = Callable()) -> void:
	_current_speaker  = speaker
	_dialogue_queue   = lines.duplicate()
	_pending_choices  = choices
	_on_dialogue_end  = on_end
	btn_next.show()
	btn_close.show()
	_clear_choice_buttons()
	btn_choice_1.hide()
	btn_choice_2.hide()
	dialogue_box.show()
	_update_player_lock()
	_advance_dialogue()

func _close_dialogue():
	dialogue_box.hide()
	_dialogue_queue.clear()
	_pending_choices = []
	_clear_choice_buttons()
	btn_next.show()
	btn_close.show()
	btn_choice_1.hide()
	btn_choice_2.hide()
	if _on_dialogue_end.is_valid():
		var callback := _on_dialogue_end
		_on_dialogue_end = Callable()
		callback.call()
	_update_player_lock()
func _advance_dialogue():
	if not _dialogue_queue.is_empty():
		btn_next.grab_focus()
		label_speaker.text = _current_speaker
		label_text.text    = _dialogue_queue.pop_front()
		if _dialogue_queue.is_empty() and not _pending_choices.is_empty():
			_show_choices()
		return
	if _pending_choices.is_empty():
		_close_dialogue()

func _clear_choice_buttons() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_choice_buttons.clear()

func _show_choices():
	btn_next.hide()
	btn_close.hide()
	_clear_choice_buttons()
	btn_choice_1.hide()
	btn_choice_2.hide()
	var row := btn_choice_1.get_parent()
	for i in _pending_choices.size():
		var btn := Button.new()
		btn.text = _pending_choices[i]["text"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_choice_pressed.bind(i))
		row.add_child(btn)
		_choice_buttons.append(btn)
	if _choice_buttons.size() > 0:
		_choice_buttons[0].grab_focus()

func _on_choice_pressed(index: int):
	if index >= _pending_choices.size():
		return
	var choice = _pending_choices[index]
	_pending_choices = []
	_close_dialogue()
	if choice.has("action"):
		choice["action"].call()

# ── COMBAT TRANSITIONS ────────────────────────────

func _go_combat_normal():
	GameManager.combat_mode = "normal"
	get_tree().change_scene_to_file("res://scenes/combat/CombatScene.tscn")

# ── MAP TRANSITIONS ────────────────────────────
func _can_enter_prison() -> bool:
	return not (dialogue_box.visible or popup_panel.visible or GameManager.pending_joker_reward >= 0)

func _on_to_prison_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if not _can_enter_prison():
		return
	GameManager.target_spawn_node = "SpawnPoint"
	get_tree().change_scene_to_file("res://scenes/world/Prison.tscn")
func _refresh_task_tracker() -> void:
	var lines: Array[String] = []
	
	_add_task(lines, "Temui The High Priestess", GameManager.talked_to_priestess, not GameManager.talked_to_priestess)
	_add_task(lines, "Temui The Emperor", GameManager.talked_to_emperor, GameManager.talked_to_priestess and not GameManager.talked_to_emperor)
	_add_task(lines, "Temui The Magician", GameManager.talked_to_magician, GameManager.talked_to_emperor and not GameManager.talked_to_magician)
	_add_task(lines, "Latihan Malam", GameManager.normal_combat_cleared, GameManager.talked_to_magician and not GameManager.normal_combat_cleared)
	if not GameManager.normal_combat_cleared:
		_add_task(lines, "???", false, false)
	else:
		_add_task(lines, "Kalahkan The Lovers (di Penjara)", GameManager.boss_defeated, not GameManager.boss_defeated)
	_add_task(lines, "Jelajahi Istana & Kota", false, GameManager.talked_to_magician and not GameManager.boss_defeated)
	
	task_label.text = "\n".join(lines)

func _add_task(lines: Array, text: String, done: bool, active: bool) -> void:
	if done:
		lines.append("[color=#555555][s]" + text + "[/s][/color]")
	elif active:
		lines.append("[color=#C99229]▶ " + text + "[/color]")
	else:
		lines.append("[color=#333333]  " + text + "[/color]")

func _show_popup(text: String) -> void:
	popup_text.text = text
	popup_panel.show()
	btn_popup_close.grab_focus()
	_update_player_lock()

func _on_popup_close() -> void:
	popup_panel.hide()
	_update_player_lock()
	if _after_popup_close.is_valid():
		var callback := _after_popup_close
		_after_popup_close = Callable()
		callback.call()

func _joker_name(slot_index: int) -> String:
	var joker = GameManager.joker_slots[slot_index]
	return joker.display_name if joker != null else "[kosong]"

func _offer_pending_joker_reward() -> void:
	if GameManager.pending_joker_reward < 0:
		return
	var preview = JokerFactory.create_by_type(GameManager.pending_joker_reward)
	if preview == null:
		GameManager.pending_joker_reward = -1
		GameManager.save_progress()
		return
	var lines: Array[String] = [
		"*Sebuah kartu muncul di tanganmu.*",
		"*" + preview.display_name + "*\n" + preview.description + "\nCost: " + str(preview.jp_cost) + " JP",
	]
	var choices: Array = []
	for i in 2:
		if GameManager.joker_slots[i] == null:
			choices.append({
				"text": "Pasang di Slot " + str(i + 1) + " (kosong)",
				"action": _equip_pending_joker.bind(i)
			})
	if GameManager.joker_slots[0] != null and GameManager.joker_slots[1] != null:
		choices.append({
			"text": "Ganti Slot 1 (" + _joker_name(0) + ")",
			"action": _equip_pending_joker.bind(0)
		})
		choices.append({
			"text": "Ganti Slot 2 (" + _joker_name(1) + ")",
			"action": _equip_pending_joker.bind(1)
		})
	elif GameManager.joker_slots[0] != null or GameManager.joker_slots[1] != null:
		var occupied := 1 if GameManager.joker_slots[1] != null else 0
		choices.append({
			"text": "Ganti Slot " + str(occupied + 1) + " (" + _joker_name(occupied) + ")",
			"action": _equip_pending_joker.bind(occupied)
		})
	if GameManager.joker_inventory == null:
		choices.append({
			"text": "Simpan di Inventori",
			"action": _store_pending_joker
		})
	choices.append({
		"text": "Tolak Kartu",
		"action": _decline_pending_joker
	})
	_open_dialogue("The Jester", lines, choices)
	btn_close.hide()

func _store_pending_joker() -> void:
	var joker = GameManager.store_pending_joker()
	if joker == null:
		return
	CrispSfx.play("pop_up")
	_refresh_npc_states()
	_refresh_task_tracker()
	_show_popup("*" + joker.display_name + "* disimpan di inventori.\n\n" + joker.description)

func _decline_pending_joker() -> void:
	GameManager.decline_pending_joker()
	CrispSfx.play("cancel")
	_refresh_npc_states()
	_refresh_task_tracker()
	_show_popup("*Kartu itu memudar dari tanganmu...*\n\nKau memilih untuk menolaknya.")

func _equip_pending_joker(slot_index: int) -> void:
	var joker = GameManager.take_pending_joker(slot_index)
	if joker == null:
		return
	CrispSfx.play("gem")
	_refresh_npc_states()
	_refresh_task_tracker()
	_show_popup("*" + joker.display_name + "* terpasang di Slot " + str(slot_index + 1) + ".\n\n" + joker.description)

const POPUP_TEXTS = {
	"priestess_done": "*Suara dari antah berantah...*\n\n\"Ia tidak berkata apa-apa. Tapi tangannya menyodorkan sesuatu.\nMungkin ia tahu lebih banyak dari yang ia tunjukkan.\n\nTemui Raja selanjutnya.\"",
	"emperor_done": "*Suara itu kembali...*\n\n\"Bahkan yang paling keras pun kadang menyerahkan sesuatu tanpa alasan yang jelas.\n\nCari Sang Alkemis. Ia menunggumu.\"",
	"combat_cleared": "*Sesuatu bergeser di udara...*\n\n\"Kau sudah membuktikannya pada dirimu sendiri.\n\nAda sesuatu di ujung sana yang menunggumu. Kau tahu apa itu.\n\nPergi menuju penjara bawah\""
}
