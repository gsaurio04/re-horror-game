class_name SDScreenSave
extends SDScreen
## Guardado con cintas (modo "save") y carga de partida (modo "load").
## Flechas arriba/abajo para elegir ranura, Enter para grabar o cargar.

var mode: String = "save"
var slots: Array = []
var tapes: int = 3
var msg: String = ""
var quote: Array = ["«No sé cuánto", "tiempo me queda.", "Que alguien termine", "lo que yo no pude.»"]


func _setup() -> void:
	menu_count = 3
	selected = 1 if mode == "save" and not live() else 0
	if live():
		var g = game()
		tapes = g.tapes
		var rooms: Array = preload("res://scripts/data.gd").rooms()
		slots = []
		for i in range(1, 4):
			var d: Dictionary = g.read_slot(i)
			if d.is_empty():
				slots.append(null)
				continue
			var rname: String = str(d.get("room", ""))
			for r in rooms:
				if r["id"] == rname:
					rname = r["name"]
			var pct: float = float(d.get("hp", 100.0))
			var date: String = str(d.get("date", "")).substr(0, 10)
			slots.append({"name": "Cinta 0%d · %s" % [i, rname], "time": "%s · %s" % [time_text(float(d.get("time", 0.0))), date],
				"state": state_name(pct), "col": state_color(pct)})
		var phrases: Array = preload("res://scripts/data.gd").tape_phrases()
		quote = wrap_lines(str(phrases.pick_random()), 18)
	else:
		slots = [
			{"name": "Cinta 01 · Vestíbulo", "time": "00:35:10 · 12/10/1994", "state": "Bien", "col": C_GREEN},
			{"name": "Cinta 02 · Ala Médica", "time": "01:42:18 · 14/10/1994", "state": "Precaución", "col": C_AMBER},
			null,
		]


func _on_move(_dx: int, dy: int) -> void:
	super._on_move(_dx, dy)
	msg = ""


func _on_accept() -> void:
	if mode == "load":
		if slots[selected] == null:
			msg = "Cinta vacía."
			return
		request("load", str(selected + 1))
		return
	if tapes <= 0:
		msg = "No quedan cintas."
		return
	if not live():
		tapes -= 1
		msg = "Partida grabada."
		return
	request("save", str(selected + 1))


func _cassette(y0: float, label: String, active: bool, empty: bool) -> void:
	var stroke: Color = Color("#3a4248") if empty else (Color("#8a9a94") if active else Color("#4a5258"))
	d_rect(52, y0, 128, 64, Color("#202427") if empty else Color("#2a2e31"))
	d_frame(52, y0, 128, 64, stroke)
	d_rect(62, y0 + 6, 108, 24, Color("#2e3236") if empty else C_PAPER)
	if not empty:
		d_text(label, 116, y0 + 22, 11, C_INK, A_C)
	d_rect(86, y0 + 36, 60, 16, Color("#0a0e10"))
	d_frame(86, y0 + 36, 60, 16, stroke)
	var reel: Color = Color("#4a5258") if empty else (C_TEXT if active else Color("#8a9a94"))
	for cx in [100, 132]:
		d_disc(cx, y0 + 44, 5, Color("#1a1d20"))
		d_ring(cx, y0 + 44, 5, reel, 1.0)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Guardar partida" if mode == "save" else "Cargar partida", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	for i in 3:
		var y: float = 86 + i * 90
		var sel: bool = (i == selected)
		var s = slots[i]
		if sel:
			d_rect(40, y, 424, 80, ca(C_RED_D, 0.3))
			d_rect(40, y, 3, 80, C_RED)
		else:
			d_rect(40, y, 424, 80, C_PANEL)
			d_frame(40, y, 424, 80, C_LINE)
		if s == null:
			_cassette(y + 8, "", false, true)
			d_text("Cinta 0%d · Vacía" % (i + 1), 200, y + 26, 14, C_MUTED)
			d_text(("Nueva grabación" if mode == "save" else "Sin grabación") if sel else "Sin grabación", 200, y + 46, 12, Color("#5a6a64"))
		else:
			_cassette(y + 8, "Cinta 0%d" % (i + 1), sel, false)
			d_text(s["name"], 200, y + 26, 14, C_HI if sel else C_SOFT)
			d_text(s["time"], 200, y + 46, 12, Color("#b8a99a") if sel else C_MUTED)
			d_text(s["state"], 200, y + 66, 12, s["col"])
			if sel:
				d_text("Sobrescribir", 450, y + 66, 11, Color("#d9a59f"), A_R)

	# Panel derecho
	d_rect(480, 86, 160, 260, C_PANEL)
	d_frame(480, 86, 160, 260, C_LINE)
	d_text("Cintas disponibles" if mode == "save" else "Partidas grabadas", 494, 110, 11, C_MUTED)
	d_text(str(tapes) if mode == "save" else str(slots.count(null) * -1 + 3), 494, 152, 40, C_TEXT, A_L, true)
	d_text("Grabar usa 1 cinta." if mode == "save" else "Elige una cinta.", 494, 174, 11, C_SOFT)
	d_rect(494, 190, 132, 0.5, C_LINE)
	d_text("Elena grabó", 494, 212, 11, C_MUTED)
	for i in mini(quote.size(), 5):
		d_text(quote[i], 494, 236 + i * 18, 12, C_TEXT)
	d_text(msg, 494, 330, 11, C_AMBER)
	d_hint([["confirm", "grabar (usa 1 cinta)" if mode == "save" else "cargar"], ["cancel", "cancelar"]])
