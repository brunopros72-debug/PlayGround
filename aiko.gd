extends CharacterBody2D

@export var walk_speed := 72.0
@export var run_speed := 118.0
@export var acceleration := 780.0
@export var friction := 900.0

@onready var animation: AnimatedSprite2D = $AnimatedSprite2D
@onready var rest_timer: Timer = $RestTimer

var facing := Vector2.DOWN
var resting := false

func _physics_process(delta: float) -> void:
	if resting:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	var input_vector := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	if input_vector.length_squared() > 1.0:
		input_vector = input_vector.normalized()

	if input_vector != Vector2.ZERO:
		facing = dominant_direction(input_vector)
		var speed := run_speed if Input.is_action_pressed("run") else walk_speed
		velocity = velocity.move_toward(input_vector * speed, acceleration * delta)
		play_movement_animation()
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		play_idle_animation()

	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("rest"):
		resting = !resting
		if resting:
			velocity = Vector2.ZERO
			play_animation("rest")
		else:
			play_idle_animation()
	elif event.is_action_pressed("interact"):
		play_animation("pick_up")

func dominant_direction(direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0.0 else Vector2.UP

func play_movement_animation() -> void:
	var prefix := "run" if Input.is_action_pressed("run") else "walk"
	var suffix := "down" if facing == Vector2.DOWN else ("up" if facing == Vector2.UP else ("left" if facing == Vector2.LEFT else "right"))
	play_animation(prefix + "_" + suffix)

func play_idle_animation() -> void:
	var suffix := "down" if facing == Vector2.DOWN else ("up" if facing == Vector2.UP else ("left" if facing == Vector2.LEFT else "right"))
	play_animation("idle_" + suffix)

func play_animation(animation_name: String) -> void:
	if animation.sprite_frames == null:
		return
	if animation.sprite_frames.has_animation(animation_name) and animation.animation != animation_name:
		animation.play(animation_name)
