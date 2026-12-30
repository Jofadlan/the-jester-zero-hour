extends Node2D

## ExploreArea — area jelajah generik (data-driven dari AreaData).
## Fitur: background + prop per area, gerak WASD/Panah, interaksi [E],
## Joker discovery (sekali per run, bisa dilepas permanen), toko Potion JP,
## Wheel of Fortune (X), The Devil's Bargain (XV), dan Altar Arcana (boss opsional).

const INTERACT_RADIUS := 120.0
const SCREEN_W := 1152.0
const SCREEN_H := 648.0

const ARCANA_BOSSES := [
	{"id": "chariot", "name": "The Chariot (VII)", "mode": "boss_chariot"},
	{"id": "justice", "name": "Justice (XI)", "mode": "boss_justice"},
	{"id": "death", "name": "Death (XIII)", "mode": "boss_death"},
	{"id": "judgement", "name": "Judgement (XX)", "mode": "boss_judgement"},
]

var _area_id: String = ""
var _area: Dictionary = {}
var _player: Node = null
var _obj_pos := Vector2.ZERO
var _indicator: Label
var _object_label: Label
var _exit_label: Label

var _ui: CanvasLayer
var _title_label: Label
var _subtitle_label: Label
var _desc_label: Label
var _gold_label: Label
var _potion_label: Label
var _hint_label: Label
var _btn_leave: Button

var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _text_label: Label
var _btn_next: Button
var _choice_scroll: ScrollContainer
var _choice_box: VBoxContainer
var _choice_buttons: Array[Button] = []

var _lines: Array[String] = []
var _line_index: int = 0
var _pending_choices: Array = []
var _dialogue_after: Callable = Callable()
var _choices_active: bool = false
var _result_text: String = ""
var _busy: bool = false

func _ready() -> void:
	_area_id = GameManager.current_area
	if not AreaData.exists(_area_id):
		_area_id = "halaman"
	_game_ready()

func _game_ready() -> void:
	_area = AreaData.get_area(_area_id)
	if MusicManager != null:
		MusicManager.play_track(str(_area.get("bgm", "hub")))
	_build_background()
	_build_player_and_world()
	_build_ui()
	_update_hud()

# ── WORLD ─────────────────────────────────────────

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -2
	add_child(layer)
	var bg_path := str(_area.get("bg", ""))
	if bg_path != "" and ResourceLoader.exists(bg_path):
		var tex_rect := TextureRect.new()
		tex_rect.texture = load(bg_path)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.modulate = Color(0.82, 0.8, 0.8, 1.0)
		layer.add_child(tex_rect)
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		var fallback := ColorRect.new()
		fallback.color = Color(0.09, 0.07, 0.06, 1.0)
		layer.add_child(fallback)
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# gelap sedikit di tepi atas & bawah agar UI terbaca
	var vignette := ColorRect.new()
	vignette.color = Color(0.03, 0.02, 0.02, 0.20)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_player_and_world() -> void:
	var player_scene: PackedScene = load("res://scenes/entities/Player.tscn")
	_player = player_scene.instantiate()
	_player.position = Vector2(SCREEN_W * 0.5, 500.0)
	add_child(_player)

	# Dinding batas area (player bergerak di bagian bawah layar, di atas lantai).
	_add_wall(Rect2(0, 0, SCREEN_W, 356))
	_add_wall(Rect2(0, 612, SCREEN_W, 120))
	_add_wall(Rect2(0, 0, 72, SCREEN_H))
	_add_wall(Rect2(SCREEN_W - 72, 0, 72, SCREEN_H))

	# Objek interaksi.
	var nx := float(_area.get("npc_x", 0.62))
	var ny := float(_area.get("npc_y", 0.56))
	_obj_pos = Vector2(nx * SCREEN_W, ny * SCREEN_H)
	var prop_path := str(_area.get("prop", ""))
	if prop_path != "" and ResourceLoader.exists(prop_path):
		var prop := Sprite2D.new()
		prop.texture = load(prop_path)
		prop.position = _obj_pos
		prop.scale = Vector2(1.4, 1.4)
		add_child(prop)

	_object_label = Label.new()
	_object_label.text = str(_area.get("npc", ""))
	_object_label.position = _obj_pos + Vector2(-110, -104)
	_object_label.size = Vector2(220, 22)
	_object_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_object_label.add_theme_font_size_override("font_size", 13)
	_object_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.6, 1.0))
	_object_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_object_label.add_theme_constant_override("shadow_offset_x", 2)
	_object_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_object_label)

	_indicator = Label.new()
	_indicator.text = "[E]"
	_indicator.position = _obj_pos + Vector2(-20, -132)
	_indicator.size = Vector2(40, 24)
	_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_indicator.add_theme_font_size_override("font_size", 16)
	_indicator.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_indicator.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_indicator.add_theme_constant_override("shadow_offset_x", 2)
	_indicator.add_theme_constant_override("shadow_offset_y", 2)
	_indicator.visible = false
	add_child(_indicator)

	# Zona keluar di tengah bawah.
	var exit_zone := Area2D.new()
	exit_zone.position = Vector2(SCREEN_W * 0.5, 602.0)
	var exit_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(170, 48)
	exit_shape.shape = rect
	exit_zone.add_child(exit_shape)
	exit_zone.body_entered.connect(_on_exit_body_entered)
	add_child(exit_zone)
	_exit_label = Label.new()
	_exit_label.text = "▼ Keluar"
	_exit_label.position = Vector2(SCREEN_W * 0.5 - 40, 612)
	_exit_label.size = Vector2(80, 20)
	_exit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exit_label.add_theme_font_size_override("font_size", 12)
	_exit_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 0.9))
	add_child(_exit_label)

