class_name SDScreenHUD
extends SDScreen
## HUD durante el juego (transparente sobre la vista 3D). En ui_demo.tscn dibuja un pasillo de ejemplo.
## Necesita `player` (el jugador) para mostrar el aviso de interacción y la munición.

var player = null
var mag: int = 6
var ecg: PackedFloat32Array = PackedFloat32Array()
var ecg_phase: float = 0.0
var msg_text: String = ""
var msg_t: float = 0.0
var sub_speaker: String = ""
var sub_lines: Array = []
var sub_t: float = 0.0
var sub_age: float = 0.0
var obj_text: String = ""
var obj_t: float = 0.0
var flash: float = 0.0


func _setup() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	transparent = live()
	var g = game()
	if g != null:
		g.message.connect(_on_message)
		g.dialog.connect(_on_dialog)
		g.damaged.connect(_on_damaged)


func _on_message(text: String) -> void:
	msg_text = text
	msg_t = 3.5


func _on_dialog(speaker: String, text: String, secs: float) -> void:
	sub_speaker = speaker
	sub_lines = wrap_lines(text, 58)
	sub_t = secs
	sub_age = 0.0


func _on_damaged() -> void:
	flash = 0.45


func _on_accept() -> void:
	if not live():
		mag = mag - 1 if mag > 0 else 9


func _on_move(_dx: int, _dy: int) -> void:
	pass


func _on_back() -> void:
	pass


func _wave(ph: float) -> float:
	if ph >= 0.08 and ph < 0.16:
		return 0.12 * sin((ph - 0.08) / 0.08 * PI)
	if ph >= 0.20 and ph < 0.22:
		return -0.18 * ((ph - 0.20) / 0.02)
	if ph >= 0.22 and ph < 0.26:
		return -0.18 + 1.18 * ((ph - 0.22) / 0.04)
	if ph >= 0.26 and ph < 0.30:
		return 1.0 - 1.35 * ((ph - 0.26) / 0.04)
	if ph >= 0.30 and ph < 0.34:
		return -0.35 + 0.35 * ((ph - 0.30) / 0.04)
	if ph >= 0.44 and ph < 0.60:
		return 0.2 * sin((ph - 0.44) / 0.16 * PI)
	return 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if not live() or not visible:
		return
	var g = game()
	var pct: float = g.hp / g.max_hp * 100.0
	var bpm: float = 80.0 if pct > 70.0 else (62.0 if pct > 35.0 else 40.0)
	ecg_phase = fmod(ecg_phase + delta * bpm / 60.0, 1.0)
	ecg.append(_wave(ecg_phase))
	if ecg.size() > 120:
		ecg.remove_at(0)
	msg_t = maxf(0.0, msg_t - delta)
	sub_t = maxf(0.0, sub_t - delta)
	sub_age += delta
	flash = maxf(0.0, flash - delta * 0.9)
	var ob: String = g.objective()
	if ob != obj_text:
		obj_text = ob
		obj_t = 9.0
	obj_t = maxf(0.0, obj_t - delta)
	queue_redraw()


func _paint_live() -> void:
	var g = game()
	var pct: float = g.hp / g.max_hp * 100.0
	var col: Color = state_color(pct)
	d_text("CAM %02d · %s" % [g.cam_no, str(g.location).to_upper()], 20, 24, 11, Color("#b8d0c0"))
	if msg_t > 0.0:
		d_text(msg_text, 20, 44, 12, ca(C_AMBER, clampf(msg_t, 0.0, 1.0)))
	if obj_t > 0.0:
		var lines: Array = wrap_lines("Objetivo: " + obj_text, 70)
		for i in mini(lines.size(), 2):
			d_text(lines[i], 20, 62 + i * 14, 11, ca(C_SOFT, clampf(obj_t / 2.0, 0.0, 1.0)))

	# Aviso de interacción (la segunda línea, tras "|", es un requisito)
	if player != null and is_instance_valid(player) and player.prompt != "":
		var parts: PackedStringArray = player.prompt.split("|")
		var h: float = 46.0 if parts.size() > 1 else 30.0
		d_rect(420, 104, 216, h, ca(C_DEEP, 0.88))
		d_frame(420, 104, 216, h, Color("#8a9a94"))
		d_text("%s · %s" % [btn("interact"), parts[0]], 436, 124, 13, C_HI)
		if parts.size() > 1:
			d_text(parts[1], 436, 140, 11, Color("#d9a59f"))

	# Subtítulos / diálogo
	if sub_t > 0.0 and bool(g.settings["subtitles"]):
		var n: int = sub_lines.size()
		var bh: float = 26.0 + n * 18.0
		var by: float = 326.0 - bh
		d_rect(110, by, 460, bh, ca(C_DEEP, 0.85))
		d_frame(110, by, 460, bh, C_LINE)
		d_text(sub_speaker, 124, by + 17, 11, C_RED)
		var chars_left: int = int(sub_age * 45.0)
		for i in n:
			var line: String = sub_lines[i]
			var shown: String = line.substr(0, clampi(chars_left, 0, line.length()))
			chars_left -= line.length()
			d_text(shown, 124, by + 36 + i * 18, 13, C_TEXT)

	# Estado (abajo a la izquierda): electrocardiograma animado
	d_rect(20, 334, 172, 48, ca(C_DEEP, 0.8))
	d_frame(20, 334, 172, 48, C_LINE)
	var pts: Array = []
	for i in ecg.size():
		pts.append(30.0 + i * (80.0 / 120.0) * 1.0)
		pts.append(362.0 - ecg[i] * 18.0)
	if ecg.size() > 1:
		d_polyline(pts, col, 1.5)
	d_text(state_name(pct), 118, 366, 11, col)

	# Arma (abajo a la derecha): solo al apuntar, recargar o tras disparar
	var show_w: bool = player != null and is_instance_valid(player) and (player.aiming or player.reloading or player.ammo_show > 0.0)
	if show_w:
		var w: Dictionary = g.weapon_info()
		d_rect(470, 334, 190, 48, ca(C_DEEP, 0.8))
		d_frame(470, 334, 190, 48, C_LINE)
		d_text(str(w["name"]).split(" ")[0], 484, 354, 13, C_TEXT)
		if w.get("melee", false):
			d_text("Durabilidad %d" % g.knife_dur, 646, 354, 11, C_MUTED, A_R)
		else:
			d_text("Reserva %d" % g.count_item(str(w["ammo"])), 646, 354, 11, C_MUTED, A_R)
			var size_mag: int = int(w["mag"])
			var loaded: int = int(g.mags.get(g.weapon, 0))
			for i in size_mag:
				var x: float = 484 + i * 13
				if i < loaded:
					d_rect(x, 362, 9, 14, C_TEXT)
				else:
					d_frame(x + 0.5, 362.5, 8, 13, C_MUTED)
	if flash > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.0, 0.0, flash))
		_apply()


