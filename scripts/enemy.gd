extends Node2D
# Signal Lag: bola putih yang mengejar dan menabrak pemain.
# Kecepatan dan goyangan bisa diubah per musuh lewat Inspector (speed, wobble).

@export var speed: float = 90.0
@export var wobble: float = 0.0

var player = null
var home: Vector2 = Vector2.ZERO
var recover_t: float = 0.0
var t: float = 0.0
var tex_a: Texture2D
var tex_b: Texture2D

@onready var sprite: Sprite2D = $Sprite


func setup(p) -> void:
	player = p
	home = position


func _ready() -> void:
	add_to_group("enemy")
	t = randf() * 6.0
	tex_a = load("res://assets/img/enemy_lag1.png")
	tex_b = load("res://assets/img/enemy_lag2.png")


func bounce() -> void:
	recover_t = 0.9


func _physics_process(delta: float) -> void:
	t += delta
	if player == null or not is_instance_valid(player):
		return
	sprite.texture = tex_a if int(t * 6.0) % 2 == 0 else tex_b
	if recover_t > 0.0:
		recover_t -= delta
		var away: Vector2 = (position - player.position).normalized()
		position += away * speed * 0.7 * delta
	else:
		var to_p: Vector2 = player.position - position
		var d: float = to_p.length()
		if d < 420.0 and not player.dead:
			position += (to_p / maxf(d, 1.0)) * speed * delta
			position.y += sin(t * 7.0) * wobble * delta
		else:
			var target: Vector2 = home + Vector2(cos(t * 1.1) * 40.0, sin(t * 1.7) * 16.0)
			position = position.move_toward(target, 60.0 * delta)
	position.y = minf(position.y, 515.0)
