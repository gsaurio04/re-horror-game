class_name SDScreenInventory
extends SDScreen
## Inventario de 8 casillas (2x4). Flechas: mover · Enter: usar.

var hp: int = 55
var msg: String = ""
var items: Array = []


func _setup() -> void:
	menu_count = 8
	items = [
		{"id": "pistol", "name": "Pistola reglamentaria", "type": "Arma", "icon": "pistol", "col": C_TEXT, "qty": "6/9", "eq": true,
			"desc": ["Cargador de 9. Daño bajo,", "buena precisión."],
			"long": ["Tu arma de servicio. El número", "de serie está limado."]},
		{"id": "ammo", "name": "Munición 9 mm", "type": "Munición", "icon": "ammo", "col": C_TEXT, "qty": "18", "eq": false,
			"desc": ["Balas para la pistola", "reglamentaria."],
			"long": ["Una caja de cartón con la tapa", "aplastada."]},
		{"id": "herbG", "name": "Infusión de salvia", "type": "Curación", "icon": "leaf", "col": C_GREEN, "qty": "", "eq": false,
			"desc": ["Hierba verde en infusión.", "Cura poco."],
			"long": ["Huele a campo. Se mezcla", "bien con otras hierbas."]},
		{"id": "herbR", "name": "Infusión de ruda", "type": "Curación", "icon": "leaf", "col": C_RED, "qty": "", "eq": false,
			"desc": ["Sola no cura. Combínala", "con salvia."],
			"long": ["Sabor amargo. La etiqueta dice:", "«mezclar, no beber sola»."]},
		{"id": "key", "name": "Llave de Enfermería", "type": "Objeto clave", "icon": "key", "col": C_TEXT, "qty": "", "eq": false,
			"desc": ["Abre la puerta de la", "Enfermería."],
			"long": ["Una etiqueta de cartón:", "«Enf. - Ala Médica»."]},
		{"id": "light", "name": "Linterna", "type": "Herramienta", "icon": "light", "col": C_TEXT, "qty": "", "eq": false,
			"desc": ["Ahuyenta a las Susurrantes."],
			"long": ["Pesada y fiable. Las pilas", "aguantan poco."]},
		{"id": "score", "name": "Partitura rota (1/3)", "type": "Objeto clave", "icon": "note", "col": C_TEXT, "qty": "", "eq": false,
			"desc": ["Fragmento de una melodía."],
			"long": ["Faltan dos fragmentos. La Niña", "del Piano la tararea."]},
		null,
	]


func _on_move(dx: int, dy: int) -> void:
	var col: int = clampi(selected % 2 + dx, 0, 1)
	var row: int = clampi(floori(selected / 2.0) + dy, 0, 3)
	selected = row * 2 + col
	msg = ""


func _on_accept() -> void:
	var item = items[selected]
	if item == null:
		msg = "No hay nada aquí."
		return
	match item["id"]:
		"herbG":
			hp = mini(100, hp + 30)
			items[selected] = null
			msg = "Te curas. El pulso se estabiliza."
		"pistol":
			item["eq"] = not item["eq"]
			msg = "Pistola equipada." if item["eq"] else "Pistola guardada."
		"herbR":
			msg = "Sola no cura. Mézclala con salvia."
		_:
			msg = "No puedes usarlo ahora."


func _state_name() -> String:
	if hp > 70:
		return "Bien"
	if hp > 35:
		return "Precaución"
	return "Peligro"


func _state_color() -> Color:
	if hp > 70:
		return C_GREEN
	if hp > 35:
		return C_AMBER
	return C_RED


func _quad(p0: Vector2, p1: Vector2, p2: Vector2, n: int = 10) -> Array:
	var out: Array = []
	for i in range(n + 1):
		var t: float = float(i) / n
		var q: Vector2 = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		out.append(q.x)
		out.append(q.y)
	return out


func _icon(kind: String, cx: float, cy: float, col: Color) -> void:
	match kind:
		"pistol":
			d_rect(cx - 14, cy - 9, 27, 9, col)
			d_poly([cx + 3, cy, cx + 12, cy, cx + 8, cy + 14, cx + 1, cy + 14], col)
			d_rect(cx - 14, cy, 10, 3, col)
		"ammo":
			d_frame(cx - 13, cy - 9, 26, 18, col, 1.5)
			d_rect(cx - 8, cy - 5, 4, 10, col)
			d_rect(cx - 2, cy - 5, 4, 10, col)
			d_rect(cx + 4, cy - 5, 4, 10, col)
		"leaf":
			var a: Array = _quad(Vector2(cx - 11, cy + 11), Vector2(cx - 13, cy - 11), Vector2(cx + 11, cy - 11))
			var b: Array = _quad(Vector2(cx + 11, cy - 11), Vector2(cx + 13, cy + 11), Vector2(cx - 11, cy + 11))
			d_poly(a + b, col)
			d_line(cx - 9, cy + 9, cx + 6, cy - 6, C_BG, 1.2)
		"key":
			d_ring(cx - 8, cy, 6, col, 2.0)
			d_line(cx - 2, cy, cx + 14, cy, col, 2.0)
			d_line(cx + 9, cy, cx + 9, cy + 6, col, 2.0)
			d_line(cx + 14, cy, cx + 14, cy + 6, col, 2.0)
		"light":
			d_rect(cx - 13, cy - 5, 18, 10, col)
			d_poly_outline([cx + 6, cy - 5, cx + 16, cy - 11, cx + 16, cy + 11, cx + 6, cy + 5], col, 1.5)
		"note":
			d_disc(cx - 4, cy + 9, 4.5, col)
			d_line(cx, cy + 9, cx, cy - 12, col, 2.0)
			d_polyline(_quad(Vector2(cx, cy - 12), Vector2(cx + 8, cy - 9), Vector2(cx + 9, cy - 2)), col, 2.0)


