class_name Parasite
extends Resource

@export var display_name := "Parasite"
@export_multiline var description := ""
@export var icon: Texture2D

@export_group("Modifiers")
@export var fire_rate_mult := 1.0
@export var fireball_speed_mult := 1.0
@export var move_speed_mult := 1.0
@export var roll_cooldown_mult := 1.0
@export var bonus_max_health := 0        # in half hearts, so 2 = one heart
@export var extra_fireballs := 0         # adds fireballs to each shot, spaced out
@export var fireball_damage_bonus := 0
