class_name SDScreenMap
extends SDScreen
## Mapa. Flechas izquierda/derecha para cambiar de planta.

var floor_idx: int = 0
const C_LOCK_BG := Color("#2a1614")
const C_LOCK_TX := Color("#d9a59f")
const C_UNK := Color("#5a6a64")


func _on_move(dx: int, _dy: int) -> void:
	if dx != 0:
		floor_idx = clampi(floor_idx + dx, 0, 1)


func _room(x: float, y: float, w: float, h: float, label: String, kind: String) -> void:
	match kind:
		"done":
			d_rect(x, y, w, h, Color("#1c2e3a"))
			d_frame(x, y, w, h, Color("#8a9a94"))
			d_text(label, x + w / 2, y + h / 2 + 4, 11, C_TEXT, A_C)
		"locked":
			d_rect(x, y, w, h, C_LOCK_BG)
			d_frame(x, y, w, h, C_RED)
			d_text(label, x + w / 2, y + h / 2 + 4, 11, C_LOCK_TX, A_C)
		"unknown":
			d_dashed_frame(x, y, w, h, C_UNK)
			d_text(label, x + w / 2, y + h / 2 + 4, 11, C_UNK, A_C)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Mapa", 40, 52, 30, C_TEXT, A_L, 1.0)
	d_text("Planta baja", 200, 50, 13, C_HI if floor_idx == 0 else C_MUTED)
	d_text("Subsuelo", 310, 50, 13, C_HI if floor_idx == 1 else C_MUTED)
	d_rect(200 if floor_idx == 0 else 310, 56, 86 if floor_idx == 0 else 64, 1.5, C_RED)

	d_rect(40, 70, 430, 290, Color("#0c141a"))
	d_frame(40, 70, 430, 290, C_LINE)

	if floor_idx == 0:
		# Ala Médica (sala actual)
		d_rect(215, 90, 90, 140, Color("#162630"))
		d_frame(215, 90, 90, 140, C_RED, 2.0)
		d_text("Ala Médica", 260, 144, 11, C_TEXT, A_C)
		_room(315, 90, 110, 60, "Enfermería", "locked")
		_room(315, 160, 110, 70, "?", "unknown")
		_room(170, 240, 180, 90, "Vestíbulo", "done")
		_room(60, 240, 100, 90, "Biblioteca", "locked")
		_room(360, 240, 90, 90, "Jardín", "unknown")
		# Puertas
		d_rect(250, 228, 20, 14, Color("#8a9a94"))
		d_rect(159, 275, 12, 20, C_RED)
		d_rect(349, 275, 12, 20, Color("#3a4650"))
		d_rect(304, 105, 12, 20, C_RED)
		d_rect(304, 185, 12, 20, Color("#3a4650"))
		d_rect(245, 328, 30, 6, C_TEXT)
		d_text("Entrada", 260, 350, 11, C_MUTED, A_C)
		d_disc(190, 314, 4, C_GREEN)
		# Jugadora
		d_poly([260, 184, 251, 204, 269, 204], C_TEXT)
		d_poly_outline([260, 184, 251, 204, 269, 204], C_RED, 1.5)
		# Norte
		d_poly([450, 108, 446, 122, 454, 122], Color("#8a9a94"))
		d_text("N", 450, 100, 11, Color("#8a9a94"), A_C)
	else:
		d_text("Acceso desde el Jardín", 60, 100, 11, C_MUTED)
		_room(60, 120, 150, 110, "Termas", "unknown")
		_room(240, 120, 150, 110, "Sala de máquinas", "unknown")
		_room(240, 250, 150, 90, "Laboratorio", "locked")
		_room(60, 250, 150, 90, "Túnel de servicio", "unknown")
		d_rect(210, 168, 30, 14, Color("#3a4650"))
		d_rect(303, 230, 14, 20, C_RED)
		d_rect(210, 288, 30, 14, Color("#3a4650"))

	# Leyenda
	d_rect(490, 70, 150, 290, C_PANEL)
	d_frame(490, 70, 150, 290, C_LINE)
	d_rect(502, 90, 14, 14, Color("#1c2e3a"))
	d_frame(502, 90, 14, 14, Color("#8a9a94"))
	d_text("Explorada", 526, 101, 11, C_SOFT)
	d_disc(509, 124, 5, C_GREEN)
	d_text("Con objetos", 526, 128, 11, C_SOFT)
	d_rect(502, 144, 14, 14, C_RED)
	d_text("Puerta cerrada", 526, 155, 11, C_SOFT)
	d_dashed_frame(502, 172, 14, 14, C_UNK, 1.0, 3.0)
	d_text("Sin explorar", 526, 183, 11, C_SOFT)
	d_poly([509, 198, 502, 212, 516, 212], C_TEXT)
	d_poly_outline([509, 198, 502, 212, 516, 212], C_RED, 1.5)
	d_text("Estás aquí", 526, 209, 11, C_SOFT)
	d_rect(502, 232, 126, 0.5, C_LINE)
	d_text("Celador", 502, 254, 11, C_MUTED)
	d_text("Sin rastro", 502, 272, 12, C_TEXT)
	d_text("Objetivo", 502, 302, 11, C_MUTED)
	d_text("Llave de", 502, 320, 12, C_TEXT)
	d_text("Biblioteca", 502, 336, 12, C_TEXT)
	d_text("←→: cambiar planta · Esc: volver", 40, 384, 11, C_MUTED)
