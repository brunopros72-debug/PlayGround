extends CharacterBody2D
## Aiko Yukishiro — personaje jugable top-down.
## Los sprites provienen de assets/aiko/aiko_spriteframes.tres (recortes reales).
## walk_up y rest no existen en la hoja: se avisa y no se inventan fotogramas.

signal interaction_requested
signal rest_requested
signal animation_missing(animation_name: String)

const MISSING_ANIMATIONS := {
	"walk_up": "La hoja no contiene una vista de espaldas.",
	"rest": "La hoja no contiene una pose de descanso.",
}

@export var walk_speed := 72.0
@export var run_speed := 118.0
@export var acceleration := 780.0
@export var friction := 900.0
@export var touch_radius := 48.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var facing := Vector2.DOWN
var is_picking := false
var resting := false
var touch_vector := Vector2.ZERO
var _touch_index := -1
var _touch_start := Vector2.ZERO
var _reported_missing: Dictionary = {}


func _ready() -> void:
	sprite.sprite_frames = load("res://assets/aiko/aiko_spriteframes.tres")
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	_play("idle")


func _physics_process(delta: float) -> void:
	if is_picking:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	if resting:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_vector := keyboard + touch_vector
	if input_vector.length_squared() > 1.0:
		input_vector = input_vector.normalized()

	if input_vector != Vector2.ZERO:
		facing = _dominant_direction(input_vector)
		var running := Input.is_action_pressed("run") or touch_vector.length() > 0.86
		var target_speed := run_speed if running else walk_speed
		velocity = velocity.move_toward(input_vector * target_speed, acceleration * delta)
		_update_movement_animation(running)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		_update_idle_animation()

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_index = event.index
			_touch_start = event.position
			touch_vector = Vector2.ZERO
		elif event.index == _touch_index:
			_touch_index = -1
			touch_vector = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _touch_index:
		touch_vector = ((event.position - _touch_start) / touch_radius).limit_length(1.0)
	elif event.is_action_pressed("interact"):
		interaction_requested.emit()
		if not is_picking:
			_start_pick_up()
	elif event.is_action_pressed("rest"):
		rest_requested.emit()
		_try_rest()


func _dominant_direction(direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0.0 else Vector2.UP


func _update_movement_animation(running: bool) -> void:
	if facing == Vector2.LEFT:
		_play("walk_left", 1.55 if running else 1.0)
	elif facing == Vector2.RIGHT:
		sprite.flip_h = true
		_play("walk_left", 1.55 if running else 1.0)
	elif facing == Vector2.DOWN:
		if running and _has("run"):
			_play("run")
		else:
			_play("walk_down")
	else:
		# walk_up falta en la hoja: se mantiene idle, nunca se inventa una pose.
		_report_missing("walk_up")
		_play("idle")


func _update_idle_animation() -> void:
	sprite.flip_h = false
	_play("idle")


func _start_pick_up() -> void:
	if not _has("pick_up"):
		_report_missing("pick_up")
		return
	is_picking = true
	sprite.flip_h = facing.x > 0.0
	_play("pick_up")


func _try_rest() -> void:
	if _has("rest"):
		resting = not resting
		if resting:
			velocity = Vector2.ZERO
			_play("rest")
		else:
			_update_idle_animation()
	else:
		# No se usa la pose del libro como sustituto de "descansar".
		_report_missing("rest")


func _has(animation_name: String) -> bool:
	return sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name)


func _play(animation_name: String, speed_scale: float = 1.0) -> void:
	if not _has(animation_name):
		_report_missing(animation_name)
		animation_name = "idle"
	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)
	sprite.speed_scale = speed_scale


func _report_missing(animation_name: String) -> void:
	if _reported_missing.has(animation_name):
		return
	_reported_missing[animation_name] = true
	var notice := String(MISSING_ANIMATIONS.get(animation_name, "Animación no disponible: " + animation_name))
	print_rich("[color=#e6bc57]Aiko[/color]: %s (%s)" % [notice, animation_name])
	animation_missing.emit(animation_name)


func _on_sprite_animation_finished() -> void:
	if sprite.animation == &"pick_up":
		is_picking = false
		_update_idle_animation()
