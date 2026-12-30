extends CanvasLayer

## Autoload pause menu + inventory Joker/item.
## Esc / ui_cancel membuka/menutup pause. Saat inventory terbuka, Esc kembali ke menu pause.

var _root: Control
var _menu_center: CenterContainer
var _inv_center: CenterContainer
var _btn_resume: Button
var _btn_inventory: Button
var _btn_world_map: Button
var _btn_main_menu: Button
var _btn_quit: Button
var _btn_inv_back: Button
var _inv_content: VBoxContainer
var _paused_scene: Node = null

const COLOR_GOLD := Color(0.788, 0.573, 0.165, 1.0)
const COLOR_TEXT := Color(0.85, 0.82, 0.74, 1.0)
const COLOR_MUTED := Color(0.6, 0.55, 0.48, 1.0)

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Pasang SFX klik/hover ke semua tombol, termasuk yang dibuat dinamis.
	get_tree().node_added.connect(_connect_button_sfx)
	_connect_button_sfx(get_tree().root)
	_build_ui()

func _connect_button_sfx(node: Node) -> void:
	if node is BaseButton and not node.has_meta(&"crisp_sfx_connected"):
		CrispSfx.connect_buttons(node)

func _process(_delta: float) -> void:
	if _root.visible and get_tree().current_scene != _paused_scene:
		_resume()

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if not _root.visible:
		if _can_pause():
			_open_pause()
			get_viewport().set_input_as_handled()
		return
	if _inv_center.visible:
		_show_menu_panel()
	else:
		_resume()
	get_viewport().set_input_as_handled()

func _can_pause() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var path := scene.scene_file_path
	var blocked := [
		"res://scenes/screens/MainMenu.tscn",
		"res://scenes/screens/CreditScene.tscn",
		"res://scenes/screens/EndlessSetup.tscn",
		"res://scenes/screens/Act1Prologue.tscn",
		"res://scenes/screens/Act3Nadir.tscn",
		"res://scenes/screens/Act0Ending.tscn",
		"res://scenes/screens/ExploreMenu.tscn",
	]
	return not blocked.has(path)

