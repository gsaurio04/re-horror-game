class_name SDScreenInventory
extends SDScreen
## Inventario de 8 casillas (2x4). Flechas: mover · Enter: usar · C: combinar · X: descartar · V: examinar · 1/2/3: arma · Q/E (L1/R1): página de armas.

const Data = preload("res://scripts/data.gd")

var hp: int = 55
var msg: String = ""
var items: Array = []
var combine_src: int = -1
var examining: bool = false
var _t: float = 0.0


func _setup() -> void:
	menu_count = 8
	if live():
		game().inventory_changed.connect(_rebuild)
		_rebuild()
	else:
		_demo_items()
	set_process(true)


func _process(delta: float) -> void:
	super._process(delta)
	if examining:
		_t += delta
		queue_redraw()


func _g_pct() -> float:
	var g = game()
	return g.hp / g.max_hp * 100.0 if g != null else float(hp)


func _rebuild() -> void:
	var g = game()
	hp = int(g.hp / g.max_hp * 100.0)
	items = []
	for i in 8:
		if i < g.inventory.size():
			items.append(_make_item(g.inventory[i], g.item_info(g.inventory[i]["id"])))
		else:
			items.append(null)
	queue_redraw()


func _make_item(it: Dictionary, info: Dictionary) -> Dictionary:
	var kind: String = info.get("type", "misc")
	var icon := "note"
	var col: Color = C_TEXT
	var type_label := "Objeto clave"
	match kind:
		"key":
			icon = "key"
		"ammo":
			icon = "ammo"
			type_label = "Munición"
		"heal":
			icon = "leaf" if it["id"] == "salvia" else "kit"
			col = C_GREEN if it["id"] == "salvia" else C_RED
			type_label = "Curación"
	match str(it["id"]):
		"retrato_a":
			icon = "portrait_l"
		"retrato_b":
			icon = "portrait_r"
		"retrato_completo":
			icon = "portrait"
	var qty := ""
	if int(it["count"]) > 1:
		qty = str(int(it["count"]))
	return {"id": it["id"], "kind": kind, "name": info["name"], "type": type_label, "icon": icon, "col": col, "qty": qty, "eq": false,
		"desc": wrap_lines(str(info.get("desc", "")), 34), "long": wrap_lines(str(info.get("long", "")), 34) if info.has("long") else []}


func _demo_items() -> void:
	items = [
		{"id": "pistol", "name": "Pistola reglamentaria", "kind": "weapon", "type": "Arma", "icon": "ammo", "col": C_TEXT, "qty": "6/9", "eq": true,
			"desc": ["Cargador de 9. Daño bajo,", "buena precisión."], "long": ["Tu arma de servicio."]},
		null, null, null, null, null, null, null,
	]


func _on_move(dx: int, dy: int) -> void:
	var col: int = clampi(selected % 2 + dx, 0, 1)
	var row: int = clampi(floori(selected / 2.0) + dy, 0, 3)
	selected = row * 2 + col
	msg = ""
	examining = false


func _on_back() -> void:
	if examining:
		examining = false
	elif combine_src >= 0:
		combine_src = -1
		msg = ""
	else:
		request("resume")
	queue_redraw()


func _on_accept() -> void:
	var item = items[selected]
	if item == null:
		msg = "No hay nada aquí."
		return
	if not live():
		msg = "No puedes usarlo ahora."
		return
	if combine_src >= 0:
		_combine(combine_src, selected)
		return
	examining = false
	var g = game()
	match item["kind"]:
		"heal":
			if g.hp >= g.max_hp:
				msg = "Ya tienes la salud completa."
				return
			var heal_amt: float = float(g.item_info(item["id"])["heal"])
			g.heal(heal_amt)
			g.remove_item(item["id"])
			g.sfx("pickup")
			msg = "Te curas. El pulso se estabiliza."
		"key":
			msg = "Se usa frente a la puerta correspondiente."
		"ammo":
			msg = "Apunta y pulsa R para recargar."
		_:
			msg = _puzzle_hint(str(item["id"]))


func _puzzle_hint(item_id: String) -> String:
	match item_id:
		"partitura_7":
			return "Úsala en el piano."
		"retrato_completo":
			return "Prueba la combinación en la caja fuerte del vestíbulo."
		"retrato_a", "retrato_b":
			return "Falta la otra mitad. Prueba a combinarla (C) con ella."
	return "Prueba a combinarla (C) con otro fragmento."


