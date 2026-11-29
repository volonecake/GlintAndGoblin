class_name MouseEnemy
extends Enemy

@export_group("Throwing")
@export var bomb_scene: PackedScene
@export var throw_interval: float = 3.0
@export var windup: float = 0.5
@export var preferred_distance: float = 150.0
@export var distance_tolerance: float = 30.0
@export var max_throw_range: float = 220.0
@export var scatter: float = 12.0          # random landing offset in pixels

@export_group("Limp")
@export var step_rate: float = 5.0         # steps per second while walking
@export var limp_angle_deg: float = 8.0
@export var bob_height: float = 1.5

var throw_timer := 1.5
var windup_left := -1.0
var step_phase := 0.0

func _physics_process(delta: float) -> void:
	contact_timer -= delta
	stun_timer -= delta
	throw_timer -= delta

	if stun_timer > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * 1.5 * delta)
	elif target != null:
		var to_target := target.global_position - global_position
		var dist := to_target.length()
		var desired := Vector2.ZERO
		if dist > preferred_distance + distance_tolerance:
			desired = to_target.normalized() * speed
		elif dist < preferred_distance - distance_tolerance:
			desired = -to_target.normalized() * speed
		velocity = velocity.move_toward(desired, acceleration * delta)
		if absf(to_target.x) > 4.0:
			facing_left = to_target.x < 0.0
		_update_throwing(delta)

	move_and_slide()
	_check_contact_damage()
	_update_animation()

func _update_throwing(delta: float) -> void:
	if windup_left > 0.0:
		windup_left -= delta
		if windup_left <= 0.0:
			_throw()
			windup_left = -1.0
			throw_timer = throw_interval
			sprite.self_modulate = Color.WHITE
	elif throw_timer <= 0.0:
		windup_left = windup
		sprite.self_modulate = Color(1.0, 0.6, 0.9)   # tint = about to throw

func _throw() -> void:
	var to_target := target.global_position - global_position
	var landing := global_position + to_target.limit_length(max_throw_range)
	landing += Vector2(randf_range(-scatter, scatter), randf_range(-scatter, scatter))

	var bomb: JellyBomb = bomb_scene.instantiate()
	get_parent().add_child(bomb)
	bomb.launch(global_position, landing)

# overrides the base version which would normally look for walk_left / idle_left
func _update_animation() -> void:
	sprite.flip_h = (facing_left != art_faces_left)

	if velocity.length() > 5.0:
		step_phase += get_physics_process_delta_time() * step_rate * TAU
		var s := sin(step_phase)
		sprite.rotation = deg_to_rad(limp_angle_deg) * s * (1.0 if s > 0.0 else 0.4)
		sprite.position.y = -absf(s) * bob_height
	else:
		sprite.rotation = lerpf(sprite.rotation, 0.0, 0.2)
		sprite.position.y = lerpf(sprite.position.y, 0.0, 0.2)
