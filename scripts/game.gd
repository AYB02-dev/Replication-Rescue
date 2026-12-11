extends Node2D
# Game Session (Level 1-3).
# Tampilan: Game.tscn (background, World, HUD, TerminalUI, PauseMenu, Cutscene).
# Layout level: scenes/levels/Level1-3.tscn (tanah, platform, item, musuh, terminal, pemain).
# Script ini menjalankan aturan permainan.

const GY: float = 540.0   # permukaan tanah

const COST_BW: int = 5       # 5 Ack -> +50 Bandwidth
const COST_SHIELD: int = 8   # 8 Ack -> Shield 10 detik

const PICKUP_SCENES := {
	"packet": "res://scenes/entities/PickupPacket.tscn",
	"heart": "res://scenes/entities/PickupHeart.tscn",
	"ack": "res://scenes/entities/PickupAck.tscn",
	"turbo": "res://scenes/entities/PickupTurbo.tscn",
}

var lv: int = 1
var cfg: Dictionary = {}
var level: Node2D
var player
var cam: Camera2D
var tex_cache: Dictionary = {}

var enemies: Array = []
var pickups: Array = []
var terminals: Array = []
var ground_segs: Array = []
var gate1 = null
var gate2 = null
var fail_x: float = 0.0
var master_term = null
var failover_term = null

var ui_mode: String = "cutscene"   # cutscene | none | terminal | pause | done
var data_carried: bool = false
var master_done: bool = false
var master_failed: bool = false
var promoted: bool = false
var slaves_stored: int = 0
var time_left: float = 0.0
var has_timer: bool = false
var finished: bool = false
var msg_t: float = 0.0
var safe_pos: Vector2 = Vector2(110, GY - 30.0)
var near_term = null
var has_near: bool = false

# node scene utama
@onready var world: Node2D = $World
@onready var hud = $HUD
@onready var cutscene = $Cutscene
@onready var tui = $TerminalUI
@onready var pause_layer = $PauseMenu

# HUD (diisi dari scene HUD)
var hp_blocks: Array = []
var bw_fill: ColorRect
var score_lbl: Label
var ack_lbl: Label
var timer_lbl: Label
var obj_lbl: Label
var msg_lbl: Label
var status_lbl: Label
var flash_rect: ColorRect

# cutscene (diisi dari scene Cutscene)
var cs_layer: CanvasLayer
var cs_name: Label
var cs_text: Label
var cs_portrait: TextureRect
var cs_title: Label
var cs_pages: Array = []
var cs_idx: int = 0
var cs_tween: Tween = null

# terminal UI (diisi dari scene TerminalUI)
var t_title: Label
var t_info: Label
var t_step: Label
var t_target: Label
var t_input: LineEdit
var t_msg: Label
var q_list: Array = []
var q_idx: int = 0
var cur_term = null

# ====================================================================
# Util
# ====================================================================
func T(n: String) -> Texture2D:
	if not tex_cache.has(n):
		tex_cache[n] = load("res://assets/img/%s.png" % n)
	return tex_cache[n]


func _norm(s: String) -> String:
	var t: String = s.strip_edges().to_upper()
	t = t.replace("\"", "'")
	t = t.replace("\t", " ")
	while t.contains("  "):
		t = t.replace("  ", " ")
	if t.ends_with(";"):
		t = t.substr(0, t.length() - 1)
	return t.strip_edges()


func show_msg(text: String, dur: float = 3.5, col: Color = Color.WHITE) -> void:
	msg_lbl.text = text
	msg_lbl.add_theme_color_override("font_color", col)
	msg_t = dur


func popup_text(pos: Vector2, text: String, col: Color) -> void:
	var l := Global.make_label(text, 18, col)
	l.position = pos - Vector2(30, 44)
	l.z_index = 20
	world.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func burst(pos: Vector2, col: Color, n: int = 8) -> void:
	for i in n:
		var r := ColorRect.new()
		r.size = Vector2(6, 6)
		r.color = col
		r.position = pos
		r.z_index = 15
		world.add_child(r)
		var ang: float = randf() * TAU
		var target: Vector2 = pos + Vector2(cos(ang), sin(ang)) * randf_range(20.0, 54.0)
		var tw := create_tween()
		tw.tween_property(r, "position", target, 0.35)
		tw.parallel().tween_property(r, "modulate:a", 0.0, 0.35)
		tw.tween_callback(r.queue_free)


