class_name SDScreenPause
extends SDScreen
## Pantalla de pausa: menú a la izquierda, estado del personaje a la derecha.

const ITEMS := ["Reanudar", "Inventario", "Mapa", "Documentos", "Opciones", "Salir al menú"]


func _setup() -> void:
	menu_count = ITEMS.size()


func _on_accept() -> void:
	print("Pausa: ", ITEMS[selected])


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)

	# Pasillo congelado, muy tenue
	var wire := ca(Color("#3a4a44"), 0.5)
	d_line(0, 0, 300, 170, wire, 1.5)
	d_line(680, 0, 380, 170, wire, 1.5)
	d_line(0, 400, 300, 230, wire, 1.5)
	d_line(680, 400, 380, 230, wire, 1.5)
	d_frame(300, 170, 80, 60, wire, 1.5)
	d_rect(0, 0, 680, 400, ca(C_DEEP, 0.62))

	d_title("Pausa", 48, 80, 40)
	d_rect(48, 92, 120, 1.5, C_RED_D)
	d_menu(ITEMS, 40, 116, 32, 214)

	# Panel de estado
	d_rect(330, 56, 310, 290, C_PANEL)
	d_frame(330, 56, 310, 290, C_LINE)
	d_text("Estado", 350, 82, 11, C_MUTED)
	d_polyline([350, 114, 372, 114, 378, 114, 383, 98, 390, 128, 396, 114, 424, 114, 429, 114, 434, 104, 439, 122, 444, 114, 480, 114], C_AMBER, 1.5)
	d_text("Precaución", 500, 119, 14, C_AMBER)
	d_rect(350, 146, 270, 0.5, C_LINE)

	var rows := [["Ubicación", "Ala Médica"], ["Tiempo", "01:42:18"], ["Guardados", "2"], ["Cintas", "3 disponibles"]]
	for i in rows.size():
		var y: float = 172 + i * 26
		d_text(rows[i][0], 350, y, 12, C_MUTED)
		d_text(rows[i][1], 620, y, 13, C_TEXT, A_R)

	d_rect(350, 266, 270, 0.5, C_LINE)
	d_text("Objetivo", 350, 288, 11, C_MUTED)
	d_text("Encontrar la llave de la", 350, 310, 13, C_TEXT)
	d_text("Biblioteca.", 350, 328, 13, C_TEXT)
	d_text("Esc: reanudar · Enter: seleccionar", 48, 384, 11, C_MUTED)
