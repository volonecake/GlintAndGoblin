class_name Player
extends CharacterBody2D

@export var aim_linger: float = 0.25

@export_group("Movement")
@export var max_speed: float = 90.0
@export var acceleration: float = 1200.0   # high = more snappy
@export var friction: float = 1600.0       # slightly higher than accel so player stops crisply

@export_group("Dodge Roll")
@export var roll_speed: float = 200.0
@export var roll_duration: float = 0.35
@export var roll_cooldown: float = 0.25
@export var roll_slowdown: float = 600.0   # how quickly the roll bleeds off at the end
@export var vertical_bias: float = 1.0   # above 1 is when up/down animations win more often on diagonals

@export_group("Shooting")
@export var fireball_scene: PackedScene
@export var fire_rate: float = 4.0         # shots per second
@export var fireball_speed: float = 220.0
@export var muzzle_distance: float = 14.0  # how far from the player's center the fireball spawns
@export var spread_deg: float = 12.0   # angle between fireballs

@export_group("Health")
@export var max_health: int = 5
@export var hit_invuln_time: float = 0.8

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

signal health_changed(current: int, maximum: int)
signal died

var fire_cooldown := 0.0
var is_rolling := false
var is_invulnerable := false
var can_roll := true
var roll_dir := Vector2.ZERO
var roll_time := 0.0
var aim_timer := 0.0
var last_facing := Vector2.DOWN
var knockback_timer := 0.0
var flash_tween: Tween
var roll_flip := false

var health: int
var hit_timer := 0.0
var dead := false

var parasites: Array[Parasite] = []
var base_fire_rate: float
var base_fireball_speed: float
var base_max_speed: float
var base_roll_cooldown: float
var base_max_health: int

func _ready() -> void:
	base_fire_rate = fire_rate
	base_fireball_speed = fireball_speed
	base_max_speed = max_speed
	base_roll_cooldown = roll_cooldown
	base_max_health = max_health
	parasites = RunState.parasites.duplicate()
	if parasites.is_empty():
		parasites = [RunState.SHRIMP]   # this is for arena mode since arena doesnt call RunState. defaults to the shrimp parasite.
	recalc_stats()
	health = max_health

func recalc_stats() -> void:
	fire_rate = base_fire_rate
	fireball_speed = base_fireball_speed
	max_speed = base_max_speed
	roll_cooldown = base_roll_cooldown
	max_health = base_max_health
	for p in parasites:
		fire_rate *= p.fire_rate_mult
		fireball_speed *= p.fireball_speed_mult
		max_speed *= p.move_speed_mult
		roll_cooldown *= p.roll_cooldown_mult
		max_health += p.bonus_max_health

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	hit_timer -= delta

	#refreshes timer when attacking
	if Input.is_action_pressed("attack"):
		aim_timer = aim_linger
	else:
		aim_timer = maxf(aim_timer - delta, 0.0)
		
	fire_cooldown -= delta
	if Input.is_action_pressed("attack") and fire_cooldown <= 0.0 and not is_rolling:
		_shoot()
		
	if Input.is_action_just_pressed("dodge") and can_roll and not is_rolling:
		_start_roll(input_dir)

	knockback_timer -= delta
	if is_rolling:
		_process_roll(delta)
	elif knockback_timer <= 0.0:
		_process_movement(input_dir, delta)

	move_and_slide()
	_update_animation(input_dir)

func _shoot() -> void:
	fire_cooldown = 1.0 / fire_rate
	aim_timer = aim_linger

	var count := 1
	var damage_bonus := 0
	for p in parasites:
		count += p.extra_fireballs
		damage_bonus += p.fireball_damage_bonus

	var aim := _aim_dir()
	for i in count:
		# spread the bullets evenly around the aim direction (around 10 degrees apart). this will make the game look more like a bullet hell with bulets being less precise iykwim.
		var offset_deg := (i - (count - 1) / 2.0) * spread_deg
		var dir := aim.rotated(deg_to_rad(offset_deg))
		var fb: Projectile = fireball_scene.instantiate()
		fb.global_position = global_position + aim * muzzle_distance
		fb.velocity = dir * fireball_speed
		fb.rotation = dir.angle()
		fb.damage += damage_bonus
		get_tree().current_scene.add_child(fb)

