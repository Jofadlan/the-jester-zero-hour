extends CanvasLayer

## Autoload pause menu + inventory kartu.
## Esc / ui_cancel membuka/menutup pause. Saat inventory terbuka, Esc kembali ke menu pause.

var _root: Control
var _menu_center: CenterContainer
var _inv_center: CenterContainer
var _btn_resume: Button
var _btn_inventory: Button
var _btn_main_menu: Button
var _btn_quit: Button
var _btn_sort_rank: Button
var _btn_sort_suit: Button
var _btn_inv_back: Button
var _sort_label: Label
var _inv_grid: GridContainer
var _deck: Array[Card] = []
var _sort_mode: String = "suit"
var _paused_scene: Node = null

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_build_deck()
	_render_inventory()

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
	return path != "res://scenes/screens/MainMenu.tscn" \
		and path != "res://scenes/screens/CreditScene.tscn" \
		and path != "res://scenes/screens/EndlessSetup.tscn"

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
	_btn_main_menu = _make_button("Kembali ke Menu Utama", vbox)
	_btn_quit = _make_button("Keluar", vbox)
	_btn_resume.pressed.connect(_resume)
	_btn_inventory.pressed.connect(_open_inventory)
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
	inv_title.text = "INVENTORY KARTU"
	inv_title.add_theme_font_size_override("font_size", 20)
	header.add_child(inv_title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_btn_sort_rank = Button.new()
	_btn_sort_rank.text = "Urut Rank"
	header.add_child(_btn_sort_rank)
	_btn_sort_suit = Button.new()
	_btn_sort_suit.text = "Urut Suit"
	header.add_child(_btn_sort_suit)
	_btn_inv_back = Button.new()
	_btn_inv_back.text = "Kembali"
	header.add_child(_btn_inv_back)
	_sort_label = Label.new()
	_sort_label.text = "Urutan: Suit"
	inv_vbox.add_child(_sort_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inv_vbox.add_child(scroll)
	_inv_grid = GridContainer.new()
	_inv_grid.columns = 13
	_inv_grid.add_theme_constant_override("h_separation", 4)
	_inv_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_inv_grid)

	_btn_sort_rank.pressed.connect(_set_sort_mode.bind("rank"))
	_btn_sort_suit.pressed.connect(_set_sort_mode.bind("suit"))
	_btn_inv_back.pressed.connect(_show_menu_panel)

func _make_button(label_text: String, parent: Node) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(300, 40)
	parent.add_child(btn)
	return btn

func _build_deck() -> void:
	_deck.clear()
	for suit in Card.Suit.values():
		for rank in Card.Rank.values():
			var card := Card.new()
			card.suit = suit
			card.rank = rank
			_deck.append(card)

## Urutkan deck inventory. mode: "rank" atau "suit".
func get_sorted_cards(mode: String) -> Array[Card]:
	var cards: Array[Card] = []
	cards.append_array(_deck)
	if mode == "rank":
		cards.sort_custom(func(a, b):
			if a.rank != b.rank:
				return a.rank < b.rank
			return a.suit < b.suit
		)
	else:
		cards.sort_custom(func(a, b):
			if a.suit != b.suit:
				return a.suit < b.suit
			return a.rank < b.rank
		)
	return cards

func _render_inventory() -> void:
	for child in _inv_grid.get_children():
		_inv_grid.remove_child(child)
		child.queue_free()
	for card in get_sorted_cards(_sort_mode):
		var lbl := Label.new()
		lbl.text = card.get_display_name()
		lbl.custom_minimum_size = Vector2(54, 28)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if card.suit == Card.Suit.HEARTS or card.suit == Card.Suit.DIAMONDS:
			lbl.add_theme_color_override("font_color", Color(0.9, 0.35, 0.3, 1.0))
		else:
			lbl.add_theme_color_override("font_color", Color(0.85, 0.82, 0.7, 1.0))
		_inv_grid.add_child(lbl)

func _set_sort_mode(mode: String) -> void:
	_sort_mode = "rank" if mode == "rank" else "suit"
	_sort_label.text = "Urutan: " + ("Rank" if _sort_mode == "rank" else "Suit")
	_render_inventory()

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
	_menu_center.visible = false
	_inv_center.visible = true
	_btn_sort_rank.grab_focus()

func _show_menu_panel() -> void:
	_inv_center.visible = false
	_menu_center.visible = true
	if _btn_resume != null:
		_btn_resume.grab_focus()

func _on_main_menu() -> void:
	_resume()
	get_tree().change_scene_to_file("res://scenes/screens/MainMenu.tscn")

func _on_quit() -> void:
	_resume()
	get_tree().quit()
