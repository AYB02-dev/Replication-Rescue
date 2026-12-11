extends Control
# Start Screen / Game Menu
# Semua node (tombol, label, sprite, background) ada di scene MainMenu.tscn,
# jadi bisa diedit langsung lewat panel Scene dan Inspector.

@onready var courier: Sprite2D = $Courier
@onready var signal_lag: Sprite2D = $SignalLag
@onready var btn_start: Button = $Center/Menu/BtnStart
@onready var btn_level: Button = $Center/Menu/BtnLevel
@onready var btn_about: Button = $Center/Menu/BtnAbout
@onready var btn_exit: Button = $Center/Menu/BtnExit
@onready var info_lbl: Label = $Center/Menu/InfoLabel


func _ready() -> void:
	Global.play_music("menu")
	for b in [btn_start, btn_level, btn_about, btn_exit]:
		b.pressed.connect(func(): Global.sfx("click"))
	btn_start.pressed.connect(func(): Global.new_game(1))
	btn_level.pressed.connect(func(): Global.goto("res://scenes/LevelSelect.tscn"))
	btn_about.pressed.connect(func(): Global.goto("res://scenes/About.tscn"))
	btn_exit.pressed.connect(_on_exit)
	_bob(courier, 8.0, 1.2)
	_bob(signal_lag, 16.0, 1.6)


func _bob(n: Node2D, amp: float, dur: float) -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(n, "position:y", n.position.y - amp, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "position:y", n.position.y + amp, dur).set_trans(Tween.TRANS_SINE)


func _on_exit() -> void:
	if OS.has_feature("web"):
		info_lbl.text = "Versi web: silakan tutup tab browser untuk keluar."
	else:
		get_tree().quit()
