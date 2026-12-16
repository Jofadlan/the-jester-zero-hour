extends Node2D

@onready var btn_story   : Button = $UI/VBox/BtnStory
@onready var btn_continue: Button = $UI/VBox/BtnContinue
@onready var btn_endless : Button = $UI/VBox/BtnEndless
@onready var btn_quit    : Button = $UI/VBox/BtnQuit

func _ready() -> void:
	btn_continue.visible = GameManager.has_save()
	if btn_continue.visible:
		btn_continue.grab_focus()
	else:
		btn_story.grab_focus()
	btn_story.pressed.connect(_on_story)
	btn_continue.pressed.connect(_on_continue)
	btn_endless.pressed.connect(_on_endless)
	btn_quit.pressed.connect(_on_quit)

func _on_story() -> void:
	GameManager.clear_save()
	GameManager.reset_progress()
	GameManager.story_mode = true
	GameManager.save_progress()
	get_tree().change_scene_to_file("res://scenes/screens/TutorialScene.tscn")

func _on_continue() -> void:
	if not GameManager.load_progress():
		btn_continue.hide()
		btn_story.grab_focus()
		return
	GameManager.story_mode = true
	if GameManager.tutorial_done:
		get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/screens/TutorialScene.tscn")

func _on_endless() -> void:
	get_tree().change_scene_to_file("res://scenes/screens/EndlessSetup.tscn")

func _on_quit() -> void:
	get_tree().quit()