func shake(amount: float) -> void:
	var tw := create_tween()
	for i in 7:
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)), 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


func flash(col: Color) -> void:
	flash_rect.color = Color(col.r, col.g, col.b, 0.45)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.4)



# ====================================================================
# Teks level (judul, dialog pembuka, query terminal)
# Angka layout (tanah, item, musuh, waktu) ada di scenes/levels/LevelN.tscn
# ====================================================================
func _level_cfg(n: int) -> Dictionary:
	if n == 1:
		return {
			"title": "LEVEL 1 - SINGLE SLAVE SYNC",
			"master_queries": [
				{"text": "GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';", "accept": ["GRANT REPLICATION SLAVE ON *.* TO 'repl'@'%';"], "desc": "Master Node butuh user khusus replikasi. Beri hak REPLICATION SLAVE agar Slave boleh menarik binary log dari Master."},
				{"text": "SHOW MASTER STATUS;", "accept": ["SHOW MASTER STATUS;", "SHOW BINARY LOG STATUS;"], "desc": "Lihat nama file binary log dan posisi terbaru di Master. Slave memakai informasi ini sebagai titik awal replikasi."},
			],
			"intro": [
				["KURIR", "Halo, Kurir Paket Data! Di jaringan basis data ini, Master Node menyimpan data utama, tetapi belum ada salinannya di Slave Node."],
				["SISTEM", "Tugasmu: lakukan REPLIKASI di Master Node (ketik query replikasi di terminal), lalu BAWA data replika itu ke Slave Node di ruangan lain."],
				["LAG", "Awas! Signal Lag (bola putih) akan menabrakmu dan mengurangi Sync Health. Hindari, atau pukul dengan tombol serang."],
				["SISTEM", "Kumpulkan Sync Packet (skor), Heartbeat Token (pulihkan nyawa), dan Ack Signal (mata uang). Tukar Ack dengan tombol 1 / 2."],
				["SISTEM", "Kontrol: A/D atau panah = gerak | W/Spasi = lompat | Shift = dash | J atau klik kiri = serang | E = interaksi."],
			],
		}
	if n == 2:
		return {
			"title": "LEVEL 2 - MULTI-NODE LATENCY",
			"master_queries": [
				{"text": "FLUSH TABLES WITH READ LOCK;", "accept": ["FLUSH TABLES WITH READ LOCK;"], "desc": "Kunci tabel sementara (read-only) agar snapshot data konsisten sebelum direplikasi ke banyak Slave."},
				{"text": "SHOW MASTER STATUS;", "accept": ["SHOW MASTER STATUS;", "SHOW BINARY LOG STATUS;"], "desc": "Catat file binary log dan posisinya. Semua Slave akan mulai membaca dari titik ini."},
				{"text": "UNLOCK TABLES;", "accept": ["UNLOCK TABLES;"], "desc": "Buka kunci tabel. Master bisa menerima penulisan lagi, sementara Slave menyalin data dari binary log."},
			],
			"intro": [
				["SISTEM", "Level 2: Multi-Node Latency. Satu Master kini harus mendistribusikan data ke BANYAK Slave Node (2 Slave)."],
				["KURIR", "Lokasinya lebih jauh dan jaringan lebih lambat. Replikasi harus selesai sebelum batas waktu latensi habis!"],
				["SISTEM", "Item baru: Bandwidth Boost (petir oranye) membuat larimu jauh lebih kencang selama beberapa detik."],
				["SISTEM", "Replikasi di Master, lalu simpan data di Slave 1 dan Slave 2 (tekan E di masing-masing). Waktu terus berjalan!"],
			],
		}
	return {
		"title": "LEVEL 3 - FAILOVER & RECOVERY",
		"master_queries": [
			{"text": "SHOW BINARY LOGS;", "accept": ["SHOW BINARY LOGS;", "SHOW MASTER LOGS;"], "desc": "Tampilkan daftar binary log di Master. Binary log adalah catatan perubahan data yang dikirim ke Slave."},
			{"text": "SHOW MASTER STATUS;", "accept": ["SHOW MASTER STATUS;", "SHOW BINARY LOG STATUS;"], "desc": "Cek file dan posisi binary log terbaru sebagai titik awal replikasi ke Slave."},
		],
		"failover_queries": [
			{"text": "STOP SLAVE;", "accept": ["STOP SLAVE;", "STOP REPLICA;"], "desc": "MASTER DOWN! Hentikan proses replikasi di Slave 1 (thread I/O dan SQL) agar bisa dipromosikan."},
			{"text": "RESET SLAVE ALL;", "accept": ["RESET SLAVE ALL;", "RESET REPLICA ALL;"], "desc": "Hapus konfigurasi Master lama di Slave 1. Sekarang Slave 1 berdiri sendiri sebagai Master baru; node lain akan diarahkan padanya."},
		],
		"intro": [
			["SISTEM", "Level 3: Failover & Recovery. Perjalanan terpanjang dan Signal Lag paling cepat."],
			["KURIR", "Tenang. Replikasi dulu seperti biasa, lalu bawa data ke Slave Node tujuan."],
			["SISTEM", "PERINGATAN: di tengah perjalanan Master Node bisa GAGAL (down). Kamu harus mempromosikan Slave 1 menjadi Master baru lewat terminalnya."],
			["SISTEM", "Setelah Slave dipromosikan, firewall terbuka dan kamu bisa menyelesaikan pengiriman data. Semoga berhasil!"],
		],
	}


