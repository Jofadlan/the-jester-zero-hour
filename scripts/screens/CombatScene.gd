extends Node2D

@onready var score_label = $UI/ScoreLabel
@onready var target_label = $UI/TargetLabel
@onready var jp_label = $UI/JPLabel
@onready var hand_type_label = $UI/HandTypeLabel
@onready var hand_container = $UI/HandContainer
@onready var btn_play = $UI/BtnPlayHand
@onready var btn_discard = $UI/BtnDiscard
@onready var btn_sort_rank = $UI/BtnSortRank
@onready var btn_sort_suit = $UI/BtnSortSuit
@onready var overlay = $UI/Overlay
@onready var overlay_title = $UI/Overlay/VBoxContainer/Title
@onready var overlay_sub = $UI/Overlay/VBoxContainer/Sub
@onready var btn_continue = $UI/Overlay/VBoxContainer/BtnContinue
@onready var btn_stop = $UI/Overlay/VBoxContainer/BtnStop
@onready var deck_manager = $Managers/DeckManager
@onready var jp_manager = $Managers/JPManager
@onready var slot1_name = $UI/JokerPanel/Slot1Container/Slot1Name
@onready var slot2_name = $UI/JokerPanel/Slot2Container/Slot2Name
@onready var btn_slot1 = $UI/JokerPanel/Slot1Container/BtnSlot1
@onready var btn_slot2 = $UI/JokerPanel/Slot2Container/BtnSlot2
@onready var btn_joker1 = $UI/JokerPanel/Slot1Container/BtnSlot1
@onready var btn_joker2 = $UI/JokerPanel/Slot2Container/BtnSlot2
@onready var narrative_panel = $UI/NarrativePanel
@onready var narrative_text = $UI/NarrativePanel/VBoxContainer/NarrativeText
@onready var btn_choice1 = $UI/NarrativePanel/VBoxContainer/BtnChoice1
@onready var btn_choice2 = $UI/NarrativePanel/VBoxContainer/BtnChoice2
@onready var tutorial_panel = $UI/TutorialPanel
@onready var tutorial_text = $UI/TutorialPanel/VBoxContainer/TutorialText
@onready var btn_tutorial_next = $UI/TutorialPanel/VBoxContainer/BtnNext
@onready var joker_panel = $UI/JokerPanel
@export var card_sheet: Texture2D
@onready var btn_tutorial_skip: Button = $UI/TutorialPanel/VBoxContainer/BtnSkip
@onready var btn_potion: Button = $UI/BtnPotion

const FX_STAR := preload("res://addons/crisp_juice_free/scenes/star_burst_gold.tscn")
const FX_CONFETTI := preload("res://addons/crisp_juice_free/scenes/confetti_burst_01.tscn")
const FX_SHOCKWAVE := preload("res://addons/crisp_juice_free/scenes/ring_shockwave_white.tscn")
const POTION_JP_RESTORE := 5

var evaluator: HandEvaluator
var selected_cards: Array[Card] = []
var current_score: int = 0
var target_score: int = 300
var hands_played: int = 0
var max_hands: int = 4
var stage: int = 1
var hand_sort_mode: String = ""

#joker
var nightly_prowess_active: bool = false
var oily_torch_used: bool = false
var oily_torch_pending: bool = false
var invisible_semut_active: bool = false
var hidden_sinew_active: bool = false
var late_arrival_active: bool = false

#boss 
var is_boss_fight: bool = false
var boss_data: BossData = null
var current_boss_stage: int = 0
var current_stage_effect: String = ""
var narrative_phases: Array = []
var current_narrative: NarrativePhase = null

# Mode & meta
var _combat_mode: String = "normal"
var _is_arcana: bool = false
var _arcana_id: String = ""
var _endless_score_total: int = 0
var _potion_used_this_fight: bool = false
var _gold_awarded: bool = false
var _bgm_track: String = "combat"

# Hasil akhir combat: "", "win", "lose", "boss_defeated".
var _result: String = ""

