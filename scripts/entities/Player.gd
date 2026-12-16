extends CharacterBody2D

const KECEPATAN = 130.0

var state: State
var states = {}
var vel = Vector2.ZERO
var arah_terakhir = Vector2.RIGHT

func _ready():
	states["idle"] = load("res://scripts/states/IdleState.gd").new()
	states["jalan"] = load("res://scripts/states/JalanState.gd").new()

	for s in states.values():
		s.player = self

	add_to_group("player")
	change_state("idle")

func get_animasi():
	return $AnimatedSprite2D

func change_state(new_state):
	if state:
		state.exit()
	state = states[new_state]
	state.enter()

func _physics_process(_delta):
	state.physics_update(_delta)
	velocity = vel
	move_and_slide()