# ====================================================================
# Siklus hidup
# ====================================================================
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	lv = Global.level
	cfg = _level_cfg(lv)
	Global.play_music("tense" if lv == 3 else "game")
	_setup_background()
	_load_level()
	_bind_ui()
	has_timer = level.time_limit > 0.0
	if has_timer:
		time_left = level.time_limit
	get_tree().paused = true
	ui_mode = "cutscene"
	_start_cutscene()


func _setup_background() -> void:
	$Background/FarLayer/FarSprite.texture = T("bg_far_%d" % lv)
	$Background/NearLayer/NearSprite.texture = T("bg_near_%d" % lv)


func _load_level() -> void:
	var packed: PackedScene = load("res://scenes/levels/Level%d.tscn" % lv)
	level = packed.instantiate()
	world.add_child(level)
	player = level.player
	cam = player.cam
	cam.limit_left = 0
	cam.limit_right = int(level.level_width)
	cam.limit_top = 0
	cam.limit_bottom = 648
	cam.reset_smoothing()
	player.died.connect(_on_player_died)
	ground_segs = level.ground_segments()
	gate1 = level.get_node("Gates/Gate1")
	gate2 = level.get_node_or_null("Gates/Gate2")
	var ft = level.get_node_or_null("FailTrigger")
	if ft != null:
		fail_x = ft.position.x
	terminals = get_tree().get_nodes_in_group("terminal")
	for t in terminals:
		if t.kind == "master":
			master_term = t
		elif t.kind == "failover":
			failover_term = t
	enemies = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		e.setup(player)
	pickups = get_tree().get_nodes_in_group("pickup")