var _tutorial_slides: Array[String] = [
	"*Suara muncul dari antah berantah, seperti bisikan yang tidak berasal dari mana-mana*\n\n\"Kau punya 7 kartu. Pilih hingga 5 kartu, lalu mainkan kombinasi terbaikmu. Skor akan terakumulasi hingga mencapai target.\n\nJika kartu tidak berguna — buang. Tapi ingat, membuang kartu menghabiskan JP.\"",

	"*Suara itu kembali, lebih pelan*\n\n\"Kombinasi yang bisa kau mainkan:\n\nHigh Card → Pair → Two Pair\nThree of a Kind → Straight → Flush\nFull House → Four of a Kind\nStraight Flush → Royal Flush\n\nSemakin tinggi kombinasi, semakin besar skormu.\"",

	"*Seperti seseorang yang sudah melihat ini ribuan kali*\n\n\"Jester Points — JP — adalah sumber dayamu. Digunakan untuk membuang kartu dan mengaktifkan Joker.\n\nJoker adalah kekuatan langka. Aktifkan dengan bijak — efeknya hanya berlaku satu hand.\"",

	"*Kau punya 2 slot Joker di kanan atas.*\n\n\"Joker yang kau dapat dari NPC atau hadiah kemenangan bisa dipasang di slot, disimpan di inventori, atau ditolak — dan yang ditolak hilang selamanya.\"\n\n\"Daftar lengkap semua Joker dan efeknya bisa kau baca kapan saja di menu jeda → Inventory → Glosarium Joker.\"",

	"*Terakhir*\n\n\"Target skor ada di layar. Capai sebelum hands habis.\n\nJika gagal... corruption menunggu.\n\nSelamat bermain, Jester. Atau apapun yang kau putuskan untuk menjadi.\""
]

var _tutorial_index: int = 0

const HAND_NAMES = {
	0: "High Card", 1: "Pair", 2: "Two Pair",
	3: "Three of a Kind", 4: "Straight", 5: "Flush",
	6: "Full House", 7: "Four of a Kind",
	8: "Straight Flush", 9: "Royal Flush"}

func _spawn_fx(scene: PackedScene, at: Vector2, scale_by: float = 1.0) -> void:
	CrispVfx.spawn(scene, $UI, at, scale_by)

func _overlay_center() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5

func _ready():
	evaluator = HandEvaluator.new()
	jp_manager.jp_changed.connect(_on_jp_changed)

	btn_play.pressed.connect(_on_play_pressed)
	btn_discard.pressed.connect(_on_discard_pressed)
	btn_sort_rank.pressed.connect(sort_hand.bind("rank"))
	btn_sort_suit.pressed.connect(sort_hand.bind("suit"))
	btn_joker1.pressed.connect(_on_joker_slot_pressed.bind(0))
	btn_joker2.pressed.connect(_on_joker_slot_pressed.bind(1))
	btn_continue.pressed.connect(_on_continue_pressed)
	btn_stop.pressed.connect(_on_stop_pressed)
	btn_choice1.pressed.connect(_on_choice_pressed.bind(0))
	btn_choice2.pressed.connect(_on_choice_pressed.bind(1))
	btn_tutorial_next.pressed.connect(_on_tutorial_next)
	btn_tutorial_skip.pressed.connect(_on_tutorial_skip)
	if btn_potion != null:
		btn_potion.pressed.connect(_on_potion_pressed)

	overlay.visible = false
	narrative_panel.visible = false
	_set_combat_ui_visible(false)

	# Setup combat berdasarkan mode
	_combat_mode = GameManager.combat_mode
	_is_arcana = BossData.is_arcana_mode(_combat_mode)
	_arcana_id = BossData.get_arcana_id_for_mode(_combat_mode)
	if GameManager.combat_mode.begins_with("boss"):
		is_boss_fight = true
		setup_boss_combat(BossData.get_boss_for_mode(_combat_mode))
	else:
		is_boss_fight = false
		setup_normal_combat()
		jp_manager.reset_for_duel(GameManager.get_joker_count())

	if MusicManager != null:
		_bgm_track = "combat"
		if is_boss_fight:
			_bgm_track = "boss"
		elif GameManager.death_marked:
			_bgm_track = "act3"
		MusicManager.play_track(_bgm_track)

	_register_corruption_tint()
	_update_ui()
	_update_joker_display()
	_update_potion_button()

	if GameManager.combat_tutorial_done:
		tutorial_panel.visible = false
		_set_combat_ui_visible(true)
		_deal_hand()
	else:
		_show_tutorial()

