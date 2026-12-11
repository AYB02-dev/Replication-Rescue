@tool
extends Node2D
# Terminal / node server (Master, Slave, atau Slave 1 untuk failover).
# kind  : jenis terminal (menentukan perilaku saat tombol E ditekan)
# label_text : tulisan di atas terminal (berubah langsung di editor)

@export_enum("master", "slave", "failover") var kind: String = "slave"
@export var label_text: String = "SLAVE NODE":
	set(v):
		label_text = v
		if is_node_ready():
			$NameLabel.text = v

var done: bool = false

@onready var sprite: Sprite2D = $Sprite
@onready var name_label: Label = $NameLabel
@onready var prompt: Label = $PromptLabel


func _ready() -> void:
	name_label.text = label_text
	if not Engine.is_editor_hint():
		prompt.visible = false
		add_to_group("terminal")
