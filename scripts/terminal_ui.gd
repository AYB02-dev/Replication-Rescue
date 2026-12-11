extends CanvasLayer
# Jendela terminal tempat pemain mengetik query. Node ada di scenes/ui/TerminalUI.tscn.

@onready var title_lbl: Label = $Panel/TitleLabel
@onready var step_lbl: Label = $Panel/StepLabel
@onready var info_lbl: Label = $Panel/InfoLabel
@onready var target_lbl: Label = $Panel/TargetLabel
@onready var input: LineEdit = $Panel/QueryInput
@onready var msg_lbl: Label = $Panel/MessageLabel
@onready var btn_send: Button = $Panel/BtnSend
@onready var btn_close: Button = $Panel/BtnClose