func _register_corruption_tint() -> void:
	# Accent: warna utama yang berubah gold -> deep red
	UICorruptionTint.register(score_label,     "theme_override_colors/font_color")
	UICorruptionTint.register(jp_label,        "theme_override_colors/font_color")
	UICorruptionTint.register(slot1_name,      "theme_override_colors/font_color")
	UICorruptionTint.register(slot2_name,      "theme_override_colors/font_color")

	# Muted: warna sekunder yang berubah lebih subtil
	UICorruptionTint.register(hand_type_label, "theme_override_colors/font_color", true)
	UICorruptionTint.register(target_label,    "theme_override_colors/font_color", true)

	UICorruptionTint.force_sync()

func _deal_hand():
	deck_manager.deal_hand()
	selected_cards.clear()
	_render_hand()
	_update_buttons()

func _render_hand():
	if hand_sort_mode != "":
		_apply_hand_sort()
	for child in hand_container.get_children():
		hand_container.remove_child(child)
		child.queue_free()
	for card in deck_manager.hand:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(64, 80)
		btn.text = ""
		if card in selected_cards:
			btn.modulate = Color(1.5, 1.2, 0.3)

		var sprite = Sprite2D.new()
		sprite.texture = card_sheet
		sprite.region_enabled = true
		sprite.region_rect = CardVisual.get_card_region(card)
		sprite.position = Vector2(32, 40)  # center dalam button
		btn.add_child(sprite)

		btn.pressed.connect(_on_card_pressed.bind(card, btn))
		hand_container.add_child(btn)

## Urutkan kartu di hand berdasarkan rank atau suit. Hanya saat combat.
func sort_hand(mode: String) -> void:
	if mode != "rank" and mode != "suit":
		return
	hand_sort_mode = mode
	_apply_hand_sort()
	_render_hand()

func _apply_hand_sort() -> void:
	var cards: Array[Card] = []
	cards.append_array(deck_manager.hand)
	if hand_sort_mode == "rank":
		cards.sort_custom(func(a, b):
			if a.rank != b.rank:
				return a.rank < b.rank
			return a.suit < b.suit
		)
	elif hand_sort_mode == "suit":
		cards.sort_custom(func(a, b):
			if a.suit != b.suit:
				return a.suit < b.suit
			return a.rank < b.rank
		)
	deck_manager.hand = cards
func _on_card_pressed(card: Card, btn: Button):
	if card in selected_cards:
		selected_cards.erase(card)
		btn.modulate = Color.WHITE
	else:
		if selected_cards.size() < 5:
			selected_cards.append(card)
			btn.modulate = Color(1.5, 1.2, 0.3)
	if GameplaySfx != null:
		GameplaySfx.play("card_select", 0.05)
	_update_buttons()
	if selected_cards.size() > 0:
		var result = evaluator.evaluate(selected_cards)
		hand_type_label.text = HAND_NAMES[result["hand_type"]] + \
			"  —  " + str(result["chips"]) + " × " + str(result["mult"])

