extends CanvasLayer
# HUD: Sync Health, Bandwidth, Data Integrity Score, Ack Signal, timer, misi, pesan.
# Semua elemen adalah node di scenes/ui/HUD.tscn; game.gd hanya mengisi nilainya.

@onready var hp_blocks: Array = [$StatsPanel/Hp1, $StatsPanel/Hp2, $StatsPanel/Hp3, $StatsPanel/Hp4]
@onready var bw_fill: ColorRect = $StatsPanel/BandwidthFill
@onready var score_lbl: Label = $StatsPanel/ScoreLabel
@onready var ack_lbl: Label = $AckLabel
@onready var timer_lbl: Label = $TimerLabel
@onready var status_lbl: Label = $StatusLabel
@onready var obj_lbl: Label = $ObjectiveLabel
@onready var msg_lbl: Label = $MessageLabel
@onready var flash_rect: ColorRect = $FlashRect


func _ready() -> void:
	# teks contoh di editor dikosongkan saat game berjalan
	timer_lbl.text = ""
	msg_lbl.text = ""
	flash_rect.color = Color(1, 0, 0, 0)