func _combine(a: int, b: int) -> void:
	combine_src = -1
	var g = game()
	if a == b or items[a] == null or items[b] == null:
		msg = "Combinación cancelada."
		return
	var ia: String = items[a]["id"]
	var ib: String = items[b]["id"]
	if ia.begins_with("partitura_") and ib.begins_with("partitura_"):
		var ba: int = int(ia.substr(10))
		var bb: int = int(ib.substr(10))
		if ba & bb == 0:
			var res: String = "partitura_%d" % (ba + bb)
			g.remove_item(ia)
			g.remove_item(ib)
			g.add_item(res)
			g.sfx("pickup")
			msg = "Unes los fragmentos: " + str(g.item_info(res)["name"])
			return
	var key: String = ia + "|" + ib if ia < ib else ib + "|" + ia
	var made: String = str(Data.recipes().get(key, ""))
	if made != "":
		g.remove_item(ia)
		g.remove_item(ib)
		g.add_item(made)
		g.sfx("pickup")
		msg = "Unes las piezas: " + str(g.item_info(made)["name"])
		return
	msg = "Esos objetos no se pueden combinar."


func _discard() -> void:
	var item = items[selected]
	if item == null or not live():
		return
	if item["kind"] == "heal" or item["kind"] == "ammo":
		var g = game()
		var cnt: int = g.count_item(item["id"])
		g.remove_item(item["id"], cnt)
		msg = "Descartaste: " + str(item["name"])
	else:
		msg = "No puedes descartar este objeto."