func _on_play_pressed():
	if selected_cards.is_empty():
		return

	if late_arrival_active:
		# Skip hand ini — tidak mengurangi hands_played dan tidak memakan efek Joker lain.
		late_arrival_active = false
		hand_type_label.text = "✦ Late Arrival — hand ini tidak dihitung."
		for card in selected_cards:
			deck_manager.hand.erase(card)
			deck_manager.discard_pile.append(card)
		selected_cards.clear()
		deck_manager.refill_hand()
		_render_hand()
		_update_buttons()
		_update_joker_display()
		return
	
	var eval_result = evaluator.evaluate(selected_cards)
	var score = eval_result["score"]
	var nightly_used := false
	
	if nightly_prowess_active:
		var upgraded_type = min(eval_result["hand_type"] + 1, 9)
		var upgraded_base = HandEvaluator.HAND_DATA[upgraded_type]
		var card_chips = eval_result["chips"] - HandEvaluator.HAND_DATA[eval_result["hand_type"]]["chips"]
		score = (upgraded_base["chips"] + card_chips) * upgraded_base["mult"]
		nightly_prowess_active = false
		nightly_used = true
		hand_type_label.text = "✦ Upgraded! +" + str(score) + " pts"
	
	if hidden_sinew_active:
		var low_card_bonus = 0
		for card in selected_cards:
			if card.rank <= Card.Rank.FIVE:
				low_card_bonus += 15
		score += low_card_bonus
		hidden_sinew_active = false
	
	if oily_torch_used:
		score *= 2
		oily_torch_pending = true
		oily_torch_used = false
	
	current_score += score
	hands_played += 1
	
	if not nightly_used:
		hand_type_label.text = HAND_NAMES.get(eval_result["hand_type"], "?") + \
			"  +  " + str(score) + " pts"
	
	# Ganti kartu yang dimainkan
	# Erase kartu yang dimainkan dari hand
	for card in selected_cards:
		deck_manager.hand.erase(card)
		deck_manager.discard_pile.append(card)

	# Efek boss stage — buang sisa hand yang tidak dimainkan.
	# The Invisible Semut menahan efek ini untuk satu hand.
	if current_stage_effect == "discard_random_2" and not invisible_semut_active:
		_apply_discard_random(2)
	elif current_stage_effect == "discard_random_3" and not invisible_semut_active:
		_apply_discard_random(3)
	invisible_semut_active = false

	selected_cards.clear()

	# Refill hand setelah semua discard selesai
	deck_manager.refill_hand()
	
	_update_ui()
	_render_hand()
	_update_buttons()
	_update_joker_display()
	if GameplaySfx != null:
		GameplaySfx.play("card_play", 0.06)
	_spawn_fx(FX_STAR, score_label.global_position + Vector2(60, 18), 0.55)
	
	# Cek apakah ada narrative phase yang harus ditrigger
	if is_boss_fight:
		_check_narrative_trigger()
		if narrative_panel.visible:
			return

	if current_score >= target_score:
		_check_win()
		return

	if hands_played >= max_hands:
		_show_overlay_lose()
		return

func _apply_discard_random(amount: int):
	if deck_manager.hand.is_empty():
		return
	var available = deck_manager.hand.duplicate()
	available.shuffle()
	var count = min(amount, available.size())
	for i in count:
		var card = available[i]
		deck_manager.hand.erase(card)
		deck_manager.discard_pile.append(card)
	hand_type_label.text += "\n⚠ " + str(count) + " kartu dibuang paksa!"

func _on_discard_pressed():
	if selected_cards.is_empty():
		return
	if not jp_manager.can_discard(selected_cards.size()):
		hand_type_label.text = "✗ JP tidak cukup untuk discard"
		return
	jp_manager.spend_discard(selected_cards.size())
	deck_manager.discard_cards(selected_cards)
	selected_cards.clear()
	deck_manager.refill_hand()
	if GameplaySfx != null:
		GameplaySfx.play("card_discard", 0.06)
	_render_hand()
	_update_buttons()

func _on_jp_changed(current: int, maximum: int):
	jp_label.text = "JP: " + str(current) + "/" + str(maximum)
	_update_joker_display()

func _update_ui():
	var stage_no := current_boss_stage + 1 if is_boss_fight else stage
	score_label.text = "Score: " + str(current_score) + " / " + str(target_score)
	target_label.text = "Hands: " + str(hands_played) + "/" + str(max_hands) + \
		"   Stage: " + str(stage_no)

func _update_buttons():
	btn_play.disabled = selected_cards.is_empty()
	btn_discard.disabled = selected_cards.is_empty() or jp_manager.is_empty()