func _bind_ui() -> void:
	hp_blocks = hud.hp_blocks
	bw_fill = hud.bw_fill
	score_lbl = hud.score_lbl
	ack_lbl = hud.ack_lbl
	timer_lbl = hud.timer_lbl
	obj_lbl = hud.obj_lbl
	msg_lbl = hud.msg_lbl
	status_lbl = hud.status_lbl
	flash_rect = hud.flash_rect

	cs_layer = cutscene
	cs_title = cutscene.title_lbl
	cs_name = cutscene.name_lbl
	cs_text = cutscene.text_lbl
	cs_portrait = cutscene.portrait
	cs_title.text = cfg["title"]

	t_title = tui.title_lbl
	t_step = tui.step_lbl
	t_info = tui.info_lbl
	t_target = tui.target_lbl
	t_input = tui.input
	t_msg = tui.msg_lbl
	t_input.text_submitted.connect(_on_query_submitted)
	tui.btn_send.pressed.connect(func(): _on_query_submitted(t_input.text))
	tui.btn_close.pressed.connect(_close_terminal)
	tui.visible = false

	pause_layer.visible = false
	pause_layer.btn_resume.pressed.connect(func(): _set_pause(false))
	pause_layer.btn_retry.pressed.connect(func(): Global.retry_level())
	pause_layer.btn_menu.pressed.connect(func(): Global.goto("res://scenes/MainMenu.tscn"))
	Global.wire_click_sounds(tui)
	Global.wire_click_sounds(pause_layer)


func _spawn_pickup(kind: String, pos: Vector2) -> void:
	var pk = load(PICKUP_SCENES[kind]).instantiate()
	pk.position = pos
	level.get_node("Pickups").add_child(pk)
	pickups.append(pk)



# ====================================================================
# HUD
# ====================================================================
func _objective() -> String:
	if not master_done:
		return "MISI: Ke Master Node (kiri) > tekan E > ketik query replikasi"
	if lv == 3 and master_failed and not promoted:
		return "ALARM! Master DOWN > ke SLAVE NODE 1 > tekan E > promosikan jadi Master baru"
	if lv == 2:
		return "MISI: Bawa data ke Slave Node (%d/2 tersinkron)" % slaves_stored
	return "MISI: Bawa data replika ke Slave Node tujuan (tekan E)"


func _update_hud() -> void:
	var h: int = player.health
	for i in 4:
		hp_blocks[i].color = Color("ef4444") if i < h else Color(0.25, 0.1, 0.1)
	bw_fill.size.x = 300.0 * player.bandwidth / 100.0
	score_lbl.text = "DATA INTEGRITY SCORE: %d" % Global.score
	ack_lbl.text = "ACK SIGNAL: %d" % Global.ack
	if has_timer:
		var tl: int = int(maxf(time_left, 0.0))
		timer_lbl.text = "LATENSI: %d dtk" % tl
		timer_lbl.add_theme_color_override("font_color", Color("f87171") if tl < 30 else Color("fde68a"))
	obj_lbl.text = _objective()
	var s: String = ""
	if data_carried:
		s += "DATA REPLIKA: DIBAWA\n"
	if player.shield_t > 0.0:
		s += "SHIELD: %d dtk\n" % int(ceilf(player.shield_t))
	if player.turbo_t > 0.0:
		s += "TURBO: %d dtk\n" % int(ceilf(player.turbo_t))
	status_lbl.text = s


func _process(delta: float) -> void:
	if msg_t > 0.0:
		msg_t -= delta
		if msg_t <= 0.0:
			msg_lbl.text = ""
	_update_hud()



# ====================================================================
# Cutscene
# ====================================================================
func _start_cutscene() -> void:
	cs_pages = cfg["intro"]
	cs_idx = 0
	cs_layer.visible = true
	_show_page()


func _show_page() -> void:
	var pg: Array = cs_pages[cs_idx]
	var who: String = pg[0]
	var names := {"KURIR": "KURIR DATA", "SISTEM": "SISTEM JARINGAN", "LAG": "PERINGATAN"}
	var portraits := {"KURIR": "player_idle", "SISTEM": "master_node", "LAG": "enemy_lag1"}
	cs_name.text = names[who]
	cs_portrait.texture = T(portraits[who])
	cs_text.text = pg[1]
	cs_text.visible_ratio = 0.0
	if cs_tween != null:
		cs_tween.kill()
	cs_tween = create_tween()
	cs_tween.tween_property(cs_text, "visible_ratio", 1.0, minf(2.0, float(cs_text.text.length()) * 0.015))


func _next_page() -> void:
	Global.sfx("click")
	cs_idx += 1
	if cs_idx >= cs_pages.size():
		_end_cutscene()
	else:
		_show_page()


