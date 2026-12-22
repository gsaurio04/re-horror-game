class_name SDScreenChest
extends SDScreen
## Baúl de objetos (estilo Resident Evil clásico), siguiendo el diseño de assets/ui/screens/baul.jpeg.
## Dos paneles de casillas (Mochila 2x4 y Baúl 4x4) + panel de detalle con botones a la derecha.
##   Flechas: mover · Enter: guardar / sacar · ←/→ o C: cambiar panel · V: examinar · Esc: cerrar

const Data = preload("res://scripts/data.gd")

const MOCHILA_SLOTS := 8
const BAUL_SLOTS := 16
const CELL := 56.0        # tamaño de casilla
const GAP := 6.0          # separación entre casillas

var items: Array = []        # mochila (8 casillas)
var chest_items: Array = []  # baúl (16 casillas)
var msg: String = ""
var selected_inv: int = 0
var selected_chest: int = 0
var active_panel: int = 0    # 0 = mochila, 1 = baúl
var examining: bool = false


func _setup() -> void:
	menu_count = MOCHILA_SLOTS
	if live():
		game().inventory_changed.connect(_rebuild)
		game().chest_inventory_changed.connect(_rebuild)
		_rebuild()


func _rebuild() -> void:
	var g = game()
	items = []
	for i in MOCHILA_SLOTS:
		items.append(g.inventory[i] if i < g.inventory.size() else null)
	chest_items = []
	for i in BAUL_SLOTS:
		chest_items.append(g.chest_inventory[i] if i < g.chest_inventory.size() else null)
	queue_redraw()


func _count_used(arr: Array) -> int:
	var n: int = 0
	for it in arr:
		if it != null:
			n += 1
	return n


# ---------------------------------------------------------------- Entrada

func _on_move(dx: int, dy: int) -> void:
	examining = false
	if dx != 0:
		active_panel = 1 - active_panel
		msg = ""
	elif dy != 0:
		if active_panel == 0:
			var col: int = clampi(selected_inv % 2 + dx, 0, 1)
			var row: int = clampi(floori(selected_inv / 2.0) + dy, 0, 3)
			selected_inv = row * 2 + col
		else:
			var col: int = clampi(selected_chest % 4 + dx, 0, 3)
			var row: int = clampi(floori(selected_chest / 4.0) + dy, 0, 3)
			selected_chest = row * 4 + col
	queue_redraw()


func _on_accept() -> void:
	if active_panel == 0:
		_store_selected()
	else:
		_take_selected()
	queue_redraw()


func _on_back() -> void:
	request("baul_cancel")


func _gui_input(event: InputEvent) -> void:
	if _subscreen != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C:
				active_panel = 1 - active_panel
				examining = false
				msg = ""
				accept_event()
				queue_redraw()
				return
			KEY_V:
				examining = not examining
				accept_event()
				queue_redraw()
				return
	super._gui_input(event)


## Guarda un objeto del inventario (Mochila -> Baúl).
func _store_selected() -> void:
	var g = game()
	var item = items[selected_inv]
	if item == null:
		msg = "No hay objeto en esa casilla."
		return
	if not g.chest_store(item["id"], item["count"]):
		msg = "No se pudo guardar. Revisa la mochila."
		return
	msg = "Guardado: " + str(g.item_info(item["id"])["name"])


## Saca un objeto del baúl al inventario (Baúl -> Mochila).
func _take_selected() -> void:
	var g = game()
	var item = chest_items[selected_chest]
	if item == null:
		msg = "El baúl está vacío en esa casilla."
		return
	if not g.chest_take(item["id"], item["count"]):
		if g.count_item(item["id"]) >= g.INVENTORY_SLOTS:
			msg = "La mochila está llena."
		else:
			msg = "No se pudo recuperar el objeto."
		return
	msg = "Recuperado: " + str(g.item_info(item["id"])["name"])


# ---------------------------------------------------------------- Iconos

func _quad(p0: Vector2, p1: Vector2, p2: Vector2, n: int = 10) -> Array:
	var out: Array = []
	for i in range(n + 1):
		var t: float = float(i) / n
		var q: Vector2 = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		out.append(q.x)
		out.append(q.y)
	return out


func _icon_kind(id: String, type: String) -> String:
	match type:
		"key":
			return "key"
		"ammo":
			return "ammo"
		"heal":
			return "leaf" if id == "salvia" else "kit"
	if id.begins_with("retrato_a"):
		return "portrait_l"
	if id.begins_with("retrato_b"):
		return "portrait_r"
	if id.begins_with("retrato_completo"):
		return "portrait"
	return "note"


func _icon(kind: String, cx: float, cy: float, col: Color) -> void:
	match kind:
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
		"kit":
			d_rect(cx - 13, cy - 10, 26, 20, col)
			d_rect(cx - 3, cy - 7, 6, 14, C_BG)
			d_rect(cx - 7, cy - 3, 14, 6, C_BG)
		"portrait":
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


func _portrait_half(cx: float, cy: float, col: Color, mx: float) -> void:
	var pts: Array = [-13, -16, 0, -16, 2, -10, -1, -4, 3, 2, 0, 8, 2, 13, 0, 16, -13, 16, -13, -16]
	var out: Array = []
	for i in range(0, pts.size(), 2):
		out.append(cx + mx * float(pts[i]))
		out.append(cy + float(pts[i + 1]))
	d_polyline(out, col, 1.8)
	var head: Array = []
	for k in 7:
		var ang: float = PI * 0.5 + PI * float(k) / 6.0
		head.append(cx + mx * (1.5 + cos(ang) * 5.0))
		head.append(cy - 6.0 + sin(ang) * 5.0)
	d_poly(head, col)
	d_poly([cx - mx * 9.0, cy + 6, cx - mx * 8.0, cy + 1, cx - mx * 4.0, cy - 1, cx + mx * 1.5, cy - 1, cx + mx * 1.5, cy + 6], col)


