class_name SDScreenPause
extends SDScreen
## Pantalla de pausa: menú a la izquierda, estado del personaje a la derecha.

const ITEMS := ["Reanudar", "Inventario", "Mapa", "Documentos", "Opciones", "Salir al menú"]


func _setup() -> void:
	menu_count = ITEMS.size()


func _on_accept() -> void:
	var choice: String = ITEMS[selected]
	if not live():
		print("Pausa: ", choice)
		return
	match choice:
		"Reanudar": request("resume")
		"Inventario": request("inventory")
		"Mapa": request("map")
		"Documentos": request("docs")
		"Opciones": _open_subscreen(SDScreenOptions.new())
		"Salir al menú": request("to_menu")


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
	var g = game()
	var pct: float = 55.0
	var where: String = "Ala Médica"
	var rows: Array = [["Ubicación", "Ala Médica"], ["Tiempo", "01:42:18"], ["Guardados", "2"], ["Cintas", "3 disponibles"]]
	var goal: Array = ["Encontrar la llave de la", "Biblioteca."]
	if g != null:
		pct = g.hp / g.max_hp * 100.0
		rows = [["Ubicación", g.location], ["Tiempo", time_text(g.play_time)], ["Guardados", str(int(g.stats["saves"]))], ["Cintas", "%d disponibles" % g.tapes]]
		goal = wrap_lines(g.objective(), 30)
	var col: Color = state_color(pct)
	d_text("Estado", 350, 82, 11, C_MUTED)
	d_polyline([350, 114, 372, 114, 378, 114, 383, 98, 390, 128, 396, 114, 424, 114, 429, 114, 434, 104, 439, 122, 444, 114, 480, 114], col, 1.5)
	d_text(state_name(pct), 500, 119, 14, col)
	d_rect(350, 146, 270, 0.5, C_LINE)

	for i in rows.size():
		var y: float = 172 + i * 26
		d_text(rows[i][0], 350, y, 12, C_MUTED)
		d_text(rows[i][1], 620, y, 13, C_TEXT, A_R)

	d_rect(350, 266, 270, 0.5, C_LINE)
	d_text("Objetivo", 350, 284, 11, C_MUTED)
	for i in mini(goal.size(), 3):
		d_text(goal[i], 350, 304 + i * 16, 13, C_TEXT)
	d_hint([["cancel", "reanudar"], ["confirm", "seleccionar"]], 48)
