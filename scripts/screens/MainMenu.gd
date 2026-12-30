extends Node2D

@onready var btn_story   : Button = $UI/VBox/BtnStory
@onready var btn_continue: Button = $UI/VBox/BtnContinue
@onready var btn_endless : Button = $UI/VBox/BtnEndless
@onready var btn_quit    : Button = $UI/VBox/BtnQuit

func _ready() -> void:
	if MusicManager != null:
		MusicManager.play_track("menu")
	btn_continue.visible = GameManager.has_save()
	if btn_continue.visible:
		btn_continue.grab_focus()
	else:
		btn_story.grab_focus()
	btn_story.pressed.connect(_on_story)
	btn_continue.pressed.connect(_on_continue)
	btn_endless.pressed.connect(_on_endless)
	btn_quit.pressed.connect(_on_quit)
	_add_footer_info()

func _add_footer_info() -> void:
	var footer := Label.new()
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.55, 0.5, 0.44, 1.0))
	var ending_text := "belum ada"
	if GameManager.endings_unlocked.size() > 0:
		var names: Array[String] = []
		for e in GameManager.endings_unlocked:
			names.append("Joker" if e == "joker" else "Jester")
		ending_text = ", ".join(names)
	var best := GameManager.get_endless_best()
	var best_text := "belum ada"
	if not best.is_empty():
		best_text = "Stage " + str(int(best["stage"])) + " (" + str(int(best["score"])) + " pts)"
	footer.text = "Ending terbuka: " + ending_text + "\nRekor Endless: " + best_text
	$UI/VBox.add_child(footer)

func _on_story() -> void:
	GameManager.clear_save()
	GameManager.reset_progress()
	GameManager.story_mode = true
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/screens/Act1Prologue.tscn")

func _on_continue() -> void:
	if not GameManager.load_progress():
		btn_continue.hide()
		btn_story.grab_focus()
		return
	GameManager.story_mode = true
	if not GameManager.act1_done:
		get_tree().change_scene_to_file("res://scenes/screens/Act1Prologue.tscn")
	elif not GameManager.tutorial_done:
		get_tree().change_scene_to_file("res://scenes/screens/TutorialScene.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")

func _on_endless() -> void:
	get_tree().change_scene_to_file("res://scenes/screens/EndlessSetup.tscn")

func _on_quit() -> void:
	get_tree().quit()
