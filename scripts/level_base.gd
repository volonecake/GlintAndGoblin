extends Node2D

@export var level_title := ""                      ## shown in the banner, e.g. "The Shallows"
@export var level_rect := Rect2i(0, 0, 1280, 768)  ## fallback if the Floor layer is empty

@onready var player: Player = $Entities/Player
@onready var camera: GameCamera = $Entities/Player/GameCamera
@onready var wave_manager: WaveManager = $WaveManager
@onready var door: Door = $Door
@onready var pause_menu = $PauseMenu
@onready var game_over = $GameOver
@onready var hearts: HeartsDisplay = $HUD/Hearts
@onready var wave_label: Label = $HUD/Labels/WaveLabel
@onready var enemies_label: Label = $HUD/Labels/EnemiesLabel
@onready var banner: Label = $HUD/Banner
@onready var fade: ColorRect = $HUD/Fade

var leaving := false

func _ready() -> void:
	_setup_bounds()

	# Player's _ready runs before this one, so this overrides its full-health default
	if RunState.health > 0:
		player.health = RunState.health
	player.health_changed.connect(hearts.set_health)
	player.died.connect(_on_player_died)
	hearts.set_health(player.health, player.max_health)

	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.enemies_changed.connect(
		func(n: int): enemies_label.text = "Enemies: %d" % n)
	wave_manager.all_waves_cleared.connect(_on_all_waves_cleared)
	door.entered.connect(_on_door_entered)

	banner.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 1.0
	create_tween().tween_property(fade, "modulate:a", 0.0, 0.4)

	wave_manager.start()

func _setup_bounds() -> void:
	var rect := level_rect
	var floor_layer := get_node_or_null("Floor") as TileMapLayer
	if floor_layer:
		var used := floor_layer.get_used_rect()
		if used.size != Vector2i.ZERO:
			var tile := Vector2i(floor_layer.tile_set.tile_size)
			rect = Rect2i(used.position * tile, used.size * tile)
	camera.set_limits(rect)

func _on_wave_started(wave: int) -> void:
	var total: int = wave_manager.fixed_waves.size()
	wave_label.text = "Wave %d/%d" % [wave, total]
	banner.text = ("%s\n" % level_title if wave == 1 and level_title != "" else "") + "WAVE %d" % wave
	banner.modulate.a = 1.0
	create_tween().tween_property(banner, "modulate:a", 0.0, 1.5).set_delay(1.0)

func _on_all_waves_cleared() -> void:
	wave_label.text = "Level clear!"
	banner.text = "LEVEL CLEAR\nHead for the door"
	banner.modulate.a = 1.0
	create_tween().tween_property(banner, "modulate:a", 0.0, 1.5).set_delay(2.0)
	door.open()

func _on_door_entered() -> void:
	if leaving:
		return
	leaving = true
	pause_menu.can_pause = false
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.35)
	await tw.finished
	RunState.finish_level(player)

func _on_player_died() -> void:
	wave_manager.stop()
	pause_menu.can_pause = false
	await get_tree().create_timer(0.8).timeout
	game_over.show_custom(
		"Defeated on level %d" % (RunState.level + 1),
		"Parasites collected: %d" % RunState.parasites.size())
