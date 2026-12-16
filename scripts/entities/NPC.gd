class_name NPC
extends Node2D

@export var npc_name: String = "NPC"
@export var npc_type: String = "magician"  # "magician" | "emperor" | "priestess"

@onready var label: Label = $Label
@onready var indicator: Label = $Indicator

var is_locked: bool = false

func _ready():
	add_to_group("npc")
	label.text = npc_name
	indicator.visible = false
	set_locked(false)

func set_locked(value: bool) -> void:
	is_locked = value
	if is_locked:
		modulate = Color(0.4, 0.4, 0.4, 1.0)
		indicator.text = "[?]"
		indicator.visible = false
	else:
		modulate = Color(1, 1, 1, 1)
		indicator.text = "[E]"

func show_indicator() -> void:
	indicator.visible = not is_locked

func hide_indicator() -> void:
	indicator.visible = false
