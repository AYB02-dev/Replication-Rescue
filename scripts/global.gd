extends Node
# Autoload "Global": state permainan, audio, kontrol input, dan helper UI.

# ====== EDIT DI SINI ======
# (Nama, NIM, prodi, dan foto untuk halaman About diedit langsung di scenes/About.tscn)
# true = semua level bisa dipilih langsung di Level Select (mudah untuk penilaian)
const BUKA_SEMUA_LEVEL: bool = true
# =========================================================

const SFX_NAMES: Array = [
	"jump", "dash", "attack", "hurt", "enemy_die", "packet", "heart", "ack", "power",
	"buy", "error", "success", "win", "lose", "click", "alarm", "terminal_ok", "store", "shield"
]

var level: int = 1
var score: int = 0
var ack: int = 0
var level_start_score: int = 0
var level_start_ack: int = 0
var max_unlocked: int = 1
var last_result: String = ""   # "lose" | "level_clear" | "win"
var lose_reason: String = ""

var sfx_streams: Dictionary = {}
var sfx_players: Array = []
var music_player: AudioStreamPlayer
var current_music: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	for n in SFX_NAMES:
		var p: String = "res://assets/audio/sfx_%s.wav" % n
		if ResourceLoader.exists(p):
			sfx_streams[n] = load(p)
	for i in 8:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		sfx_players.append(pl)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -9.0
	add_child(music_player)


# ------------------------------------------------------------ input
func _add_key_action(aname: String, keys: Array) -> void:
	if not InputMap.has_action(aname):
		InputMap.add_action(aname)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(aname, ev)


func _setup_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("jump", [KEY_W, KEY_UP, KEY_SPACE])
	_add_key_action("dash", [KEY_SHIFT])
	_add_key_action("attack", [KEY_J, KEY_X, KEY_Z])
	_add_key_action("interact", [KEY_E, KEY_F])
	_add_key_action("buy_bw", [KEY_1, KEY_KP_1])
	_add_key_action("buy_shield", [KEY_2, KEY_KP_2])
	# mouse: klik kiri = serang
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)


# ------------------------------------------------------------ audio
func sfx(sname: String, vol_db: float = 0.0) -> void:
	if not sfx_streams.has(sname):
		return
	for pl in sfx_players:
		if not pl.playing:
			pl.stream = sfx_streams[sname]
			pl.volume_db = vol_db
			pl.play()
			return
	var p0: AudioStreamPlayer = sfx_players[0]
	p0.stream = sfx_streams[sname]
	p0.volume_db = vol_db
	p0.play()


func play_music(mname: String) -> void:
	if current_music == mname and music_player.playing:
		return
	var path: String = "res://assets/audio/music_%s.wav" % mname
	if not ResourceLoader.exists(path):
		return
	var st = load(path)
	if st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	music_player.stream = st
	music_player.play()
	current_music = mname


# ------------------------------------------------------------ alur game
func new_game(n: int = 1) -> void:
	score = 0
	ack = 0
	begin_level(n)


func begin_level(n: int) -> void:
	level = n
	level_start_score = score
	level_start_ack = ack
	goto("res://scenes/Game.tscn")


func retry_level() -> void:
	score = level_start_score
	ack = level_start_ack
	goto("res://scenes/Game.tscn")


func goto(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)


func exit_game() -> void:
	if OS.has_feature("web"):
		# Browser tidak bisa menutup tab lewat game -> kembali ke menu utama
		goto("res://scenes/MainMenu.tscn")
	else:
		get_tree().quit()


# ------------------------------------------------------------ helper UI
func _sb(col: Color, radius: int = 10, border: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	if border:
		s.border_color = Color(1, 1, 1, 0.35)
		s.set_border_width_all(2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


# Pasang efek warna tombol ke Button yang sudah ada di scene
func style_button(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", _sb(col))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.2)))
	b.add_theme_stylebox_override("pressed", _sb(col.darkened(0.2)))
	b.add_theme_stylebox_override("focus", _sb(col.lightened(0.1)))


# Mainkan SFX klik untuk semua Button di bawah node ini
func wire_click_sounds(root: Node) -> void:
	for b in root.find_children("*", "Button", true, false):
		b.pressed.connect(func(): sfx("click"))


func make_button(text: String, size: Vector2 = Vector2(300, 56), col: Color = Color("2563eb")) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.add_theme_stylebox_override("normal", _sb(col))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.2)))
	b.add_theme_stylebox_override("pressed", _sb(col.darkened(0.2)))
	b.add_theme_stylebox_override("focus", _sb(col.lightened(0.1)))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.28, 0.31, 0.38)))
	b.pressed.connect(func(): sfx("click"))
	return b


func make_label(text: String, fsize: int = 20, col: Color = Color.WHITE, outline: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", maxi(2, fsize / 6))
	return l


func make_panel(size: Vector2, col: Color = Color(0.05, 0.08, 0.16, 0.92)) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	p.size = size
	p.add_theme_stylebox_override("panel", _sb(col, 14))
	return p


func make_bg(level_no: int = 1) -> Control:
	# Latar belakang untuk menu (gradasi + siluet server)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var far := TextureRect.new()
	far.texture = load("res://assets/img/bg_far_%d.png" % level_no)
	far.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	far.stretch_mode = TextureRect.STRETCH_SCALE
	far.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(far)
	var near := TextureRect.new()
	near.texture = load("res://assets/img/bg_near_%d.png" % level_no)
	near.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	near.stretch_mode = TextureRect.STRETCH_SCALE
	near.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	near.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(near)
	return root
