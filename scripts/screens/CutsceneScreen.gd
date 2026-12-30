class_name CutsceneScreen
extends Node2D

## Basis layar cutscene naratif: background full-screen, panel teks, pilihan,
## portrait karakter opsional, BGM otomatis, dan tombol lewati.

var _bg_layer: CanvasLayer
var _bg_tex: TextureRect
var _dim: ColorRect
var _ui: CanvasLayer
var _chapter_label: Label
var _portrait_tex: TextureRect
var _panel: PanelContainer
var _speaker_label: Label
var _text_label: Label
var _choice_box: VBoxContainer
var _btn_row: HBoxContainer
var _btn_next: Button
var _btn_skip: Button
var _choice_buttons: Array[Button] = []

var _steps: Array = []
var _step_index: int = -1
var _finish_callback: Callable = Callable()
var _allow_skip: bool = true
var _finished: bool = false
var _bg_cache: Dictionary = {}

func _base_ready(chapter_title: String, bgm: String, allow_skip: bool = true) -> void:
	_allow_skip = allow_skip
	if MusicManager != null and bgm != "":
		MusicManager.play_track(bgm)

	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -2
	add_child(_bg_layer)
	_bg_tex = TextureRect.new()
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.modulate = Color(0.72, 0.68, 0.68, 1.0)
	_bg_layer.add_child(_bg_tex)
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)

	_dim = ColorRect.new()
	_dim.color = Color(0.035, 0.02, 0.02, 0.30)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_chapter_label = Label.new()
	_chapter_label.text = chapter_title
	_chapter_label.position = Vector2(26, 16)
	_chapter_label.add_theme_font_size_override("font_size", 15)
	_chapter_label.add_theme_color_override("font_color", Color(0.788, 0.573, 0.165, 1.0))
	_chapter_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_chapter_label.add_theme_constant_override("shadow_offset_x", 2)
	_chapter_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui.add_child(_chapter_label)

	_portrait_tex = TextureRect.new()
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.position = Vector2(28, 250)
	_portrait_tex.size = Vector2(170, 170)
	_portrait_tex.visible = false
	_ui.add_child(_portrait_tex)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 22.0
	_panel.offset_right = -22.0
	_panel.offset_top = -272.0
	_panel.offset_bottom = -16.0
	_ui.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)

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
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_label.custom_minimum_size = Vector2(0, 110)
	_text_label.add_theme_font_size_override("font_size", 16)
	_text_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84, 1.0))
	vbox.add_child(_text_label)

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 5)
	_choice_box.visible = false
	vbox.add_child(_choice_box)

	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_END
	_btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_btn_row)

	_btn_skip = Button.new()
	_btn_skip.text = "Lewati »"
	_btn_skip.custom_minimum_size = Vector2(120, 34)
	_btn_skip.visible = allow_skip
	_btn_skip.pressed.connect(_on_skip_pressed)
	_btn_row.add_child(_btn_skip)

	_btn_next = Button.new()
	_btn_next.text = "Lanjut ▶"
	_btn_next.custom_minimum_size = Vector2(160, 34)
	_btn_next.pressed.connect(_on_next_pressed)
	_btn_row.add_child(_btn_next)

func set_background(path: String) -> void:
	if path == "":
		return
	if not _bg_cache.has(path):
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		_bg_cache[path] = tex
	_bg_tex.texture = _bg_cache[path]

func set_portrait(path: String) -> void:
	if path == "":
		_portrait_tex.visible = false
		return
	if ResourceLoader.exists(path):
		_portrait_tex.texture = load(path)
		_portrait_tex.visible = _portrait_tex.texture != null
	else:
		_portrait_tex.visible = false

func set_chapter(text: String) -> void:
	_chapter_label.text = text

func set_skip_visible(v: bool) -> void:
	_btn_skip.visible = v and _allow_skip

func _run_steps(steps: Array, on_finished: Callable) -> void:
	_steps = steps
	_finish_callback = on_finished
	_step_index = -1
	_finished = false
	_advance()

func _advance() -> void:
	if _finished:
		return
	_step_index += 1
	if _step_index >= _steps.size():
		_finish()
		return
	_apply_step(_steps[_step_index])

func _apply_step(step: Dictionary) -> void:
	if step.has("bg"):
		set_background(step["bg"])
	if step.has("portrait"):
		set_portrait(step["portrait"])
	if step.has("bgm") and MusicManager != null:
		MusicManager.play_track(step["bgm"])
	if step.has("chapter"):
		set_chapter(step["chapter"])
	if step.has("speaker") and str(step["speaker"]) != "":
		_speaker_label.text = str(step["speaker"])
		_speaker_label.visible = true
	else:
		_speaker_label.visible = false
	_text_label.text = str(step.get("text", ""))
	_clear_choice_buttons()
	if step.has("choices"):
		_show_choices(step["choices"])
	else:
		_btn_next.visible = true
		_btn_next.text = str(step.get("button", "Lanjut ▶"))
		_btn_next.grab_focus()

func _clear_choice_buttons() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_choice_buttons.clear()
	_choice_box.visible = false
	_btn_next.visible = true

func _show_choices(choices: Array) -> void:
	_btn_next.visible = false
	_choice_box.visible = true
	for c in choices:
		var btn := Button.new()
		btn.text = str(c.get("text", "..."))
		btn.disabled = bool(c.get("disabled", false))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 34)
		btn.pressed.connect(_on_choice_pressed.bind(c))
		_choice_box.add_child(btn)
		_choice_buttons.append(btn)
	for btn in _choice_buttons:
		if not btn.disabled:
			btn.grab_focus()
			break

func _on_choice_pressed(choice: Dictionary) -> void:
	if _finished:
		return
	if choice.has("action") and choice["action"] is Callable:
		(choice["action"] as Callable).call()
	if bool(choice.get("advance", true)):
		_advance()

func _on_next_pressed() -> void:
	_advance()

func _on_skip_pressed() -> void:
	if not _allow_skip:
		return
	_finish()

func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _finish_callback.is_valid():
		var cb := _finish_callback
		_finish_callback = Callable()
		cb.call()

func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		if _btn_next.visible and not _choice_box.visible:
			_advance()
			get_viewport().set_input_as_handled()
