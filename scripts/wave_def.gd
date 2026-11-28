class_name WaveDef
extends Resource

@export var groups: Array[SpawnGroup] = []

func build_queue() -> Array[WaveEnemy]:
	var queue: Array[WaveEnemy] = []
	for g in groups:
		for i in g.count:
			queue.append(g.enemy)
	queue.shuffle()
	return queue
