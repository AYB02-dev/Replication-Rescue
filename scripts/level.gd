extends Node2D
# Root scene level. Atur lebar level, jumlah Slave yang harus tersinkron,
# dan batas waktu (0 = tanpa batas waktu) lewat Inspector.
# Isi level: Ground, Platforms, Walls, Gates, Terminals, Pickups, Enemies, Player.

@export var level_width: float = 3000.0
@export var required_slaves: int = 1
@export var time_limit: float = 0.0

@onready var player = $Player


# Rentang x setiap potongan tanah (dipakai untuk menentukan posisi respawn aman)
func ground_segments() -> Array:
	var segs: Array = []
	for g in $Ground.get_children():
		segs.append(Vector2(g.position.x, g.position.x + g.size.x))
	return segs
