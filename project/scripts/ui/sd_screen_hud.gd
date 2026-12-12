class_name SDScreenHUD
extends SDScreen
## HUD durante el juego. Enter dispara (gasta una bala; con el cargador vacío recarga).

var mag: int = 6


func _on_accept() -> void:
	mag = mag - 1 if mag > 0 else 9


func _paint() -> void:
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

	# --- HUD ---
	d_text("CAM 03 · ALA MÉDICA", 20, 24, 11, Color("#b8d0c0"))

	# Aviso de interacción
	d_rect(420, 104, 216, 46, ca(C_DEEP, 0.88))
	d_frame(420, 104, 216, 46, Color("#8a9a94"))
	d_text("%s · Abrir puerta" % btn("confirm"), 436, 124, 13, C_HI)
	d_text("Necesita: Llave de Enfermería", 436, 140, 11, Color("#d9a59f"))

	# Estado (abajo a la izquierda)
	d_rect(20, 334, 172, 48, ca(C_DEEP, 0.8))
	d_frame(20, 334, 172, 48, C_LINE)
	d_polyline([30, 362, 44, 362, 47, 362, 51, 346, 57, 372, 62, 362, 80, 362, 83, 362, 86, 354, 90, 368, 93, 362, 108, 362], C_AMBER, 1.5)
	d_text("Precaución", 118, 366, 11, C_AMBER)

	# Arma (abajo a la derecha)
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
