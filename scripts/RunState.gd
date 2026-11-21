extends Node

const LEVELS: Array[String] = [
	"res://scenes/levels/level_01.tscn",
	"res://scenes/levels/level_02.tscn",
	"res://scenes/levels/level_03.tscn",
	"res://scenes/levels/level_04.tscn",
	"res://scenes/levels/level_05.tscn",
]
const PICK_SCENE := "res://scenes/parasite_pick.tscn"
const VICTORY_SCENE := "res://scenes/victory.tscn"

const SHRIMP: Parasite = preload("res://parasites/shrimp.tres")
## Preloaded so they survive export (folder scanning breaks in exported builds)
const POOL: Array[Parasite] = [
	preload("res://parasites/hermit_crab.tres"),
	preload("res://parasites/leech.tres"),
	preload("res://parasites/twin_barnacle.tres"),
	preload("res://parasites/sea_slug.tres"),
	preload("res://parasites/anglerfish.tres"),
]

var level := 0
var health := -1
var parasites: Array[Parasite] = []

func start_run() -> void:
	level = 0
	health = -1
	parasites = [SHRIMP]
	get_tree().change_scene_to_file(LEVELS[0])

func finish_level(player: Player) -> void:
	health = mini(player.health + 2, player.max_health)   # +1 heart between levels
	level += 1
	if level >= LEVELS.size():
		get_tree().change_scene_to_file(VICTORY_SCENE)
	else:
		get_tree().change_scene_to_file(PICK_SCENE)

func pick_parasite(p: Parasite) -> void:
	parasites.append(p)
	# A bigger max health also heals by the bonus, so +1 heart feels like a gift
	health += p.bonus_max_health
	get_tree().change_scene_to_file(LEVELS[level])

func random_choices(count: int) -> Array[Parasite]:
	var options := POOL.duplicate()
	options.shuffle()
	var result: Array[Parasite] = []
	for i in mini(count, options.size()):
		result.append(options[i])
	return result
