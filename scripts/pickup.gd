extends Node2D
# Item koleksi: packet (Sync Packet), heart (Heartbeat Token), ack (Ack Signal), turbo (Bandwidth Boost)
# Jenis item ditentukan oleh properti "kind" (sudah diset di scene PickupPacket/Heart/Ack/Turbo).

@export_enum("packet", "heart", "ack", "turbo") var kind: String = "packet"
var t: float = 0.0

@onready var sprite: Sprite2D = $Sprite

const GLOW := {
	"packet": Color(0.2, 1.0, 0.5),
	"heart": Color(1.0, 0.3, 0.3),
	"ack": Color(1.0, 0.85, 0.2),
	"turbo": Color(1.0, 0.6, 0.2),
}


func _ready() -> void:
	add_to_group("pickup")
	t = randf() * 6.0


func _process(delta: float) -> void:
	t += delta
	sprite.position.y = sin(t * 3.0) * 4.0
	queue_redraw()


func _draw() -> void:
	var c: Color = GLOW.get(kind, Color.WHITE)
	var a: float = 0.14 + 0.06 * sin(t * 4.0)
	draw_circle(Vector2.ZERO, 20.0, Color(c.r, c.g, c.b, a))
