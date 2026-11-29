class_name JellyBomb
extends Node2D

@export var damage: int = 2               # half hearts, 2=one heart
@export var blast_radius: float = 28.0
@export var flight_time: float = 0.9
@export var arc_height: float = 40.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var start_pos := Vector2.ZERO
var t := 0.0
var landed := false

func _ready() -> void:
	z_index = 1
	sprite.play("idle")


func launch(from: Vector2, to: Vector2) -> void:
	global_position = to
	start_pos = from

func _process(delta: float) -> void:
	if landed:
		return
	t += delta
	var p := clampf(t / flight_time, 0.0, 1.0)
	sprite.position = (start_pos - global_position).lerp(Vector2.ZERO, p)
	sprite.position.y -= sin(p * PI) * arc_height
	queue_redraw()
	if p >= 1.0:
		_explode()

func _draw() -> void:
	if landed:
		return
	#Landing warning. It grows more visible as the bomb gets closer
	var p := clampf(t / flight_time, 0.0, 1.0)
	draw_circle(Vector2.ZERO, blast_radius, Color(1.0, 0.3, 0.3, 0.1 + 0.2 * p))
	draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 24, Color(1.0, 0.3, 0.3, 0.6), 1.0)

func _explode() -> void:
	landed = true
	queue_redraw()
	sprite.position = Vector2.ZERO
	sprite.play("explode")
	get_tree().call_group("camera", "add_trauma", 0.15)

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and global_position.distance_to(player.global_position) <= blast_radius:
		player.take_damage(damage, global_position)   # roll i-frames still dodge it

	await sprite.animation_finished
	queue_free()
