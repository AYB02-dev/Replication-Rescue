@tool
extends StaticBody2D
# Blok tanah / dinding / platform. Ubah "size" di Inspector untuk memperbesar atau
# memperkecil; tekstur dan collision menyesuaikan otomatis (juga di editor).
# one_way = true: platform yang bisa ditembus dari bawah.

@export var size: Vector2 = Vector2(128, 64):
	set(v):
		size = v
		if is_node_ready():
			_apply()
@export var one_way: bool = false:
	set(v):
		one_way = v
		if is_node_ready():
			_apply()

@onready var shape_node: CollisionShape2D = $CollisionShape2D
@onready var top: Sprite2D = $Top
@onready var fill: Sprite2D = $Fill


func _ready() -> void:
	_apply()


func _apply() -> void:
	var rs := shape_node.shape as RectangleShape2D
	if rs != null:
		rs.size = size
	shape_node.position = size * 0.5
	shape_node.one_way_collision = one_way
	var top_h: float = size.y if one_way else minf(32.0, size.y)
	top.region_rect = Rect2(0, 0, size.x, top_h)
	fill.visible = (not one_way) and size.y > 32.0
	fill.position = Vector2(0, 32)
	fill.region_rect = Rect2(0, 0, size.x, maxf(size.y - 32.0, 0.0))
