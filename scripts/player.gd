extends CharacterBody2D
# Kurir Paket Data: gerak, lompat, dash (Bandwidth), serang, dan atribut pemain.

signal died
signal attacked

const GRAVITY: float = 1500.0
const SPEED: float = 240.0
const JUMP_VEL: float = -560.0
const DASH_SPEED: float = 640.0
const DASH_TIME: float = 0.18
const DASH_COST: float = 25.0
const MAX_BW: float = 100.0

var max_health: int = 4          # Sync Health (4 bar)
var health: int = 4
var bandwidth: float = 100.0     # Bandwidth (energi)
var facing: int = 1
var dash_t: float = 0.0
var dash_dir: int = 1
var attack_t: float = 0.0
var attack_cd: float = 0.0
var invuln_t: float = 0.0
var stun_t: float = 0.0
var shield_t: float = 0.0
var turbo_t: float = 0.0
var bw_delay: float = 0.0
var coyote_t: float = 0.0
var jump_buffer: float = 0.0
var anim_t: float = 0.0
var carrying: bool = false
var control_enabled: bool = true
var dead: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var cube: Sprite2D = $PacketCube
@onready var cam: Camera2D = $Camera2D
var texs: Dictionary = {}


func _ready() -> void:
	add_to_group("player")
	for n in ["idle", "run1", "run2", "jump", "attack"]:
		texs[n] = load("res://assets/img/player_%s.png" % n)
	cube.visible = false
	cam.make_current()


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
		velocity.x = 0.0
		move_and_slide()
		sprite.modulate = Color(1, 0.4, 0.4, 0.7)
		return

	invuln_t = maxf(0.0, invuln_t - delta)
	attack_t = maxf(0.0, attack_t - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	dash_t = maxf(0.0, dash_t - delta)
	stun_t = maxf(0.0, stun_t - delta)
	shield_t = maxf(0.0, shield_t - delta)
	turbo_t = maxf(0.0, turbo_t - delta)
	jump_buffer -= delta

	if is_on_floor():
		coyote_t = 0.1
	else:
		coyote_t -= delta

	var can_act: bool = control_enabled and stun_t <= 0.0
	var dir: float = 0.0
	if can_act:
		dir = Input.get_axis("move_left", "move_right")
	if dir > 0.1:
		facing = 1
	elif dir < -0.1:
		facing = -1
	var spd: float = SPEED * (1.5 if turbo_t > 0.0 else 1.0)

	# lompat
	if can_act and Input.is_action_just_pressed("jump"):
		jump_buffer = 0.12
	if jump_buffer > 0.0 and coyote_t > 0.0 and can_act:
		velocity.y = JUMP_VEL
		jump_buffer = 0.0
		coyote_t = 0.0
		Global.sfx("jump", -4.0)
	if Input.is_action_just_released("jump") and velocity.y < -200.0:
		velocity.y *= 0.55

	# dash (pakai Bandwidth)
	if can_act and Input.is_action_just_pressed("dash") and dash_t <= 0.0 and bandwidth >= DASH_COST:
		dash_t = DASH_TIME
		bandwidth -= DASH_COST
		bw_delay = 0.9
		dash_dir = facing
		Global.sfx("dash", -3.0)

	# serang
	if can_act and Input.is_action_just_pressed("attack") and attack_cd <= 0.0:
		attack_t = 0.18
		attack_cd = 0.35
		Global.sfx("attack", -2.0)
		attacked.emit()

	if dash_t > 0.0:
		velocity.x = float(dash_dir) * DASH_SPEED
		velocity.y = 0.0
	else:
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
		if stun_t > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		else:
			velocity.x = dir * spd

	move_and_slide()

	# regenerasi bandwidth
	if bw_delay > 0.0:
		bw_delay -= delta
	else:
		bandwidth = minf(MAX_BW, bandwidth + 14.0 * delta)

	_update_visual(delta)


func _update_visual(delta: float) -> void:
	var tx: String = "idle"
	if attack_t > 0.0:
		tx = "attack"
	elif not is_on_floor():
		tx = "jump"
	elif absf(velocity.x) > 20.0:
		anim_t += delta
		tx = "run1" if int(anim_t * 10.0) % 2 == 0 else "run2"
	sprite.texture = texs[tx]
	sprite.flip_h = facing < 0
	var col := Color(1, 1, 1, 1)
	if turbo_t > 0.0:
		col = Color(1.0, 0.92, 0.55, 1.0)
	if invuln_t > 0.0 and int(invuln_t * 18.0) % 2 == 0:
		col.a = 0.35
	sprite.modulate = col
	cube.visible = carrying
	if carrying:
		cube.position.y = -42.0 + sin(Time.get_ticks_msec() * 0.006) * 3.0
	queue_redraw()


func _draw() -> void:
	if shield_t > 0.0:
		var a: float = 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.01)
		draw_circle(Vector2.ZERO, 34.0, Color(0.3, 0.8, 1.0, 0.15))
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(0.4, 0.9, 1.0, a), 3.0)
	if attack_t > 0.0:
		var a0: float = -0.9 if facing > 0 else PI - 0.9
		var a1: float = 0.9 if facing > 0 else PI + 0.9
		draw_arc(Vector2.ZERO, 44.0, a0, a1, 18, Color(1, 1, 1, 0.9), 6.0)
		draw_arc(Vector2.ZERO, 36.0, a0, a1, 18, Color(0.4, 0.9, 1.0, 0.7), 4.0)


func attack_rect() -> Rect2:
	var x: float = position.x + 4.0
	if facing < 0:
		x = position.x - 4.0 - 72.0
	return Rect2(x, position.y - 34.0, 72.0, 68.0)


# 0 = tidak kena (kebal), 1 = kena damage, 2 = diblok shield
func hurt(from_x: float) -> int:
	if dead or invuln_t > 0.0:
		return 0
	if shield_t > 0.0:
		invuln_t = 0.5
		Global.sfx("shield")
		return 2
	health -= 1
	invuln_t = 1.3
	stun_t = 0.25
	var kdir: float = 1.0 if position.x >= from_x else -1.0
	velocity = Vector2(kdir * 260.0, -260.0)
	Global.sfx("hurt")
	if health <= 0:
		health = 0
		dead = true
		velocity = Vector2(0, -320)
		died.emit()
	return 1


func fall_reset(safe: Vector2) -> void:
	health -= 1
	Global.sfx("hurt")
	if health <= 0:
		health = 0
		dead = true
		died.emit()
		return
	position = safe
	velocity = Vector2.ZERO
	invuln_t = 1.5
	cam.reset_smoothing()