func _paint() -> void:
	if live():
		_paint_live()
		return
	_paint_demo()


func _paint_demo() -> void:
	# Pasillo
	d_rect(0, 0, 680, 400, Color("#070a09"))
	d_poly([0, 0, 680, 0, 400, 150, 280, 150], Color("#121816"))
	d_poly([0, 0, 280, 150, 280, 250, 0, 400], Color("#4e6a5c"))
	d_poly([680, 0, 400, 150, 400, 250, 680, 400], Color("#3f594c"))
	d_poly([0, 400, 680, 400, 400, 250, 280, 250], Color("#2d3631"))
	d_rect(280, 150, 120, 100, Color("#090c0b"))
	var tile := Color("#222a26")
	for l in [[0, 400, 280, 250], [170, 400, 310, 250], [340, 400, 340, 250], [510, 400, 370, 250], [680, 400, 400, 250], [0, 340, 680, 340], [60, 300, 620, 300], [120, 272, 560, 272]]:
		d_line(l[0], l[1], l[2], l[3], tile, 1.0)

	# Luz fluorescente y su reflejo
	d_poly([260, 0, 420, 0, 392, 46, 288, 46], Color("#e8f2e0"))
	d_poly([200, 400, 480, 400, 400, 300, 280, 300], ca(Color("#e8f2e0"), 0.08))

	# Puerta
	var door := [560, 335.7, 520, 314.3, 520, 172.6, 560, 167.5]
	d_poly(door, Color("#43301f"))
	d_poly_outline(door, Color("#1e140c"), 2.0)
	d_rect(523, 248, 4, 12, Color("#8a7a4a"))

	# Jugadora (silueta)
	var body := Color("#0a0e10")
	var rim := Color("#7a9a8a")
	d_ellipse(330, 352, 24, 6, ca(Color.BLACK, 0.4))
	d_rect(319, 318, 9, 32, body)
	d_frame(319, 318, 9, 32, rim, 0.5)
	d_rect(332, 318, 9, 32, body)
	d_frame(332, 318, 9, 32, rim, 0.5)
	d_rect(316, 278, 28, 44, body)
	d_frame(316, 278, 28, 44, rim, 0.5)
	d_disc(330, 268, 10, body)
	d_ring(330, 268, 10, rim, 0.5)

	# --- HUD de ejemplo ---
	d_text("CAM 03 · ALA MÉDICA", 20, 24, 11, Color("#b8d0c0"))
	d_rect(420, 104, 216, 46, ca(C_DEEP, 0.88))
	d_frame(420, 104, 216, 46, Color("#8a9a94"))
	d_text("%s · Abrir puerta" % btn("confirm"), 436, 124, 13, C_HI)
	d_text("Necesita: Llave de Enfermería", 436, 140, 11, Color("#d9a59f"))
	d_rect(20, 334, 172, 48, ca(C_DEEP, 0.8))
	d_frame(20, 334, 172, 48, C_LINE)
	d_polyline([30, 362, 44, 362, 47, 362, 51, 346, 57, 372, 62, 362, 80, 362, 83, 362, 86, 354, 90, 368, 93, 362, 108, 362], C_AMBER, 1.5)
	d_text("Precaución", 118, 366, 11, C_AMBER)
	d_rect(470, 334, 190, 48, ca(C_DEEP, 0.8))
	d_frame(470, 334, 190, 48, C_LINE)
	d_text("Pistola", 484, 354, 13, C_TEXT)
	d_text("Reserva 18", 646, 354, 11, C_MUTED, A_R)
	for i in 9:
		var x: float = 484 + i * 13
		if i < mag:
			d_rect(x, 362, 9, 14, C_TEXT)
		else:
			d_frame(x + 0.5, 362.5, 8, 13, C_MUTED)
