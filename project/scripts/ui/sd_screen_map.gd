class_name SDScreenMap
extends SDScreen
## Mapa. Flechas izquierda/derecha para cambiar de planta.

var floor_idx: int = 0
var world_ref = null # nodo del mundo (rooms, doors, player); null = mapa de ejemplo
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


func _paint_demo() -> void:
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


func _paint_live() -> void:
	var g = game()
	var rooms: Dictionary = world_ref.rooms
	var doors: Dictionary = world_ref.doors
	var known: Dictionary = {}
	for id in rooms:
		if g.flag("visited:" + id):
			known[id] = "visited"
	for dd in doors.values():
		var a: String = dd.room_a
		var b: String = dd.room_b
		if known.get(a, "") == "visited" and b != "" and not known.has(b):
			known[b] = "adjacent"
		if known.get(b, "") == "visited" and a != "" and not known.has(a):
			known[a] = "adjacent"
	for id in known:
		var r: Dictionary = rooms[id]
		var rc: Rect2 = r["map"]
		var kind := "done"
		if known[id] == "adjacent":
			kind = "unknown"
			for dd in doors.values():
				if (dd.room_a == id or dd.room_b == id) and not dd.is_open and dd.lock != "" and dd.lock != "bloqueada":
					kind = "locked"
		if id == world_ref.current_room:
			d_rect(rc.position.x, rc.position.y, rc.size.x, rc.size.y, Color("#162630"))
			d_frame(rc.position.x, rc.position.y, rc.size.x, rc.size.y, C_RED, 2.0)
			d_text(str(r["name"]), rc.position.x + rc.size.x / 2, rc.position.y + rc.size.y / 2 + 4, 10, C_TEXT, A_C)
		else:
			_room(rc.position.x, rc.position.y, rc.size.x, rc.size.y, str(r["name"]) if kind != "unknown" else "?", kind)
		if known[id] == "visited" and world_ref.items_left_in(id) > 0:
			d_disc(rc.position.x + 10, rc.position.y + rc.size.y - 10, 4, C_GREEN)
	for ddef in preload("res://scripts/data.gd").doors():
		var dd2 = doors[ddef["id"]]
		var seen: bool = known.get(dd2.room_a, "") == "visited" or known.get(dd2.room_b, "") == "visited"
		if not seen:
			continue
		var mp: Vector2 = ddef["map"]
		var col: Color = Color("#3a4650")
		if not dd2.is_open and dd2.lock != "":
			col = C_RED
		elif dd2.is_open:
			col = Color("#8a9a94")
		d_rect(mp.x - 6, mp.y - 6, 12, 12, col)
	# Entrada y jugadora
	var vr: Rect2 = rooms["vestibulo"]["map"]
	d_text("Entrada", vr.position.x + vr.size.x / 2, vr.position.y + vr.size.y + 30, 11, C_MUTED, A_C)
	var pl = world_ref.player
	if pl != null:
		var cur: Dictionary = rooms[world_ref.room_of(pl.global_position)]
		var rc2: Rect2 = cur["map"]
		var u: float = clampf((pl.global_position.x - float(cur["x0"])) / (float(cur["x1"]) - float(cur["x0"])), 0.0, 1.0)
		var v: float = clampf((pl.global_position.z - float(cur["z0"])) / (float(cur["z1"]) - float(cur["z0"])), 0.0, 1.0)
		var c := Vector2(rc2.position.x + u * rc2.size.x, rc2.position.y + v * rc2.size.y)
		var fwd := Vector2(-sin(pl.rotation.y), -cos(pl.rotation.y))
		var side := Vector2(-fwd.y, fwd.x)
		var tri: Array = [c + fwd * 10, c - fwd * 6 + side * 6, c - fwd * 6 - side * 6]
		d_poly([tri[0].x, tri[0].y, tri[1].x, tri[1].y, tri[2].x, tri[2].y], C_TEXT)
		d_poly_outline([tri[0].x, tri[0].y, tri[1].x, tri[1].y, tri[2].x, tri[2].y], C_RED, 1.5)
	d_poly([450, 108, 446, 122, 454, 122], Color("#8a9a94"))
	d_text("N", 450, 100, 11, Color("#8a9a94"), A_C)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Mapa", 40, 52, 30, C_TEXT, A_L, 1.0)
	d_text("Planta baja", 200, 50, 13, C_HI if floor_idx == 0 else C_MUTED)
	d_text("Subsuelo", 310, 50, 13, C_HI if floor_idx == 1 else C_MUTED)
	d_rect(200 if floor_idx == 0 else 310, 56, 86 if floor_idx == 0 else 64, 1.5, C_RED)

	d_rect(40, 70, 430, 290, Color("#0c141a"))
	d_frame(40, 70, 430, 290, C_LINE)

	if floor_idx == 0:
		if world_ref != null:
			_paint_live()
		else:
			_paint_demo()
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
	var goal: Array = ["Llave de", "Biblioteca"]
	if live():
		goal = wrap_lines(game().objective_short(), 15)
	for gi in mini(goal.size(), 3):
		d_text(goal[gi], 502, 320 + gi * 15, 12, C_TEXT)
	d_hint([["navh", "cambiar planta"], ["cancel", "volver"]])
