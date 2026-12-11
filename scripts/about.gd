extends Control
# About: nama, NIM, program studi, dan foto pengembang.
# Teks dan foto diedit langsung di scene About.tscn:
#   Center/Content/CardRow/DeveloperCard/Info -> NameLabel, NimLabel, ProdiLabel, Photo

@onready var btn_back: Button = $Center/Content/BackRow/BtnBack


func _ready() -> void:
	Global.play_music("menu")
	btn_back.pressed.connect(func(): Global.sfx("click"))
	btn_back.pressed.connect(func(): Global.goto("res://scenes/MainMenu.tscn"))