func _button(x: float, y: float, label: String, hot: bool = false) -> void:
	if hot:
		d_rect(x, y, 120, 28, ca(C_RED_D, 0.45))
		d_frame(x, y, 120, 28, C_RED)
	else:
		d_rect(x, y, 120, 28, C_PANEL)
		d_frame(x, y, 120, 28, Color("#4a5a54"))
	d_text(label, x + 60, y + 18, 12, C_HI if hot else C_SOFT, A_C)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Inventario", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Panel de estado
	d_rect(40, 84, 150, 276, C_PANEL)
	d_frame(40, 84, 150, 276, C_LINE)
	d_text("Estado", 52, 104, 11, C_MUTED)
	d_polyline([52, 130, 70, 130, 74, 130, 78, 116, 84, 142, 89, 130, 108, 130, 112, 130, 116, 122, 120, 136, 124, 130, 176, 130], _state_color(), 1.5)
	d_text(_state_name(), 52, 162, 13, _state_color())
	d_rect(52, 170, 126, 6, C_BG)
	d_rect(52, 170, 126.0 * hp / 100.0, 6, _state_color())
	d_text("Arma equipada", 52, 204, 11, C_MUTED)
	d_text("Pistola 9 mm", 52, 222, 13, C_TEXT)
	d_text("Cargador 6/9", 52, 238, 11, C_SOFT)
	d_text("Reserva 18", 52, 253, 11, C_SOFT)
	d_text("Ubicación", 52, 284, 11, C_MUTED)
	d_text("Ala Médica", 52, 302, 12, C_TEXT)
	d_text("Cintas", 52, 332, 11, C_MUTED)
	d_text("3 disponibles", 52, 350, 12, C_TEXT)

	# Casillas
	var used: int = 0
	for it in items:
		if it != null:
			used += 1
	d_text("Mochila · %d/8" % used, 206, 82, 11, C_MUTED)
	for i in 8:
		var x: float = 206 + (i % 2) * 70
		var y: float = 88 + floori(i / 2.0) * 70
		d_rect(x, y, 62, 62, C_PANEL)
		if i == selected:
			d_frame(x, y, 62, 62, C_RED, 1.5)
		else:
			d_frame(x, y, 62, 62, Color("#4a5a54"))
		var item = items[i]
		if item != null:
			_icon(item["icon"], x + 31, y + 31, item["col"])
			if item["qty"] != "":
				d_text(item["qty"], x + 57, y + 57, 11, C_SOFT, A_R)
			if item["eq"]:
				d_text("E", x + 6, y + 14, 11, C_RED)

	# Detalle del objeto seleccionado
	d_rect(356, 84, 284, 276, C_PANEL)
	d_frame(356, 84, 284, 276, C_LINE)
	var sel = items[selected]
	d_rect(372, 100, 56, 56, C_BG)
	d_frame(372, 100, 56, 56, C_LINE)
	if sel == null:
		d_text("Casilla vacía", 440, 122, 14, C_HI)
		d_text("Sin objeto", 440, 142, 11, C_MUTED)
		d_text("Tu mochila tiene 8 casillas.", 372, 184, 12, C_TEXT)
	else:
		_icon(sel["icon"], 400, 128, sel["col"])
		d_text(sel["name"], 440, 122, 14, C_HI)
		d_text(sel["type"], 440, 142, 11, C_MUTED)
		for i in sel["desc"].size():
			d_text(sel["desc"][i], 372, 184 + i * 18, 12, C_TEXT)
		for i in sel["long"].size():
			d_text(sel["long"][i], 372, 230 + i * 18, 12, C_SOFT)
	d_text(msg, 372, 274, 11, C_AMBER)
	_button(372, 290, "Examinar")
	_button(508, 290, "Usar", true)
	_button(372, 324, "Combinar")
	_button(508, 324, "Descartar")
	d_text("Flechas: mover · Enter: usar", 40, 384, 11, C_MUTED)
