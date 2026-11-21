class_name Door
extends Area2D

signal entered

@export var blocker_shape: CollisionShape2D   ## optional: a StaticBody2D shape that walls the door off until it opens

var is_open := false

func _ready() -> void:
	body_entered.connect(_on_body)
	monitoring = false

func open() -> void:
	is_open = true
	set_deferred("monitoring", true)
	if blocker_shape:
		blocker_shape.set_deferred("disabled", true)
	modulate = Color(1.5, 1.5, 1.5)   # placeholder: swap for an open-door sprite

func _on_body(body: Node) -> void:
	if is_open and body.is_in_group("player"):
		entered.emit()