func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size * 0.5
	body.add_child(shape)
	add_child(body)

# ── UI ────────────────────────────────────────────

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)

	_title_label = Label.new()
	_title_label.text = str(_area.get("name", ""))
	_title_label.position = Vector2(24, 12)
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_title_label.add_theme_constant_override("shadow_offset_x", 2)
	_title_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = str(_area.get("subtitle", ""))
	_subtitle_label.position = Vector2(24, 40)
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 1.0))
	_subtitle_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_subtitle_label.add_theme_constant_override("shadow_offset_x", 2)
	_subtitle_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_subtitle_label)

	_desc_label = Label.new()
	_desc_label.text = str(_area.get("desc", ""))
	_desc_label.position = Vector2(24, 60)
	_desc_label.size = Vector2(640, 44)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_font_size_override("font_size", 12)
	_desc_label.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66, 0.95))
	_desc_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_desc_label.add_theme_constant_override("shadow_offset_x", 2)
	_desc_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_desc_label)

	_gold_label = Label.new()
	_gold_label.position = Vector2(SCREEN_W - 234, 12)
	_gold_label.size = Vector2(210, 24)
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_gold_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_gold_label.add_theme_constant_override("shadow_offset_x", 2)
	_gold_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_gold_label)

	_potion_label = Label.new()
	_potion_label.position = Vector2(SCREEN_W - 234, 36)
	_potion_label.size = Vector2(210, 22)
	_potion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_potion_label.add_theme_font_size_override("font_size", 13)
	_potion_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 1.0))
	_potion_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_potion_label.add_theme_constant_override("shadow_offset_x", 2)
	_potion_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_potion_label)

	_btn_leave = Button.new()
	_btn_leave.text = "← Kembali ke Istana"
	_btn_leave.position = Vector2(SCREEN_W - 214, 70)
	_btn_leave.custom_minimum_size = Vector2(190, 34)
	_btn_leave.pressed.connect(_on_leave_pressed)
	_ui.add_child(_btn_leave)

	_hint_label = Label.new()
	_hint_label.text = "WASD / Panah: gerak  ·  E: interaksi  ·  Esc: jeda"
	_hint_label.position = Vector2(24, SCREEN_H - 26)
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", Color(0.66, 0.62, 0.54, 0.9))
	_hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_hint_label.add_theme_constant_override("shadow_offset_x", 2)
	_hint_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_hint_label)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.0
	_dialogue_panel.anchor_right = 1.0
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = 22.0
	_dialogue_panel.offset_right = -22.0
	_dialogue_panel.offset_top = -318.0
	_dialogue_panel.offset_bottom = -16.0
	_dialogue_panel.visible = false
	_ui.add_child(_dialogue_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_dialogue_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 15)
	_speaker_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_speaker_label.visible = false
	vbox.add_child(_speaker_label)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.custom_minimum_size = Vector2(0, 64)
	_text_label.add_theme_font_size_override("font_size", 16)
	_text_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84, 1.0))
	vbox.add_child(_text_label)

	_choice_scroll = ScrollContainer.new()
	_choice_scroll.custom_minimum_size = Vector2(0, 150)
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.visible = false
	vbox.add_child(_choice_scroll)
	_choice_box = VBoxContainer.new()
	_choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_box.add_theme_constant_override("separation", 5)
	_choice_scroll.add_child(_choice_box)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(row)
	_btn_next = Button.new()
	_btn_next.text = "Lanjut ▶"
	_btn_next.custom_minimum_size = Vector2(160, 34)
	_btn_next.pressed.connect(_on_next_pressed)
	row.add_child(_btn_next)

