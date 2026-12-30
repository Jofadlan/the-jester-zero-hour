extends Node2D

@onready var boss_area  : Node2D  = $BossArea
@onready var boss_label : Label   = $BossArea/BossLabel
@onready var boss_zone  : Area2D  = $BossArea/BossZone

@onready var boss_dialogue_panel : PanelContainer = $UIPopUp/BossDialoguePanel
@onready var boss_dialogue_text  : Label          = $UIPopUp/BossDialoguePanel/Vbox/BossText
@onready var btn_boss_confirm    : Button         = $UIPopUp/BossDialoguePanel/Vbox/BtnConfirm

var _player: Node = null

func _ready():
	if MusicManager != null:
		MusicManager.play_track("act3")
	$StairExit.body_entered.connect(_on_stair_exit_body_entered)
	if GameManager.target_spawn_node != "":
		var players = get_tree().get_nodes_in_group("player")
		var spawn_point = find_child(GameManager.target_spawn_node, true, false)
		if players.size() > 0 and spawn_point:
			players[0].global_position = spawn_point.global_position
		GameManager.target_spawn_node = ""

	var players_now = get_tree().get_nodes_in_group("player")
	if players_now.size() > 0:
		_player = players_now[0]

	boss_dialogue_panel.hide()
	btn_boss_confirm.pressed.connect(_on_boss_confirm)
	boss_zone.body_entered.connect(_on_boss_zone_entered)
	_refresh_boss_area()

func _set_player_locked(locked: bool) -> void:
	if _player != null and _player.has_method("set_movement_locked"):
		_player.set_movement_locked(locked)

func _on_stair_exit_body_entered(body):
	if body.is_in_group("player") and not boss_dialogue_panel.visible:
		get_tree().change_scene_to_file("res://scenes/world/RoyalHall.tscn")

func _refresh_boss_area() -> void:
	var unlocked = GameManager.normal_combat_cleared
	boss_label.text = "[ The Lovers ]" if unlocked else "[ ??? ]"
	boss_area.modulate = Color(1, 1, 1, 1) if unlocked else Color(0.35, 0.3, 0.3, 1)

func _on_boss_zone_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if not GameManager.normal_combat_cleared:
		return
	if boss_dialogue_panel.visible:
		return
	_show_boss_dialogue()

func _show_boss_dialogue() -> void:
	var extra := ""
	if GameManager.death_marked:
		extra = "\n\n*Sejak pertemuanmu dengan Death, bayanganmu terasa lebih berat.*"
	boss_dialogue_text.text = (
		"*Suara itu terdengar lebih berat dari sebelumnya...*\n\n" +
		"\"Kau sudah sampai di sini.\n\n" +
		"Yang ada di balik pintu itu bukan musuh biasa. " +
		"Ia adalah cerminan dari pilihan yang belum pernah kau buat — " +
		"dan semua yang ingin kau hindari dari dirimu sendiri.\n\n" +
		"Apakah kau siap menghadapinya?\"" + extra
	)
	boss_dialogue_panel.show()
	_set_player_locked(true)
	btn_boss_confirm.grab_focus()

func _on_boss_confirm() -> void:
	_set_player_locked(false)
	boss_dialogue_panel.hide()
	if not GameManager.act3_done:
		get_tree().change_scene_to_file("res://scenes/screens/Act3Nadir.tscn")
		return
	GameManager.combat_mode = "boss"
	get_tree().change_scene_to_file("res://scenes/combat/CombatScene.tscn")
