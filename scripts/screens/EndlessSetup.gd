extends Control

## Layar pemilihan Joker untuk Endless Mode.
## Menampilkan Joker yang pernah didapat di Story (profile persisten).

var _joker_buttons: Dictionary = {}
var _selected: Array[int] = []
var _slot_label: Label
var _list_box: VBoxContainer
var _btn_start: Button

func _ready() -> void:
	if MusicManager != null:
		MusicManager.play_track("menu")
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.101960786, 0.078431375, 0.0627451, 1)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "ENDLESS MODE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	vbox.add_child(title)

	var info := Label.new()
	info.text = "Pilih hingga 2 Joker yang sudah kau dapat dari Story."
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 1.0))
	vbox.add_child(info)

	var lb_label := Label.new()
	lb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_label.add_theme_font_size_override("font_size", 13)
	lb_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	var best := GameManager.get_endless_best()
	if best.is_empty():
		lb_label.text = "Papan Skor Endless: belum ada rekor."
	else:
		var parts: Array[String] = []
		for i in GameManager.endless_leaderboard.size():
			var entry: Dictionary = GameManager.endless_leaderboard[i]
			parts.append("#" + str(i + 1) + " Stage " + str(int(entry["stage"])) + " · " + str(int(entry["score"])) + " pts")
		lb_label.text = "Papan Skor Endless:  " + "   ".join(parts)
	vbox.add_child(lb_label)
	lb_label.set_meta(&"endless_leaderboard_label", true)

	_slot_label = Label.new()
	_slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	vbox.add_child(_slot_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)

	var unlocked := GameManager.get_unlocked_joker_types()
	if unlocked.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Belum ada Joker yang didapat dari Story.\nKau tetap bisa mulai Endless tanpa Joker."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_color_override("font_color", Color(0.6, 0.55, 0.48, 1.0))
		_list_box.add_child(empty_label)
	else:
		for joker_type in unlocked:
			var joker := JokerFactory.create_by_type(joker_type)
			if joker == null:
				continue
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 38)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.pressed.connect(_toggle_joker.bind(joker_type))
			_list_box.add_child(btn)
			_joker_buttons[joker_type] = btn

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox)
	_btn_start = Button.new()
	_btn_start.custom_minimum_size = Vector2(220, 40)
	hbox.add_child(_btn_start)
	_btn_start.pressed.connect(_on_start_pressed)
	var btn_back := Button.new()
	btn_back.text = "Kembali"
	btn_back.custom_minimum_size = Vector2(160, 40)
	hbox.add_child(btn_back)
	btn_back.pressed.connect(_on_back_pressed)

	_refresh_buttons()
	_btn_start.grab_focus()

func _toggle_joker(joker_type: int) -> void:
	if _selected.has(joker_type):
		_selected.erase(joker_type)
	elif _selected.size() < 2:
		_selected.append(joker_type)
	_refresh_buttons()

func _refresh_buttons() -> void:
	for joker_type in _joker_buttons:
		var joker := JokerFactory.create_by_type(joker_type)
		joker.reveal()
		var prefix := "[✓] " if _selected.has(joker_type) else "[ ] "
		_joker_buttons[joker_type].text = prefix + joker.display_name + "  —  " + \
			joker.description + "  (Cost: " + str(joker.jp_cost) + " JP)"
	var slots: Array[String] = []
	for i in 2:
		if i < _selected.size():
			var joker := JokerFactory.create_by_type(_selected[i])
			slots.append("Slot " + str(i + 1) + ": " + joker.display_name)
		else:
			slots.append("Slot " + str(i + 1) + ": [kosong]")
	_slot_label.text = " | ".join(slots)
	_btn_start.text = "Mulai Endless" if _selected.is_empty() else \
		"Mulai Endless (" + str(_selected.size()) + " Joker)"

func _on_start_pressed() -> void:
	GameManager.reset_progress()
	GameManager.story_mode = false
	for i in 2:
		if i < _selected.size():
			var joker := JokerFactory.create_by_type(_selected[i])
			if joker != null:
				joker.reveal()
				GameManager.joker_slots[i] = joker
	get_tree().change_scene_to_file("res://scenes/combat/CombatScene.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/screens/MainMenu.tscn")