func _update_hud() -> void:
	if _gold_label != null:
		_gold_label.text = "Gold: " + str(GameManager.gold)
	if _potion_label != null:
		_potion_label.text = "Potion JP: " + str(GameManager.potion_jp)

func _lock_player(locked: bool) -> void:
	if _player != null and _player.has_method("set_movement_locked"):
		_player.set_movement_locked(locked)

# ── INPUT ─────────────────────────────────────────

func _process(_delta: float) -> void:
	if _indicator == null or _player == null:
		return
	var near: bool = _player.global_position.distance_to(_obj_pos) < INTERACT_RADIUS
	_indicator.visible = near and not _dialogue_panel.visible and not _busy

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if _dialogue_panel.visible:
			if not _choices_active:
				_advance_dialogue()
				get_viewport().set_input_as_handled()
			return
		if _busy:
			return
		if _player != null and _player.global_position.distance_to(_obj_pos) < INTERACT_RADIUS:
			_interact()
			get_viewport().set_input_as_handled()

func _on_leave_pressed() -> void:
	if _busy:
		return
	_go_back()

func _on_exit_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not _busy and not _dialogue_panel.visible:
		call_deferred("_go_back")

func _go_back() -> void:
	GameManager.current_area = "royalhall"
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")

# ── DIALOGUE ENGINE ───────────────────────────────

func _open_dialogue(speaker: String, lines: Array, choices: Array = [], on_end: Callable = Callable()) -> void:
	_lines = []
	for l in lines:
		_lines.append(str(l))
	if _lines.is_empty():
		_lines = [""]
	_line_index = 0
	_pending_choices = choices.duplicate()
	_dialogue_after = on_end
	_choices_active = false
	_clear_choice_buttons()
	_choice_scroll.visible = false
	_btn_next.visible = true
	_speaker_label.text = speaker
	_speaker_label.visible = speaker != ""
	_dialogue_panel.visible = true
	_lock_player(true)
	_show_current_line()
	_btn_next.grab_focus()

func _show_current_line() -> void:
	_text_label.text = _lines[_line_index]
	var last := _line_index >= _lines.size() - 1
	if last and not _pending_choices.is_empty():
		_btn_next.text = "Pilih ▶"
	else:
		_btn_next.text = "Lanjut ▶"

func _advance_dialogue() -> void:
	if _choices_active:
		return
	if _line_index + 1 < _lines.size():
		_line_index += 1
		_show_current_line()
		_btn_next.grab_focus()
		return
	if not _pending_choices.is_empty():
		_show_choices()
		return
	_close_dialogue()

func _on_next_pressed() -> void:
	_advance_dialogue()

func _clear_choice_buttons() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_choice_buttons.clear()

func _show_choices() -> void:
	_choices_active = true
	_btn_next.visible = false
	_clear_choice_buttons()
	_choice_scroll.visible = true
	for i in _pending_choices.size():
		var c: Dictionary = _pending_choices[i]
		var btn := Button.new()
		btn.text = str(c.get("text", "..."))
		btn.disabled = bool(c.get("disabled", false))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 32)
		btn.pressed.connect(_on_choice_pressed.bind(i))
		_choice_box.add_child(btn)
		_choice_buttons.append(btn)
	for b in _choice_buttons:
		if not b.disabled:
			b.grab_focus()
			break

func _close_dialogue_ui_only() -> void:
	_dialogue_panel.visible = false
	_clear_choice_buttons()
	_choice_scroll.visible = false
	_choices_active = false