func _end_cutscene() -> void:
	cs_layer.visible = false
	ui_mode = "none"
	get_tree().paused = false
	show_msg("Mulai! Ke Master Node di sebelah kiri lalu tekan E.", 5.0, Color("fde68a"))



# ====================================================================
# Terminal (ketik query)
# ====================================================================
func _open_terminal(t) -> void:
	cur_term = t
	var kind: String = t.kind
	if kind == "master":
		q_list = cfg["master_queries"]
		t_title.text = "TERMINAL MASTER NODE"
	else:
		q_list = cfg["failover_queries"]
		t_title.text = "TERMINAL SLAVE NODE 1 - FAILOVER"
	q_idx = 0
	_show_query()
	tui.visible = true
	ui_mode = "terminal"
	get_tree().paused = true
	t_input.grab_focus.call_deferred()


func _show_query() -> void:
	var qd: Dictionary = q_list[q_idx]
	t_step.text = "Query %d dari %d" % [q_idx + 1, q_list.size()]
	t_info.text = qd["desc"]
	t_target.text = qd["text"]
	t_input.text = ""
	t_msg.text = ""
	t_input.grab_focus.call_deferred()


func _close_terminal() -> void:
	tui.visible = false
	ui_mode = "none"
	get_tree().paused = false


func _on_query_submitted(txt: String) -> void:
	if ui_mode != "terminal":
		return
	var qd: Dictionary = q_list[q_idx]
	var n: String = _norm(txt)
	var ok: bool = false
	for a in qd["accept"]:
		if _norm(a) == n:
			ok = true
	if ok:
		Global.sfx("terminal_ok")
		q_idx += 1
		if q_idx >= q_list.size():
			_finish_terminal()
		else:
			_show_query()
			t_msg.add_theme_color_override("font_color", Color("86efac"))
			t_msg.text = "Benar! Lanjut ke query berikutnya."
	else:
		Global.sfx("error")
		t_msg.add_theme_color_override("font_color", Color("fca5a5"))
		t_msg.text = "Query belum tepat. Periksa penulisannya (huruf besar/kecil bebas)."
		t_input.grab_focus.call_deferred()


func _finish_terminal() -> void:
	var kind: String = cur_term.kind
	_close_terminal()
	if kind == "master":
		master_done = true
		data_carried = true
		player.carrying = true
		Global.score += 200
		cur_term.done = true
		_open_gate(gate1)
		Global.sfx("power")
		flash(Color("22c55e"))
		show_msg("Replikasi selesai! Firewall terbuka. Bawa data replika ke Slave Node!", 5.0, Color("86efac"))
	elif kind == "failover":
		promoted = true
		Global.score += 300
		cur_term.done = true
		cur_term.sprite.texture = T("master_new")
		cur_term.name_label.text = "MASTER BARU"
		_open_gate(gate2)
		Global.sfx("power")
		flash(Color("facc15"))
		show_msg("Slave 1 dipromosikan jadi MASTER BARU! Firewall terbuka. Lanjutkan ke Slave tujuan!", 5.0, Color("fde68a"))


func _open_gate(g) -> void:
	if g == null or not is_instance_valid(g):
		return
	for c in g.get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.5)
	tw.tween_callback(g.queue_free)



# ====================================================================
# Pause
# ====================================================================
func _set_pause(on: bool) -> void:
	pause_layer.visible = on
	get_tree().paused = on
	ui_mode = "pause" if on else "none"


# ====================================================================
# Input UI (cutscene / esc)
# ====================================================================
func _input(event: InputEvent) -> void:
	if finished:
		return
	var is_esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if ui_mode == "cutscene":
		var advance: bool = false
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE):
			advance = true
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			advance = true
		if is_esc:
			_end_cutscene()
		elif advance:
			_next_page()
		if is_esc or advance:
			get_viewport().set_input_as_handled()
	elif ui_mode == "terminal":
		if is_esc:
			_close_terminal()
			get_viewport().set_input_as_handled()
	elif ui_mode == "none":
		if is_esc:
			_set_pause(true)
	elif ui_mode == "pause":
		if is_esc:
			_set_pause(false)


