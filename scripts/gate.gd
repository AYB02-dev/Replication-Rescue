extends StaticBody2D
# Firewall penghalang. start_active = false: gerbang baru muncul saat dipanggil set_active(true)
# (dipakai Gate2 di Level 3, muncul ketika Master Node down).

@export var start_active: bool = true

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("gate")
	if not start_active:
		set_active(false)


func set_active(on: bool) -> void:
	visible = on
	shape_node.set_deferred("disabled", not on)