# ---------------------------------------------------------------- Dibujo

func _draw_slot(it, x: float, y: float, selected: bool) -> void:
	d_rect(x, y, CELL, CELL, ca(C_RED_D, 0.4) if selected else C_PANEL)
	d_frame(x, y, CELL, CELL, C_RED if selected else Color("#4a5a54"), 1.5 if selected else 1.0)
	if it == null:
		return
	var id: String = str(it["id"])
	var info: Dictionary = Data.items().get(id, {"name": id, "type": "misc"})
	var col: Color = C_RED if selected else C_TEXT
	# nombre arriba (hasta 2 líneas)
	var lines: Array = wrap_lines(str(info.get("name", id)), 11)
	for l in mini(lines.size(), 2):
		d_text(lines[l], x + 4, y + 13 + l * 11, 9, C_SOFT)
	# cantidad
	if int(it.get("count", 1)) > 1:
		d_text(str(int(it["count"])), x + CELL - 5, y + 15, 10, col, A_R)
	# icono
	_icon(_icon_kind(id, str(info.get("type", ""))), x + CELL * 0.5, y + CELL * 0.62, col)


func _draw_grid(slots: Array, x0: float, y0: float, cols: int, sel: int, active: bool) -> void:
	for i in slots.size():
		var cx: float = x0 + (i % cols) * (CELL + GAP)
		var cy: float = y0 + floori(i / cols) * (CELL + GAP)
		_draw_slot(slots[i], cx, cy, active and i == sel)


func _button(x: float, y: float, w: float, h: float, label: String, primary: bool) -> void:
	if primary:
		d_rect(x, y, w, h, ca(C_RED_D, 0.45))
		d_frame(x, y, w, h, C_RED)
		d_text(label, x + w * 0.5, y + h * 0.5 + 5, 11, C_HI, A_C)
	else:
		d_rect(x, y, w, h, C_PANEL)
		d_frame(x, y, w, h, Color("#4a5a54"))
		d_text(label, x + w * 0.5, y + h * 0.5 + 5, 10, C_SOFT, A_C)


func _draw_detail() -> void:
	var px: float = 495.0
	var py: float = 100.0
	var pw: float = 165.0
	var ph: float = 275.0
	d_rect(px, py, pw, ph, C_PANEL)
	d_frame(px, py, pw, ph, C_LINE)

	var it = items[selected_inv] if active_panel == 0 else chest_items[selected_chest]
	if it == null:
		d_text("Casilla vacía", px + 12, py + 22, 13, C_HI)
		d_text("Sin objeto", px + 12, py + 42, 10, C_MUTED)
		d_text("Elige un objeto", px + 12, py + 76, 10, C_SOFT)
		return

	var id: String = str(it["id"])
	var info: Dictionary = Data.items().get(id, {"name": id, "type": "misc", "desc": "", "long": ""})

	# icono en caja
	var bx: float = px + 12.0
	var by: float = py + 14.0
	d_rect(bx, by, 52, 52, C_BG)
	d_frame(bx, by, 52, 52, C_LINE)
	_icon(_icon_kind(id, str(info.get("type", ""))), bx + 26, by + 26, C_RED)

	# nombre y tipo
	var nx: float = bx + 62.0
	var name_lines: Array = wrap_lines(str(info.get("name", id)), 13)
	for l in mini(name_lines.size(), 2):
		d_text(name_lines[l], nx, py + 24 + l * 17, 13, C_HI, A_L, true)
	d_text(str(info.get("type", "")), nx, py + 60, 10, C_MUTED)

	# descripción (examinar muestra el texto largo)
	var desc: String = str(info.get("long", "") if examining else info.get("desc", ""))
	if desc == "":
		desc = str(info.get("desc", ""))
	var dlines: Array = wrap_lines(desc, 27)
	for l in mini(dlines.size(), 6):
		d_text(dlines[l], px + 12, py + 98 + l * 15, 10, C_TEXT)

	# botones
	_button(px + 12, py + 196, pw - 24, 26, "Guardar en baúl" if active_panel == 0 else "Sacar del baúl", true)
	_button(px + 12, py + 226, pw - 24, 22, "Examinar", false)
	_button(px + 12, py + 252, pw - 24, 22, "Combinar", false)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)

	# título y subtítulo
	d_title("Baúl", 40, 42, 28, C_TEXT, A_L, 1.0)
	d_text("Almacenamiento de objetos", 40, 70, 13, C_RED)
	d_rect(40, 80, 600, 1.5, C_RED_D)

	# Mochila
	d_text("Mochila · %d/%d" % [_count_used(items), MOCHILA_SLOTS], 45, 96, 12, C_HI if active_panel == 0 else C_MUTED)
	_draw_grid(items, 45, 110, 2, selected_inv, active_panel == 0)

	# Baúl
	d_text("Baúl · %d/%d" % [_count_used(chest_items), BAUL_SLOTS], 235, 96, 12, C_HI if active_panel == 1 else C_MUTED)
	_draw_grid(chest_items, 235, 110, 4, selected_chest, active_panel == 1)

	# Panel de detalle
	_draw_detail()

	# mensaje
	if msg != "":
		d_text(msg, 45, 362, 11, C_AMBER)

	# ayuda inferior
	var h := hint_text([["nav", "mover"], ["confirm", "guardar / sacar"]]) + " · C: cambiar panel · V: examinar · %s: cerrar" % btn("cancel")
	d_text(h, 40, 384, 11, C_MUTED)