func _flash() -> void:
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color(3, 3, 3)
	flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.5)

func take_damage(amount: int, from_position: Vector2 = Vector2.ZERO) -> void:
	if dead or is_invulnerable or hit_timer > 0.0:
		return
	health = maxi(health - amount, 0)
	hit_timer = hit_invuln_time
	health_changed.emit(health, max_health)
	get_tree().call_group("camera", "add_trauma", 0.4)
	velocity = (global_position - from_position).normalized() * 220.0
	knockback_timer = 0.15
	_blink()
	if health == 0:
		_die()

func heal(amount: int) -> void:
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)

func _blink() -> void:
	var tw := create_tween().set_loops(int(hit_invuln_time / 0.1))
	tw.tween_property(sprite, "modulate", Color(10, 10, 10, 1), 0.01)
	tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.01)

func _die() -> void:
	dead = true
	print("player dead")
	velocity = Vector2.ZERO
	set_physics_process(false)   # TODO: death animation
	died.emit()

func _process_movement(input_dir: Vector2, delta: float) -> void:
	if input_dir != Vector2.ZERO:
		velocity = velocity.move_toward(input_dir * max_speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

func _start_roll(input_dir: Vector2) -> void:
	roll_dir = input_dir if input_dir != Vector2.ZERO else _aim_dir()
	is_rolling = true
	is_invulnerable = true
	can_roll = false
	roll_time = 0.0
	velocity = roll_dir * roll_speed
	get_tree().call_group("camera", "add_trauma", 0.08)

	last_facing = roll_dir 

	var more_vertical := absf(roll_dir.y) * vertical_bias > absf(roll_dir.x)

	if not more_vertical:
		sprite.flip_h = roll_dir.x > 0.0
		_play_slide("slide_left")
	elif roll_dir.y < 0.0:
		sprite.flip_h = false
		_play_slide("slide_up")
	else:
		sprite.flip_h = false
		sprite.speed_scale = 1.0
		sprite.play("walk_down")   # swap for _play_slide("slide_down") when that art exists
		
func _play_slide(anim: String) -> void:
	var frames := sprite.sprite_frames
	var length := frames.get_frame_count(anim) / frames.get_animation_speed(anim)
	sprite.speed_scale = length / roll_duration
	sprite.play(anim)
		
func _process_roll(delta: float) -> void:
	roll_time += delta
	#full speed for the first 60%, then ease out
	if roll_time > roll_duration * 0.6:
		velocity = velocity.move_toward(roll_dir * max_speed * 0.5, roll_slowdown * delta)
	#I-frames last most of the roll but not all of it, so it has a risk window
	if roll_time > roll_duration * 0.8:
		is_invulnerable = false
	if roll_time >= roll_duration:
		is_rolling = false
		is_invulnerable = false
		sprite.flip_h = false
		sprite.speed_scale = 1.0
		await get_tree().create_timer(roll_cooldown, false).timeout
		can_roll = true

func _aim_dir() -> Vector2:
	return (get_global_mouse_position() - global_position).normalized()

func _update_animation(input_dir: Vector2) -> void:
	if is_rolling:
		return #TODO: add rolling animation here

	var attacking := aim_timer > 0.0

	if attacking:
		last_facing = _aim_dir()
	elif input_dir != Vector2.ZERO:
		last_facing = input_dir

	var dir_name := _direction_name(last_facing)

	if input_dir == Vector2.ZERO:
		sprite.play("idle_" + dir_name)
	else:
		sprite.play("walk_" + dir_name)
		
func _direction_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "right" if v.x > 0 else "left"
	return "down" if v.y > 0 else "up"
