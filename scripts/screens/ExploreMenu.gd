extends Node2D

## ExploreMenu — Peta Wilayah: pilih area yang ingin dijelajahi.
## Tiap area punya Joker temuan sendiri (sekali per run), dan beberapa
## punya fasilitas khusus (toko, roda keberuntungan, Devil's Bargain, altar Arcana).

var _list: VBoxContainer
var _info: Label
var _gold_label: Label
var _buttons: Dictionary = {}

func _ready() -> void:
	if MusicManager != null:
		MusicManager.play_track("hub")
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.101960786, 0.078431375, 0.0627451, 1.0)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root := CenterContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PETA WILAYAH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	vbox.add_child(title)

	_gold_label = Label.new()
	_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_label.add_theme_color_override("font_color", Color(0.72, 0.66, 0.56, 1.0))
	vbox.add_child(_gold_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(700, 44)
	_info.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66, 1.0))
	vbox.add_child(_info)

	var btn_back := Button.new()
	btn_back.text = "Kembali ke Istana"
	btn_back.custom_minimum_size = Vector2(240, 38)
	btn_back.pressed.connect(_on_back_pressed)
	vbox.add_child(btn_back)
	btn_back.grab_focus()

func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_gold_label.text = "Gold: " + str(GameManager.gold) + "   ·   Potion JP: " + str(GameManager.potion_jp)
	_info.text = "Setiap area menyimpan satu Joker yang hanya bisa kau ambil sekali per perjalanan. Pilih dengan hati-hati."
	for area_id in AreaData.get_all_ids():
		var area: Dictionary = AreaData.get_area(area_id)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 38)
		var tag := ""
		if bool(area.get("arcana", false)):
			tag = "  [Altar Arcana]"
		elif bool(area.get("shop", false)):
			tag = "  [Toko]"
		elif bool(area.get("gamble", false)):
			tag = "  [Roda & Devil's Bargain]"
		elif int(area.get("joker", -1)) >= 0 and GameManager.is_area_discovered(area_id):
			tag = "  [Joker telah diambil]"
		btn.text = str(area["name"]) + "  —  " + str(area["subtitle"]) + tag
		btn.pressed.connect(_on_area_pressed.bind(area_id))
		btn.mouse_entered.connect(_on_area_hover.bind(area_id))
		_list.add_child(btn)
		_buttons[area_id] = btn
	# fokus ke tombol pertama
	var first: Button = null
	for area_id in AreaData.get_all_ids():
		first = _buttons.get(area_id, null)
		if first != null:
			break
	if first != null:
		first.grab_focus()

func _on_area_hover(area_id: String) -> void:
	var area: Dictionary = AreaData.get_area(area_id)
	_info.text = str(area.get("desc", ""))

func _on_area_pressed(area_id: String) -> void:
	GameManager.current_area = area_id
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/world/ExploreArea.tscn")

func _on_back_pressed() -> void:
	GameManager.current_area = "royalhall"
	get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")