func _show_overlay_win():
	_result = "win"
	CrispSfx.play("confirm")
	if GameplaySfx != null:
		GameplaySfx.play("victory_sting")
	_spawn_fx(FX_CONFETTI, _overlay_center(), 1.4)
	_set_combat_ui_visible(false)
	btn_play.disabled = true
	btn_discard.disabled = true
	btn_joker1.disabled = true
	btn_joker2.disabled = true
	selected_cards.clear()
	for child in hand_container.get_children():
		child.queue_free()
	overlay_title.text = "VICTORY"
	overlay_sub.text = "Score: " + str(current_score) + " / " + str(target_score)
	# Endless lanjut ke stage berikutnya; story kembali ke RoyalHall.
	btn_continue.visible = not GameManager.story_mode
	btn_continue.text = "Lanjutkan"
	btn_stop.visible = true
	btn_stop.text = "Selesai" if GameManager.story_mode else "Kembali"
	if GameManager.story_mode:
		if not is_boss_fight and not _gold_awarded:
			_gold_awarded = true
			GameManager.add_gold(GameManager.GOLD_REWARD_NORMAL)
			overlay_sub.text += "\n+" + str(GameManager.GOLD_REWARD_NORMAL) + " Gold"
	else:
		_endless_score_total += current_score
	overlay.visible = true
	UICorruptionTint.register(overlay_title, "theme_override_colors/font_color")
	UICorruptionTint.register(overlay_sub,   "theme_override_colors/font_color", true)
	if not is_boss_fight and GameManager.story_mode:
		GameManager.normal_combat_cleared = true
		GameManager.queue_joker_reward()
		overlay_sub.text += "\nJoker hadiah tersedia di RoyalHall."
	overlay.visible = true
 
func _show_overlay_lose():
	_result = "lose"
	CrispSfx.play("error")
	if GameplaySfx != null:
		GameplaySfx.play("defeat_sting")
	_spawn_fx(FX_SHOCKWAVE, _overlay_center(), 1.6)
	_set_combat_ui_visible(false)
	btn_play.disabled = true
	btn_discard.disabled = true
	btn_joker1.disabled = true
	btn_joker2.disabled = true
	selected_cards.clear()
	for child in hand_container.get_children():
		child.queue_free()
	
	# Corruption naik kalau kalah boss
	if is_boss_fight:
		GameManager.add_corruption(15)
	
	overlay_title.text = "GAME OVER"
	overlay_sub.text = "Score: " + str(current_score) + " / " + str(target_score) + \
		"\nKamu tidak mencapai target dalam " + str(max_hands) + " hands."
	btn_continue.visible = false
	btn_stop.visible = true
	btn_stop.text = "Coba Lagi" if is_boss_fight else "Kembali"
	overlay.visible = true
	UICorruptionTint.register(overlay_title, "theme_override_colors/font_color")
	UICorruptionTint.register(overlay_sub,   "theme_override_colors/font_color", true)
 
func _on_continue_pressed():
	if is_boss_fight:
		if oily_torch_pending:
			boss_data.stages[current_boss_stage].target_score = \
				int(boss_data.stages[current_boss_stage].target_score * 2)
			oily_torch_pending = false
			
		_apply_boss_stage(current_boss_stage)
		deck_manager.shuffle_deck()
		overlay.visible = false
		_set_combat_ui_visible(true)
		btn_discard.disabled = false
		btn_joker1.disabled = false
		btn_joker2.disabled = false
		_update_ui()
		_update_joker_display()
		_deal_hand()
	else:
		stage += 1
		target_score = int(target_score * 1.33)
		if oily_torch_pending:
			target_score = int(target_score * 2)
			oily_torch_pending = false
		current_score = 0
		hands_played = 0
		nightly_prowess_active = false
		jp_manager.reset_for_duel(GameManager.get_joker_count())
		deck_manager.shuffle_deck()
		overlay.visible = false
		_set_combat_ui_visible(true)
		btn_discard.disabled = false
		btn_joker1.disabled = false
		btn_joker2.disabled = false
		_update_ui()
		_update_joker_display()
		_deal_hand()

func _on_stop_pressed():
	if _result == "boss_defeated":
		if _is_arcana:
			GameManager.combat_mode = "normal"
			GameManager.current_area = "kuil"
			get_tree().change_scene_to_file("res://scenes/world/ExploreArea.tscn")
			return
		get_tree().change_scene_to_file("res://scenes/screens/Act0Ending.tscn")
		return
	if is_boss_fight and _result == "lose":
		# Retry boss. Corruption dari kekalahan sebelumnya tetap tersimpan.
		get_tree().reload_current_scene()
		return
	if not GameManager.story_mode:
		GameManager.record_endless_result(stage, _endless_score_total)
	GameManager.combat_mode = "normal"
	if GameManager.story_mode:
		get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/screens/MainMenu.tscn")