func _on_choice_pressed(index: int) -> void:
	if index < 0 or index >= _pending_choices.size():
		return
	var choice: Dictionary = _pending_choices[index]
	_pending_choices = []
	_choices_active = false
	var cb := _dialogue_after
	_dialogue_after = Callable()
	_close_dialogue_ui_only()
	if choice.has("action") and choice["action"] is Callable:
		(choice["action"] as Callable).call()
	if cb.is_valid() and not _dialogue_panel.visible:
		cb.call()

func _close_dialogue() -> void:
	_close_dialogue_ui_only()
	var cb := _dialogue_after
	_dialogue_after = Callable()
	if cb.is_valid():
		cb.call()

func _show_result(text: String, after: Callable) -> void:
	_open_dialogue("", [text], [], after)

func _end_interaction() -> void:
	_close_dialogue_ui_only()
	_busy = false
	_lock_player(false)
	_update_hud()

# ── INTERACTION FLOW ──────────────────────────────

func _interact() -> void:
	_busy = true
	_open_dialogue(str(_area.get("npc", "")), _area.get("lines", []), [], Callable(self, "_after_intro"))

func _after_intro() -> void:
	var joker_type := int(_area.get("joker", -1))
	if joker_type >= 0 and not GameManager.is_area_discovered(_area_id):
		_offer_area_joker(joker_type)
	else:
		_open_special_menu()

func _offer_area_joker(joker_type: int) -> void:
	var preview := JokerFactory.create_by_type(joker_type)
	var joker_line := str(_area.get("joker_line", "*Sebuah kartu muncul di tanganmu.*"))
	var lines: Array = [joker_line]
	if preview != null:
		lines.append("*" + preview.display_name + "*\n" + preview.get_description() + "\nCost: " + str(preview.jp_cost) + " JP")
	_open_dialogue("The Jester", lines, [
		{"text": "Ambil kartu", "action": Callable(self, "_take_area_joker").bind(joker_type)},
		{"text": "Biarkan menghilang", "action": Callable(self, "_leave_area_joker")},
	], Callable(self, "_after_joker_resolved"))

func _take_area_joker(joker_type: int) -> void:
	var joker := GameManager.take_area_joker(_area_id, joker_type)
	if joker == null:
		_result_text = "*Kartu itu sudah tidak ada.*"
		return
	CrispSfx.play("gem")
	_result_text = "*" + joker.display_name + "* kini milikmu.\n\n" + joker.description
	_update_hud()

func _leave_area_joker() -> void:
	GameManager.leave_area_joker(_area_id)
	CrispSfx.play("cancel")
	_result_text = "*Kartu itu memudar dari tanganmu...*\n\nKau memilih untuk membiarkannya menghilang. Untuk selamanya."

func _after_joker_resolved() -> void:
	if _result_text != "":
		var t := _result_text
		_result_text = ""
		_show_result(t, Callable(self, "_open_special_menu"))
	else:
		_open_special_menu()

func _open_special_menu() -> void:
	var choices: Array = []
	var prompt := ""
	if bool(_area.get("shop", false)):
		prompt = "*Pedagang tua itu menunjuk ke botol-botol kecil berwarna biru.*\n\"Ramuan JP — 30 koin. Bikin kau bisa membuang lebih banyak kartu di pertarungan.\""
		choices.append({
			"text": "Beli Potion JP (30 Gold)",
			"disabled": GameManager.gold < 30,
			"action": Callable(self, "_buy_potion"),
		})
	elif bool(_area.get("gamble", false)):
		prompt = "*Roda keberuntungan berputar pelan di sudut ruangan. Di ujung lain, tangga menanjak ke kegelapan.*"
		choices.append({
			"text": "Putar Roda Keberuntungan (sisa " + str(GameManager.wheel_spins_left) + ")",
			"disabled": GameManager.wheel_spins_left <= 0,
			"action": Callable(self, "_spin_wheel"),
		})
		choices.append({
			"text": "The Devil's Bargain — tangga " + str(GameManager.devil_step) + "/7" if not GameManager.devil_done else "The Devil's Bargain (selesai)",
			"disabled": GameManager.devil_done,
			"action": Callable(self, "_devil_menu"),
		})
	elif bool(_area.get("arcana", false)):
		prompt = "*Empat Arcana berdenyut di altar: Chariot, Justice, Death, Judgement.*"
		var any_available := false
		for boss in ARCANA_BOSSES:
			var defeated: bool = GameManager.is_arcana_defeated(boss["id"])
			choices.append({
				"text": ("✓ " + boss["name"] + " — telah dikalahkan") if defeated else ("Hadapi " + boss["name"]),
				"disabled": defeated,
				"action": Callable(self, "_challenge_arcana").bind(boss["mode"], boss["id"]),
			})
			if not defeated:
				any_available = true
		if not any_available:
			_show_result("*Altar itu sudah sunyi. Keempat Arcana telah kau hadapi.*", Callable(self, "_end_interaction"))
			return

	if choices.is_empty():
		_end_interaction()
		return
	choices.append({"text": "Selesai", "action": Callable(self, "_end_interaction")})
	_open_dialogue(str(_area.get("npc", "")), [prompt], choices)