## Q / E en teclado, L1 / R1 (LB / RB) en mando: cambian entre "Objetos" y "Armas".
func _tab_pressed(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER
	return false


func _gui_input(event: InputEvent) -> void:
	if _subscreen != null:
		return
	if _tab_pressed(event):
		_open_subscreen(SDScreenWeapons.new())
		accept_event()
		return
	if event is InputEventKey and event.pressed and not event.echo and live():
		match event.physical_keycode:
			KEY_C:
				if items[selected] != null:
					combine_src = selected
					msg = "Elige con qué combinarlo y pulsa Enter."
				accept_event()
				queue_redraw()
				return
			KEY_X:
				_discard()
				accept_event()
				queue_redraw()
				return
			KEY_V:
				if items[selected] != null:
					examining = not examining
					_t = 0.0
				accept_event()
				queue_redraw()
				return
			KEY_1, KEY_2, KEY_3:
				var names: Array = ["pistola", "escopeta", "cuchillo"]
				var wn: String = names[int(event.physical_keycode) - int(KEY_1)]
				var g2 = game()
				if g2.owned_weapons.has(wn):
					g2.weapon = wn
					msg = "Arma equipada."
				accept_event()
				queue_redraw()
				return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X and items[selected] != null:
		combine_src = selected
		msg = "Elige con qué combinarlo y pulsa A."
		accept_event()
		queue_redraw()
		return
	super._gui_input(event)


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
		"kit":
			d_rect(cx - 13, cy - 10, 26, 20, col)
			d_rect(cx - 3, cy - 7, 6, 14, C_BG)
			d_rect(cx - 7, cy - 3, 14, 6, C_BG)
		"portrait":
			# Hoja con esquina doblada y un retrato; las rayas de lápiz del fondo son el código del reverso.
			d_polyline([cx - 13, cy - 16, cx + 6, cy - 16, cx + 13, cy - 9, cx + 13, cy + 16, cx - 13, cy + 16, cx - 13, cy - 16], col, 1.8)
			d_polyline([cx + 6, cy - 16, cx + 6, cy - 9, cx + 13, cy - 9], col, 1.4)
			d_disc(cx, cy - 6, 5, col)
			d_poly([cx - 9, cy + 6, cx - 8, cy + 1, cx - 4, cy - 1, cx + 4, cy - 1, cx + 8, cy + 1, cx + 9, cy + 6], col)
			for i in 4:
				d_line(cx - 9 + i * 5.0, cy + 12, cx - 6 + i * 5.0, cy + 12, C_AMBER, 1.6)
		"portrait_l":
			_portrait_half(cx, cy, col, 1.0)
		"portrait_r":
			_portrait_half(cx, cy, col, -1.0)
		"note":
			d_disc(cx - 4, cy + 9, 4.5, col)
			d_line(cx, cy + 9, cx, cy - 12, col, 2.0)
			d_polyline(_quad(Vector2(cx, cy - 12), Vector2(cx + 8, cy - 9), Vector2(cx + 9, cy - 2)), col, 2.0)


## Mitad de la hoja con el retrato, con el borde rasgado. mx = 1: mitad izquierda; mx = -1: la derecha (espejo).
func _portrait_half(cx: float, cy: float, col: Color, mx: float) -> void:
	var pts: Array = [-13, -16, 0, -16, 2, -10, -1, -4, 3, 2, 0, 8, 2, 13, 0, 16, -13, 16, -13, -16]
	var out: Array = []
	for i in range(0, pts.size(), 2):
		out.append(cx + mx * float(pts[i]))
		out.append(cy + float(pts[i + 1]))
	d_polyline(out, col, 1.8)
	# medio rostro (semicírculo) y medio busto
	var head: Array = []
	for k in 7:
		var ang: float = PI * 0.5 + PI * float(k) / 6.0
		head.append(cx + mx * (1.5 + cos(ang) * 5.0))
		head.append(cy - 6.0 + sin(ang) * 5.0)
	d_poly(head, col)
	d_poly([cx - mx * 9.0, cy + 6, cx - mx * 8.0, cy + 1, cx - mx * 4.0, cy - 1, cx + mx * 1.5, cy - 1, cx + mx * 1.5, cy + 6], col)


func _button(x: float, y: float, label: String, hot: bool = false) -> void:
	if hot:
		d_rect(x, y, 120, 28, ca(C_RED_D, 0.45))
		d_frame(x, y, 120, 28, C_RED)
	else:
		d_rect(x, y, 120, 28, C_PANEL)
		d_frame(x, y, 120, 28, Color("#4a5a54"))
	d_text(label, x + 60, y + 18, 12, C_HI if hot else C_SOFT, A_C)


func _paint() -> void:
	var g = game()
	var pct: float = _g_pct()
	var col_state: Color = state_color(pct)
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Inventario", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_text("Objetos", 250, 50, 13, C_HI)
	d_rect(250, 56, 60, 1.5, C_RED)
	d_text("Armas", 340, 50, 13, C_MUTED)
	d_text("%s: armas" % btn("tabs"), 640, 52, 11, C_MUTED, A_R)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Panel de estado
	d_rect(40, 84, 150, 276, C_PANEL)
	d_frame(40, 84, 150, 276, C_LINE)
	d_text("Estado", 52, 104, 11, C_MUTED)
	d_polyline([52, 130, 70, 130, 74, 130, 78, 116, 84, 142, 89, 130, 108, 130, 112, 130, 116, 122, 120, 136, 124, 130, 176, 130], col_state, 1.5)
	d_text(state_name(pct), 52, 162, 13, col_state)
	d_rect(52, 170, 126, 6, C_BG)
	d_rect(52, 170, 126.0 * pct / 100.0, 6, col_state)
	var wname := "Pistola 9 mm"
	var l1 := "Cargador 6/9"
	var l2 := "Reserva 18"
	var where := "Ala Médica"
	var tapes := "3 disponibles"
	if g != null:
		var w: Dictionary = g.call("weapon_info")
		wname = str(w["name"])
		if w.get("melee", false):
			l1 = "Durabilidad %d" % g.knife_dur
			l2 = ""
		else:
			l1 = "Cargador %d/%d" % [int(g.mags.get(g.weapon, 0)), int(w["mag"])]
			l2 = "Reserva %d" % g.count_item(str(w["ammo"]))
		where = g.location
		tapes = "%d disponibles" % g.tapes
	d_text("Arma equipada", 52, 204, 11, C_MUTED)
	d_text(wname, 52, 222, 12, C_TEXT)
	d_text(l1, 52, 238, 11, C_SOFT)
	d_text(l2, 52, 253, 11, C_SOFT)
	d_text("%s / %s cambiar" % [btn("weapon_prev"), btn("weapon_next")] if using_pad() else "[1] [2] [3] cambiar", 52, 268, 10, C_MUTED)
	d_text("Ubicación", 52, 288, 11, C_MUTED)
	d_text(where, 52, 304, 12, C_TEXT)
	d_text("Cintas", 52, 332, 11, C_MUTED)
	d_text(tapes, 52, 350, 12, C_TEXT)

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
		if i == combine_src:
			d_frame(x, y, 62, 62, C_AMBER, 2.0)
		elif i == selected:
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
	elif examining:
		d_text(sel["name"], 440, 122, 14, C_HI)
		d_text("Examinando", 440, 142, 11, C_AMBER)
		d_rect(372, 166, 252, 112, C_BG)
		d_frame(372, 166, 252, 112, C_LINE)
		var ang: float = sin(_t * 1.4) * 0.5
		draw_set_transform(_off + Vector2(498, 222) * _sc, ang, Vector2(_sc, _sc) * 2.8)
		_icon(sel["icon"], 0, 0, sel["col"])
		_apply()
	else:
		_icon(sel["icon"], 400, 128, sel["col"])
		d_text(sel["name"], 440, 122, 14, C_HI)
		d_text(sel["type"], 440, 142, 11, C_MUTED)
		for i in mini(sel["desc"].size(), 3):
			d_text(sel["desc"][i], 372, 184 + i * 16, 12, C_TEXT)
		for i in mini(sel["long"].size(), 2):
			d_text(sel["long"][i], 372, 238 + i * 16, 12, C_SOFT)
	d_text(msg, 372, 276, 11, C_AMBER)
	var combining: bool = combine_src >= 0
	_button(372, 290, "Examinar [V]", examining)
	_button(508, 290, "Usar", not combining)
	_button(372, 324, "Combinar [C]", combining)
	_button(508, 324, "Descartar [X]")
	d_hint([["nav", "mover"], ["confirm", "usar"], ["tabs", "armas"], ["cancel", "volver"]])