func _update_joker_display():
	for i in 2:
		var joker = GameManager.joker_slots[i]
		var name_label = slot1_name if i == 0 else slot2_name
		var btn = btn_slot1 if i == 0 else btn_slot2
		var container = btn_slot1.get_parent() if i == 0 else btn_slot2.get_parent()

		# Hapus TextureRect lama kalau ada
		for child in container.get_children():
			if child is TextureRect:
				child.queue_free()

		if joker:
			var atlas = AtlasTexture.new()
			atlas.atlas = card_sheet
			atlas.region = CardVisual.get_joker_region(i)
			atlas.filter_clip = true

			var tex = TextureRect.new()
			tex.texture = atlas
			tex.custom_minimum_size = Vector2(38, 38)
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.tooltip_text = joker.get_description() + "\nCost: " + str(joker.jp_cost) + " JP"
			tex.mouse_filter = Control.MOUSE_FILTER_STOP
			container.add_child(tex)
			container.move_child(tex, 0)

			# Label hanya tampilkan nama
			name_label.text = joker.display_name
			btn.disabled = not jp_manager.can_use_joker(joker.jp_cost)
			btn.text = "Aktifkan"
		else:
			name_label.text = "[kosong]"
			btn.disabled = true
			btn.text = "—"

func activate_joker(slot_index: int) -> bool:
	var joker = GameManager.joker_slots[slot_index]
	if joker == null:
		return false
	if not jp_manager.can_use_joker(joker.jp_cost):
		hand_type_label.text = "✗ JP tidak cukup"
		return false
	
	jp_manager.spend_joker(joker.jp_cost)
	
	match joker.joker_type:
		JokerData.JokerType.NIGHTLY_PROWESS:
			nightly_prowess_active = true
			hand_type_label.text = "✦ Nightly Prowess aktif!"
		
		JokerData.JokerType.THE_OILY_TORCH:
			oily_torch_used = true
			hand_type_label.text = "✦ The Oily Torch aktif!"
		
		JokerData.JokerType.THE_INVISIBLE_SEMUT:
			invisible_semut_active = true
			hand_type_label.text = "✦ The Invisible Semut aktif!"
		
		JokerData.JokerType.HIDDEN_SINEW:
			hidden_sinew_active = true
			hand_type_label.text = "✦ Hidden Sinew aktif!"
		
		JokerData.JokerType.TACTICIANS_SATIRE:
			_reveal_next_stage_target()
		
		JokerData.JokerType.THE_LATE_ARRIVAL:
			late_arrival_active = true
			hand_type_label.text = "✦ The Late Arrival aktif — skip hand berikutnya aman."
		
		JokerData.JokerType.SHADOW_MENTOR:
			_show_top_deck_preview()
		
		JokerData.JokerType.VAIN_PRESERVATION:
			GameManager.add_corruption(8)
			hand_type_label.text = "✦ Vain Preservation aktif."
			# Tidak ada feedback corruption — diam-diam
		
		JokerData.JokerType.NONE:
			hand_type_label.text = "..."
			# Tidak ada efek. Sengaja.
	
	return true

func _on_joker_slot_pressed(slot_index: int):
	if activate_joker(slot_index):
		_update_joker_display()

func setup_normal_combat():
	is_boss_fight = false
	target_score = 300
	max_hands = 4
	current_stage_effect = ""
	narrative_phases = []

func setup_boss_combat(boss: BossData):
	is_boss_fight = true
	boss_data = boss
	current_boss_stage = 0
	_apply_boss_stage(0)
	narrative_phases = BossData.get_narrative_phases_for_mode(_combat_mode)

func _apply_boss_stage(stage_index: int):
	@warning_ignore("shadowed_variable")
	var stage = boss_data.stages[stage_index]
	target_score = stage.target_score
	current_stage_effect = stage.effect
	max_hands = 3 if current_stage_effect == "hands_3" else 4
	current_score = 0
	hands_played = 0
	jp_manager.reset_for_duel(GameManager.get_joker_count())
	
	# Update label stage
	hand_type_label.text = "[ " + boss_data.display_name + \
		" — Stage " + str(stage_index + 1) + "/" + \
		str(boss_data.stages.size()) + " ]"
	
	if current_stage_effect == "discard_random_2":
		hand_type_label.text += "\n⚠ Efek: 2 kartu random dibuang tiap play hand"
	elif current_stage_effect == "discard_random_3":
		hand_type_label.text += "\n⚠ Efek: 3 kartu random dibuang tiap play hand"
	elif current_stage_effect == "hands_3":
		hand_type_label.text += "\n⚠ Efek: hanya 3 hands untuk stage ini"