func _buy_potion() -> void:
	if not GameManager.spend_gold(30):
		_show_result("*Koinmu tidak cukup.*", Callable(self, "_open_special_menu"))
		return
	GameManager.add_potion_jp(1)
	CrispSfx.play("purchase")
	_update_hud()
	_show_result("*Kau menukar 30 Gold dengan sebotol Potion JP.*\n\nSaat dibutuhkan di pertarungan, potion ini memulihkan 5 JP.", Callable(self, "_open_special_menu"))

func _spin_wheel() -> void:
	if GameManager.wheel_spins_left <= 0:
		_show_result("*Roda itu sudah tidak mau berputar untukmu.*", Callable(self, "_open_special_menu"))
		return
	GameManager.wheel_spins_left -= 1
	var text := ""
	match randi() % 3:
		0:
			GameManager.add_potion_jp(1)
			text = "*Roda berhenti di botol biru.*\n\nKau mendapat Potion JP x1."
		1:
			GameManager.add_gold(50)
			text = "*Roda berhenti di tumpukan koin.*\n\nKau mendapat 50 Gold."
		_:
			GameManager.add_gold(100)
			text = "*Roda berhenti di mahkota emas.*\n\nKau mendapat 100 Gold."
	GameManager.save_progress()
	CrispSfx.play("coin_ping")
	_update_hud()
	_show_result(text, Callable(self, "_open_special_menu"))

func _devil_menu() -> void:
	if not DevilsBargain.can_climb(GameManager):
		_show_result("*Tangga itu sudah sunyi.*", Callable(self, "_open_special_menu"))
		return
	var preview := DevilsBargain.next_reward_preview(GameManager)
	var bonus := " + Potion JP" if bool(preview["bonus_potion"]) else ""
	var text := "Tangga ke-%d dari 7.\n\n\"Satu langkah lagi,\" bisik suara itu. \"Kau bisa berhenti kapan saja.\"\n\nHadiah: %d Gold%s" % [int(preview["step"]), int(preview["gold"]), bonus]
	_open_dialogue("The Devil", [text], [
		{"text": "Naik satu tangga", "action": Callable(self, "_devil_climb")},
		{"text": "Berhenti", "action": Callable(self, "_devil_stop")},
	])

func _devil_climb() -> void:
	var res := DevilsBargain.climb(GameManager)
	if res.is_empty():
		_show_result("*Tangga itu sudah sunyi.*", Callable(self, "_open_special_menu"))
		return
	var text := "*Kau menaiki satu tangga.*\n\n+" + str(int(res["gold"])) + " Gold\n\nSesuatu di dalam dirimu bergeser — tanpa nama, tanpa angka."
	if bool(res["finished"]):
		text += "\n\nTangga terakhir. Kau berdiri di puncak. Hadiah tambahan: Potion JP x1."
	CrispSfx.play("purchase")
	_update_hud()
	_show_result(text, Callable(self, "_after_devil_step"))

func _after_devil_step() -> void:
	if DevilsBargain.can_climb(GameManager):
		_devil_menu()
	else:
		_open_special_menu()

func _devil_stop() -> void:
	DevilsBargain.stop(GameManager)
	_update_hud()
	_show_result("*Kau turun dari tangga. Suara tawa itu memudar di belakangmu.*\n\nKau membawa pulang apa yang sudah kau dapat.", Callable(self, "_open_special_menu"))

func _challenge_arcana(mode: String, _arcana_id: String) -> void:
	GameManager.combat_mode = mode
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/combat/CombatScene.tscn")
