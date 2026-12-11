extends Control
# End Session: tampilan Menang / Kalah. Node ada di EndSession.tscn;
# script ini mengisi teks dan fungsi tombol sesuai hasil permainan.

const SUMMARY := {
	1: "Kamu melakukan replikasi satu arah: data di Master Node dicatat di binary log, lalu disalin ke Slave Node.",
	2: "Satu Master dapat mereplikasi data ke banyak Slave. Latensi jaringan membuat Slave bisa tertinggal (replication lag), jadi sinkronisasi harus cepat.",
	3: "Saat Master gagal, Slave dipromosikan menjadi Master baru (failover) agar sistem tetap berjalan dan data tetap konsisten.",
}

@onready var bg_far: TextureRect = $Background/BgFar
@onready var bg_near: TextureRect = $Background/BgNear
@onready var title_lbl: Label = $Center/Content/TitleLabel
@onready var body_lbl: Label = $Center/Content/BodyLabel
@onready var score_lbl: Label = $Center/Content/ScoreLabel
@onready var btn_primary: Button = $Center/Content/ButtonRow/BtnPrimary
@onready var btn_secondary: Button = $Center/Content/ButtonRow/BtnSecondary
@onready var btn_menu: Button = $Center/Content/MenuRow/BtnMenu


func _ready() -> void:
	var res: String = Global.last_result
	var lv: int = Global.level
	Global.play_music("menu")
	var bg_no: int = clampi(lv, 1, 3)
	bg_far.texture = load("res://assets/img/bg_far_%d.png" % bg_no)
	bg_near.texture = load("res://assets/img/bg_near_%d.png" % bg_no)

	var title_col: Color = Color.WHITE
	var body: String = ""
	if res == "lose":
		title_lbl.text = "SYNC GAGAL"
		title_col = Color("f87171")
		body = Global.lose_reason
		_setup_btn(btn_primary, "COBA LAGI", Color("16a34a"), func(): Global.retry_level())
		_setup_btn(btn_secondary, "EXIT", Color("dc2626"), func(): Global.exit_game())
	elif res == "win":
		title_lbl.text = "KAMU MENANG!"
		title_col = Color("fde047")
		body = "Semua Slave Node tersinkron dan sistem pulih. Kamu Kurir Data terbaik!\n" + SUMMARY[3]
		_setup_btn(btn_primary, "MULAI LAGI", Color("16a34a"), func(): Global.new_game(1))
		_setup_btn(btn_secondary, "EXIT", Color("dc2626"), func(): Global.exit_game())
	else:
		title_lbl.text = "LEVEL %d SELESAI!" % lv
		title_col = Color("4ade80")
		body = SUMMARY.get(lv, "")
		_setup_btn(btn_primary, "LANJUT", Color("16a34a"), func(): Global.begin_level(lv + 1))
		_setup_btn(btn_secondary, "COBA LAGI", Color("2563eb"), func(): Global.retry_level())
	title_lbl.add_theme_color_override("font_color", title_col)
	body_lbl.text = body
	score_lbl.text = "Data Integrity Score: %d     Ack Signal: %d" % [Global.score, Global.ack]
	btn_menu.pressed.connect(func(): Global.goto("res://scenes/MainMenu.tscn"))
	Global.wire_click_sounds(self)


func _setup_btn(b: Button, text: String, col: Color, cb: Callable) -> void:
	b.text = text
	Global.style_button(b, col)
	b.pressed.connect(cb)