func _check_win():
	if is_boss_fight:
		var next_stage = current_boss_stage + 1
		if next_stage < boss_data.stages.size():
			# Lanjut ke stage boss berikutnya
			current_boss_stage = next_stage
			_show_overlay_boss_next()
		else:
			# Boss defeated
			_show_overlay_boss_defeated()
	else:
		_show_overlay_win()

func _show_overlay_boss_next():
	_result = "boss_next"
	CrispSfx.play("confirm")
	_spawn_fx(FX_CONFETTI, _overlay_center(), 1.2)
	_set_combat_ui_visible(false)
	btn_play.disabled = true
	btn_discard.disabled = true
	btn_joker1.disabled = true
	btn_joker2.disabled = true
	selected_cards.clear()
	for child in hand_container.get_children():
		child.queue_free()
	overlay_title.text = "STAGE " + str(current_boss_stage) + " CLEAR"
	overlay_sub.text = "Bersiap untuk stage berikutnya...\n" + \
		"Target: " + str(boss_data.stages[current_boss_stage].target_score)
	btn_continue.visible = true
	btn_stop.visible = false
	btn_continue.text = "Lanjutkan"
	overlay.visible = true

func _show_overlay_boss_defeated():
	_result = "boss_defeated"
	CrispSfx.play("level_up")
	_spawn_fx(FX_CONFETTI, _overlay_center(), 2.0)
	GameManager.boss_defeated = true
	GameManager.save_progress()
	_set_combat_ui_visible(false)
	btn_play.disabled = true
	btn_discard.disabled = true
	btn_joker1.disabled = true
	btn_joker2.disabled = true
	selected_cards.clear()
	for child in hand_container.get_children():
		child.queue_free()
	overlay_title.text = "✦ BOSS DEFEATED"
	overlay_sub.text = boss_data.display_name + " telah dikalahkan!"
	btn_continue.visible = false
	btn_stop.visible = true
	btn_stop.text = "Selesai"
	if _is_arcana:
		GameManager.mark_arcana_defeated(_arcana_id)
		if _arcana_id == "death":
			GameManager.death_marked = true
			overlay_sub.text += "\n\n*Sesuatu dalam dirimu berubah — selamanya.*"
		GameManager.add_gold(GameManager.GOLD_REWARD_BOSS)
		overlay_sub.text += "\n+" + str(GameManager.GOLD_REWARD_BOSS) + " Gold"
	elif not _gold_awarded:
		_gold_awarded = true
		GameManager.add_gold(GameManager.GOLD_REWARD_BOSS)
		overlay_sub.text += "\n+" + str(GameManager.GOLD_REWARD_BOSS) + " Gold"
	if GameplaySfx != null:
		GameplaySfx.play("boss_hit")
	GameManager.save_progress()
	overlay.visible = true
	UICorruptionTint.register(overlay_title, "theme_override_colors/font_color")
	UICorruptionTint.register(overlay_sub,   "theme_override_colors/font_color", true)


func _check_narrative_trigger():
	for phase in narrative_phases:
		if phase.already_triggered:
			continue
		if phase.trigger_at_stage == current_boss_stage and \
		   phase.trigger_at_hands <= hands_played:
			_trigger_narrative(phase)
			return

func _trigger_narrative(phase: NarrativePhase):
	if GameplaySfx != null:
		GameplaySfx.play("narrative_open")
	btn_tutorial_next.grab_focus()
	btn_choice1.grab_focus()
	btn_choice2.grab_focus()
	_set_combat_ui_visible(false)
	phase.already_triggered = true
	current_narrative = phase
	
	# Pause combat
	btn_play.disabled = true
	btn_discard.disabled = true
	btn_joker1.disabled = true
	btn_joker2.disabled = true
	
	narrative_text.text = phase.narrative_text
	btn_choice1.text = phase.choices[0].text
	btn_choice2.text = phase.choices[1].text
	narrative_panel.visible = true
	
	# Tint teks naratif
	UICorruptionTint.register(narrative_text, "theme_override_colors/font_color", true)
 
	narrative_text.text  = phase.narrative_text
	btn_choice1.text     = phase.choices[0].text
	btn_choice2.text     = phase.choices[1].text
	narrative_panel.visible = true