func _build_ui() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_menu_center = CenterContainer.new()
	_root.add_child(_menu_center)
	_menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	_menu_center.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "JEDA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	_btn_resume = _make_button("Lanjutkan", vbox)
	_btn_inventory = _make_button("Inventory", vbox)
	_btn_world_map = _make_button("Peta Wilayah", vbox)
	_btn_main_menu = _make_button("Kembali ke Menu Utama", vbox)
	_btn_quit = _make_button("Keluar", vbox)
	_btn_resume.pressed.connect(_resume)
	_btn_inventory.pressed.connect(_open_inventory)
	_btn_world_map.pressed.connect(_on_world_map)
	_btn_main_menu.pressed.connect(_on_main_menu)
	_btn_quit.pressed.connect(_on_quit)

	_inv_center = CenterContainer.new()
	_inv_center.visible = false
	_root.add_child(_inv_center)
	_inv_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var inv_panel := PanelContainer.new()
	_inv_center.add_child(inv_panel)
	var inv_vbox := VBoxContainer.new()
	inv_vbox.add_theme_constant_override("separation", 10)
	inv_panel.add_child(inv_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	inv_vbox.add_child(header)
	var inv_title := Label.new()
	inv_title.text = "INVENTORY"
	inv_title.add_theme_font_size_override("font_size", 20)
	header.add_child(inv_title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_btn_inv_back = Button.new()
	_btn_inv_back.text = "Kembali"
	header.add_child(_btn_inv_back)
	_btn_inv_back.pressed.connect(_show_menu_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_vbox.add_child(scroll)
	_inv_content = VBoxContainer.new()
	_inv_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_inv_content)

func _make_button(label_text: String, parent: Node) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(300, 40)
	parent.add_child(btn)
	return btn

func _clear_inventory_content() -> void:
	for child in _inv_content.get_children():
		_inv_content.remove_child(child)
		child.queue_free()

func _add_inventory_label(text: String, color: Color = COLOR_TEXT, font_size: int = 15) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(640, 0)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	_inv_content.add_child(lbl)
	return lbl

func _add_joker_entry(header: String, joker: JokerData, action_text: String = "", action: Callable = Callable()) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_inv_content.add_child(row)
	if joker == null:
		var empty := Label.new()
		empty.text = header + ": [kosong]"
		empty.add_theme_color_override("font_color", COLOR_MUTED)
		row.add_child(empty)
		return
	var name_label := Label.new()
	name_label.text = header + ": " + joker.display_name + "  (Cost: " + str(joker.jp_cost) + " JP)"
	name_label.add_theme_color_override("font_color", COLOR_GOLD)
	row.add_child(name_label)
	var desc := Label.new()
	desc.text = "    " + joker.get_description()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(600, 0)
	desc.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(desc)
	if action_text != "" and action.is_valid():
		var btn := Button.new()
		btn.text = action_text
		btn.pressed.connect(action)
		row.add_child(btn)

func _render_inventory() -> void:
	_clear_inventory_content()
	_add_inventory_label("Gold: " + str(GameManager.gold) + "   ·   Potion JP: " + str(GameManager.potion_jp), COLOR_TEXT, 14)

	_add_inventory_label("JOKER TERPASANG", COLOR_GOLD, 17)
	for i in 2:
		var joker: JokerData = GameManager.joker_slots[i]
		_add_joker_entry("Slot " + str(i + 1), joker, "Simpan ke Inventori",
			_on_slot_to_inventory.bind(i))

	if GameManager.story_mode:
		_add_inventory_label("INVENTORI (1 SLOT)", COLOR_GOLD, 17)
		var inv_joker: JokerData = GameManager.joker_inventory
		if inv_joker == null:
			_add_inventory_label("Inventori: [kosong]", COLOR_MUTED)
		else:
			var name_label := Label.new()
			name_label.text = inv_joker.display_name + "  (Cost: " + str(inv_joker.jp_cost) + " JP)"
			name_label.add_theme_color_override("font_color", COLOR_GOLD)
			_inv_content.add_child(name_label)
			var desc := Label.new()
			desc.text = inv_joker.get_description()
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc.custom_minimum_size = Vector2(640, 0)
			desc.add_theme_color_override("font_color", COLOR_TEXT)
			_inv_content.add_child(desc)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_inv_content.add_child(row)
			for i in 2:
				var btn := Button.new()
				btn.text = "Pasang ke Slot " + str(i + 1)
				btn.pressed.connect(_on_equip_inventory.bind(i))
				row.add_child(btn)

	_add_inventory_label("ITEM", COLOR_GOLD, 17)
	if GameManager.potion_jp > 0:
		_add_inventory_label("Potion JP x" + str(GameManager.potion_jp) + " — memulihkan 5 JP saat dipakai di pertarungan.", COLOR_TEXT, 14)
	else:
		_add_inventory_label("Belum ada item.", COLOR_MUTED)

	_add_inventory_label("GLOSARIUM JOKER", COLOR_GOLD, 17)
	for joker_type in JokerData.JokerType.values():
		var joker := JokerFactory.create_by_type(joker_type)
		if joker == null:
			continue
		_add_inventory_label("• " + joker.display_name + " (" + str(joker.jp_cost) + " JP) — " + joker.description, COLOR_TEXT, 13)

func _refresh_paused_scene_jokers() -> void:
	if _paused_scene != null and _paused_scene.has_method("_update_joker_display"):
		_paused_scene._update_joker_display()

func _on_equip_inventory(slot_index: int) -> void:
	if GameManager.equip_inventory_joker(slot_index) == null:
		return
	_render_inventory()
	_refresh_paused_scene_jokers()

func _on_slot_to_inventory(slot_index: int) -> void:
	if GameManager.move_slot_to_inventory(slot_index) == null:
		return
	_render_inventory()
	_refresh_paused_scene_jokers()

func _open_pause() -> void:
	_paused_scene = get_tree().current_scene
	_root.visible = true
	_show_menu_panel()
	get_tree().paused = true

func _resume() -> void:
	get_tree().paused = false
	_root.visible = false
	_inv_center.visible = false
	_menu_center.visible = true
	_paused_scene = null

func _open_inventory() -> void:
	_render_inventory()
	_menu_center.visible = false
	_inv_center.visible = true
	_btn_inv_back.grab_focus()

func _show_menu_panel() -> void:
	_inv_center.visible = false
	_menu_center.visible = true
	if _btn_resume != null:
		_btn_resume.grab_focus()

func _on_main_menu() -> void:
	_resume()
	get_tree().change_scene_to_file("res://scenes/screens/MainMenu.tscn")

func _on_world_map() -> void:
	GameManager.current_area = "royalhall"
	_resume()
	get_tree().change_scene_to_file("res://scenes/screens/ExploreMenu.tscn")

func _on_quit() -> void:
	_resume()
	get_tree().quit()
