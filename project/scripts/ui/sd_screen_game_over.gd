class_name SDScreenGameOver
extends SDScreen
## Game Over con la cinta rebobinando (animada).

const ITEMS := ["Reintentar desde el guardado", "Cargar partida", "Menú principal"]
var _t: float = 0.0


func _setup() -> void:
	menu_count = ITEMS.size()
	set_process(true)


func _process(delta: float) -> void:
	super._process(delta)
	_t = fmod(_t + delta * 0.2, 1.0)
	queue_redraw()


func _on_accept() -> void:
	print("Game Over: ", ITEMS[selected])


func _paint() -> void:
	var dark_red := Color("#5a1410")
	d_rect(0, 0, 680, 400, Color("#060809"))
	d_frame(10, 10, 660, 380, ca(dark_red, 0.18), 20)
	d_frame(24, 24, 632, 352, ca(dark_red, 0.18), 16)

	d_text("Has muerto", 343, 103, 54, dark_red, A_C, true, 2.0)
	d_text("Has muerto", 340, 100, 54, C_RED, A_C, true, 2.0)
	d_text("Causa: El Celador · Ala Médica", 340, 126, 12, C_MUTED, A_C)
	d_text("«Todavía queda cinta. Inténtalo otra vez.»", 340, 158, 13, Color("#b8a99a"), A_C)

	# Cinta rebobinando
	d_line(314, 204, 366, 204, Color("#4a5258"), 2.0)
	for cx in [300, 380]:
		d_disc(cx, 204, 16, Color("#0a0e10"))
		d_ring(cx, 204, 16, C_MUTED, 1.5)
		for k in 3:
			var a: float = _t * TAU * 3.0 + k * PI / 3.0
			var dx: float = cos(a) * 12.0
			var dy: float = sin(a) * 12.0
			d_line(cx - dx, 204 - dy, cx + dx, 204 + dy, C_MUTED, 1.0)
	d_poly([244, 204, 258, 197, 258, 211], C_RED)
	d_poly([230, 204, 244, 197, 244, 211], C_RED)
	d_rect(240, 236, 200, 3, C_LINE)
	d_rect(240, 236, 200.0 * _t, 3, C_RED)
	d_text("Rebobinando cinta 02", 340, 258, 11, C_MUTED, A_C)

	# Opciones
	for i in ITEMS.size():
		var y: float = 278 + i * 30
		var sel: bool = (i == selected)
		if sel:
			d_rect(190, y, 300, 26, ca(C_RED_D, 0.3))
			d_rect(190, y, 3, 26, C_RED)
		d_text(ITEMS[i], 340, y + 18, 14, C_HI if sel else C_SOFT, A_C)
	d_hint([["confirm", "seleccionar"]], 340, A_C)