func _on_choice_pressed(choice_index: int):
	if current_narrative == null:
		return
	
	var choice = current_narrative.choices[choice_index]
	GameManager.add_corruption(choice.corruption_delta)
	
	current_narrative = null
	narrative_panel.visible = false
	_set_combat_ui_visible(true)
	
	# Resume combat
	btn_play.disabled = selected_cards.is_empty()
	btn_discard.disabled = selected_cards.is_empty() or jp_manager.is_empty()
	_update_joker_display()
	
	# Cek win/lose yang tertunda
	if current_score >= target_score:
		_check_win()
	elif hands_played >= max_hands:
		_show_overlay_lose()

func _reveal_next_stage_target() -> void:
	var next_target: int
	if is_boss_fight:
		var next_stage_idx = current_boss_stage + 1
		if next_stage_idx < boss_data.stages.size():
			next_target = boss_data.stages[next_stage_idx].target_score
			hand_type_label.text = "Stage berikutnya: target " + str(next_target)
		else:
			hand_type_label.text = "Ini stage terakhir."
	else:
		next_target = int(target_score * 1.33)
		if oily_torch_pending:
			next_target = int(next_target * 2)
		hand_type_label.text = "Stage berikutnya: target ~" + str(next_target)

func _show_top_deck_preview() -> void:
	var preview = deck_manager.draw_pile.slice(
		max(0, deck_manager.draw_pile.size() - 3),
		deck_manager.draw_pile.size()
	)
	var names = preview.map(func(c): return c.get_display_name())
	names.reverse()  # top of deck duluan
	hand_type_label.text = "Deck: " + ", ".join(names) + "..."

func _show_tutorial() -> void:
	_tutorial_index = 0
	btn_tutorial_next.grab_focus()
	_set_combat_ui_visible(false)
	tutorial_panel.visible = true
	tutorial_text.text = _tutorial_slides[0]
	btn_tutorial_next.text = "Lanjut ▶"

func _on_tutorial_skip() -> void:
	_end_tutorial()

func _on_tutorial_next():
	btn_tutorial_next.grab_focus()
	_tutorial_index += 1
	if _tutorial_index >= _tutorial_slides.size():
		_end_tutorial()
		return
	
	tutorial_text.text = _tutorial_slides[_tutorial_index]
	
	if _tutorial_index == _tutorial_slides.size() - 1:
		btn_tutorial_next.text = "Aku mengerti"

func _end_tutorial():
	GameManager.combat_tutorial_done = true
	GameManager.save_progress()
	tutorial_panel.visible = false
	_set_combat_ui_visible(true)
	btn_play.disabled = true
	btn_discard.disabled = true
	_tutorial_index = 0
	_deal_hand()  # deal di sini, bukan di _ready

func _set_combat_ui_visible(visible: bool) -> void:
	hand_container.visible = visible
	joker_panel.visible = visible  # $UI/JokerPanel
	btn_play.visible = visible
	btn_discard.visible = visible
	btn_sort_rank.visible = visible
	btn_sort_suit.visible = visible
	if btn_potion != null:
		btn_potion.visible = visible

func _update_potion_button() -> void:
	if btn_potion == null:
		return
	btn_potion.text = "Potion JP (" + str(GameManager.potion_jp) + ")"
	btn_potion.disabled = GameManager.potion_jp <= 0

func _on_potion_pressed() -> void:
	if not GameManager.consume_potion_jp():
		return
	jp_manager.jp_current = min(jp_manager.jp_max, jp_manager.jp_current + POTION_JP_RESTORE)
	jp_manager.emit_signal("jp_changed", jp_manager.jp_current, jp_manager.jp_max)
	if GameplaySfx != null:
		GameplaySfx.play("potion")
	_update_potion_button()
	_update_buttons()
	hand_type_label.text = "✦ Potion JP — +" + str(POTION_JP_RESTORE) + " JP"