# ====================================================================
# Loop gameplay
# ====================================================================
func _physics_process(delta: float) -> void:
	if finished or ui_mode != "none" or get_tree().paused:
		return

	# batas waktu (Level 2)
	if has_timer:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			_lose("Batas waktu latensi habis! Slave Node tidak tersinkron tepat waktu.")
			return

	if player.dead:
		return

	# jatuh ke jurang
	if player.position.y > 780.0:
		player.fall_reset(safe_pos)
		if not player.dead:
			flash(Color("ef4444"))
			show_msg("Jatuh ke void jaringan! Sync Health -1", 2.5, Color("fca5a5"))
		return

	# posisi aman terakhir
	if player.is_on_floor() and player.position.y > GY - 60.0:
		for seg in ground_segs:
			if player.position.x > seg.x + 70.0 and player.position.x < seg.y - 70.0:
				safe_pos = Vector2(player.position.x, GY - 30.0)

	# serangan pemain
	if player.attack_t > 0.0:
		var ar: Rect2 = player.attack_rect()
		for e in enemies.duplicate():
			if is_instance_valid(e) and ar.has_point(e.position):
				_kill_enemy(e)

	# tabrakan Signal Lag
	for e in enemies.duplicate():
		if not is_instance_valid(e):
			enemies.erase(e)
			continue
		if e.recover_t > 0.0:
			continue
		if e.position.distance_to(player.position) < 30.0:
			var res: int = player.hurt(e.position.x)
			if res != 0:
				e.bounce()
			if res == 1:
				flash(Color("ef4444"))
				shake(5.0)
				burst(player.position, Color("ef4444"), 8)
				if player.dead:
					return

	# item
	for pk in pickups.duplicate():
		if not is_instance_valid(pk):
			pickups.erase(pk)
			continue
		if pk.position.distance_to(player.position) < 30.0:
			_collect(pk)

	# Level 3: Master gagal
	if lv == 3 and master_done and not master_failed and player.position.x > fail_x:
		_trigger_failover()

	# terminal terdekat
	has_near = false
	for t in terminals:
		var near: bool = absf(player.position.x - t.position.x) < 80.0
		t.prompt.visible = near
		if near:
			near_term = t
			has_near = true
	if has_near and Input.is_action_just_pressed("interact"):
		_interact(near_term)

	# ekonomi
	if Input.is_action_just_pressed("buy_bw"):
		_buy_bandwidth()
	if Input.is_action_just_pressed("buy_shield"):
		_buy_shield()


func _kill_enemy(e) -> void:
	Global.sfx("enemy_die")
	Global.score += 50
	burst(e.position, Color.WHITE, 10)
	popup_text(e.position, "+50", Color("fde047"))
	if randf() < 0.5:
		_spawn_pickup("ack", Vector2(e.position.x, minf(e.position.y, GY - 30.0)))
	enemies.erase(e)
	e.queue_free()


func _collect(pk) -> void:
	var k: String = pk.kind
	if k == "packet":
		Global.score += 100
		Global.sfx("packet")
		popup_text(pk.position, "+100", Color("86efac"))
	elif k == "heart":
		if player.health >= player.max_health:
			return
		player.health += 1
		Global.sfx("heart")
		popup_text(pk.position, "+1 HEALTH", Color("fca5a5"))
	elif k == "ack":
		Global.ack += 1
		Global.sfx("ack")
		popup_text(pk.position, "+1 ACK", Color("fde047"))
	elif k == "turbo":
		player.turbo_t = 8.0
		Global.sfx("power")
		popup_text(pk.position, "TURBO!", Color("fdba74"))
	burst(pk.position, Color("ffffff"), 5)
	pickups.erase(pk)
	pk.queue_free()


