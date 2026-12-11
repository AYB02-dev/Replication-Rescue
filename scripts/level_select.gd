extends Control
# Level Select. Kartu level (teks, warna, tombol) adalah node di LevelSelect.tscn.

@onready var cards: Array = [$Center/Content/Cards/Card1, $Center/Content/Cards/Card2, $Center/Content/Cards/Card3]
@onready var btn_back: Button = $Center/Content/BackRow/BtnBack


func _ready() -> void:
	Global.play_music("menu")
	for i in cards.size():
		var n: int = i + 1
		var unlocked: bool = Global.BUKA_SEMUA_LEVEL or n <= Global.max_unlocked
		var b: Button = cards[i].get_node("Info/BtnPlay")
		b.disabled = not unlocked
		b.text = "MAIN" if unlocked else "TERKUNCI"
		b.pressed.connect(func(): Global.new_game(n))
	btn_back.pressed.connect(func(): Global.goto("res://scenes/MainMenu.tscn"))
	Global.wire_click_sounds(self)
