extends CharacterBody2D

const KECEPATAN = 130.0

var state: State
var states = {}
var vel = Vector2.ZERO
var arah_terakhir = Vector2.RIGHT
var movement_locked: bool = false

func _ready():
	states["idle"] = load("res://scripts/states/IdleState.gd").new()
	states["jalan"] = load("res://scripts/states/JalanState.gd").new()

	for s in states.values():
		s.player = self

	add_to_group("player")
	_apply_death_mark()
	change_state("idle")

func _apply_death_mark() -> void:
	# The Death (XIII): setelah dikalahkan, visual Jester berubah permanen — lebih murung.
	if GameManager.death_marked:
		modulate = Color(0.68, 0.68, 0.80, 1.0)
		if has_node("AnimatedSprite2D"):
			$AnimatedSprite2D.self_modulate = Color(0.78, 0.80, 0.90, 1.0)

func set_movement_locked(locked: bool) -> void:
	movement_locked = locked
	if locked:
		vel = Vector2.ZERO
		velocity = Vector2.ZERO
		if state != null and state != states.get("idle"):
			change_state("idle")

func get_animasi():
	return $AnimatedSprite2D

func change_state(new_state):
	if state:
		state.exit()
	state = states[new_state]
	state.enter()

func _physics_process(_delta):
	if movement_locked:
		vel = Vector2.ZERO
		velocity = Vector2.ZERO
		return
	state.physics_update(_delta)
	velocity = vel
	move_and_slide()
