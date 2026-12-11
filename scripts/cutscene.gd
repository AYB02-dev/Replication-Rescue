extends CanvasLayer
# Cutscene / dialog pembuka level. Node ada di scenes/ui/Cutscene.tscn.

@onready var title_lbl: Label = $TitleLabel
@onready var name_lbl: Label = $DialogPanel/NameLabel
@onready var text_lbl: Label = $DialogPanel/TextLabel
@onready var portrait: TextureRect = $DialogPanel/Portrait