func _buy_bandwidth() -> void:
	if Global.ack < COST_BW:
		Global.sfx("error")
		show_msg("Ack Signal kurang (butuh %d)." % COST_BW, 2.0, Color("fca5a5"))
		return
	if player.bandwidth >= 99.0:
		show_msg("Bandwidth sudah penuh.", 2.0, Color("fde68a"))
		return
	Global.ack -= COST_BW
	player.bandwidth = minf(100.0, player.bandwidth + 50.0)
	Global.sfx("buy")
	popup_text(player.position, "+50 BANDWIDTH", Color("fde047"))


func _buy_shield() -> void:
	if Global.ack < COST_SHIELD:
		Global.sfx("error")
		show_msg("Ack Signal kurang (butuh %d)." % COST_SHIELD, 2.0, Color("fca5a5"))
		return
	Global.ack -= COST_SHIELD
	player.shield_t = 10.0
	Global.sfx("power")
	popup_text(player.position, "SHIELD 10 dtk", Color("67e8f9"))


func _trigger_failover() -> void:
	master_failed = true
	Global.sfx("alarm")
	master_term.sprite.texture = T("master_down")
	master_term.name_label.text = "MASTER (DOWN)"
	if gate2 != null:
		gate2.set_active(true)
	flash(Color("ef4444"))
	shake(10.0)
	show_msg("PERINGATAN! Master Node DOWN! Promosikan Slave Node 1 menjadi Master baru!", 6.0, Color("fca5a5"))


func _interact(t) -> void:
	var kind: String = t.kind
	if kind == "master":
		if master_done:
			show_msg("Replikasi sudah selesai. Bawa data ke Slave Node.", 2.5)
		elif master_failed:
			show_msg("Master Node sedang DOWN!", 2.5, Color("fca5a5"))
		else:
			_open_terminal(t)
	elif kind == "failover":
		if promoted:
			show_msg("Slave Node 1 sudah menjadi Master baru.", 2.5)
		elif not master_failed:
			show_msg("Slave Node 1 berfungsi normal. Lanjutkan perjalanan.", 2.5)
		else:
			_open_terminal(t)
	elif kind == "slave":
		if not data_carried:
			Global.sfx("error")
			show_msg("Belum ada data replika! Replikasi dulu di Master Node.", 3.0, Color("fca5a5"))
		elif t.done:
			show_msg("Slave Node ini sudah tersinkron.", 2.5)
		else:
			_store_data(t)


func _store_data(t) -> void:
	t.done = true
	t.sprite.texture = T("slave_done")
	slaves_stored += 1
	Global.score += 500
	Global.sfx("store")
	burst(t.position + Vector2(0, -48), Color("4ade80"), 14)
	popup_text(t.position + Vector2(0, -90), "+500 SYNC!", Color("86efac"))
	if slaves_stored >= level.required_slaves:
		_finish_level()
	else:
		show_msg("Slave %d tersinkron! Lanjut ke Slave berikutnya sebelum waktu habis!" % slaves_stored, 4.0, Color("86efac"))


# ====================================================================
# Akhir level
# ====================================================================
func _finish_level() -> void:
	if finished:
		return
	finished = true
	ui_mode = "done"
	Global.sfx("success")
	Global.score += 500
	if has_timer:
		Global.score += int(maxf(time_left, 0.0)) * 4
	Global.max_unlocked = mini(maxi(Global.max_unlocked, lv + 1), 3)
	Global.last_result = "win" if lv >= 3 else "level_clear"
	Global.lose_reason = ""
	show_msg("SEMUA SLAVE TERSINKRON! LEVEL SELESAI!", 3.0, Color("86efac"))
	get_tree().paused = true
	await get_tree().create_timer(1.8).timeout
	if lv >= 3:
		Global.sfx("win")
	Global.goto("res://scenes/EndSession.tscn")


func _on_player_died() -> void:
	_lose("Sync Health habis! Koneksi terputus karena terlalu banyak Signal Lag.")


func _lose(reason: String) -> void:
	if finished:
		return
	finished = true
	ui_mode = "done"
	Global.sfx("lose")
	Global.last_result = "lose"
	Global.lose_reason = reason
	show_msg("SYNC GAGAL!", 3.0, Color("fca5a5"))
	await get_tree().create_timer(1.4).timeout
	Global.goto("res://scenes/EndSession.tscn")
