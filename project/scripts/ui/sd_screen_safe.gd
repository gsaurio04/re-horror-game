class_name SDScreenSafe
extends SDScreen
## Caja fuerte de cuatro cifras. Izquierda/derecha: cambiar de cifra · Arriba/abajo: subir o bajar el número
## · 0-9: escribir · Enter / A: probar · Esc / B: salir. Si acierta pide "safe_open" y si sale pide "safe_cancel".

const Data = preload("res://scripts/data.gd")

var safe_id: String = ""
var digits: Array = [0, 0, 0, 0]
var cursor: int = 0
var msg: String = ""
var msg_bad: bool = false
var shake: float = 0.0
var _done: bool = false


func _setup() -> void:
	menu_count = 0


func _process(delta: float) -> void:
	super._process(delta)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		queue_redraw()


func _on_move(dx: int, dy: int) -> void:
	if _done:
		return
	if dx != 0:
		cursor = clampi(cursor + dx, 0, 3)
	if dy != 0:
		digits[cursor] = posmod(int(digits[cursor]) - dy, 10)
	msg = ""


func _on_accept() -> void:
	if _done:
		return
	var code: String = ""
	for d in digits:
		code += str(d)
	if code == Data.code_for(safe_id):
		_done = true
		msg = "Clic. Se abre."
		msg_bad = false
		request("safe_open", safe_id)
	else:
		shake = 0.4
		msg = "Nada. La combinación no es correcta."
		msg_bad = true
		var g = game()
		if g != null:
			g.sfx("door_locked")


func _on_back() -> void:
	if _done:
		return
	request("safe_cancel", safe_id)


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo and _subscreen == null:
		var k: int = event.keycode
		var n: int = -1
		if k >= KEY_0 and k <= KEY_9:
			n = k - KEY_0
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			n = k - KEY_KP_0
		if n >= 0:
			digits[cursor] = n
			cursor = mini(cursor + 1, 3)
			msg = ""
			accept_event()
			queue_redraw()
			return
		if k == KEY_BACKSPACE:
			cursor = maxi(cursor - 1, 0)
			digits[cursor] = 0
			msg = ""
			accept_event()
			queue_redraw()
			return
	super._gui_input(event)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_rect(0, 0, 680, 400, ca(C_DEEP, 0.55))

	d_title("Cerradura" if safe_id.begins_with("d_") else "Caja fuerte", 48, 80, 40)
	d_rect(48, 92, 120, 1.5, C_RED_D)
	d_text("Combinación de cuatro cifras", 48, 114, 13, C_SOFT)

	# Puerta de acero con la cerradura
	var px: float = 150.0
	var py: float = 140.0
	var pw: float = 380.0
	var ph: float = 190.0
	d_rect(px, py, pw, ph, C_PANEL)
	d_frame(px, py, pw, ph, C_LINE, 2.0)
	d_frame(px + 8, py + 8, pw - 16, ph - 16, ca(C_LINE, 0.6), 1.0)

	# Cifras
	var box_w: float = 56.0
	var box_h: float = 74.0
	var gap: float = 16.0
	var total: float = 4.0 * box_w + 3.0 * gap
	var x0: float = 340.0 - total * 0.5
	var y0: float = py + 56.0
	var off: float = sin(shake * 60.0) * 6.0 * (shake / 0.4) if shake > 0.0 else 0.0
	for i in 4:
		var bx: float = x0 + i * (box_w + gap) + off
		var sel: bool = i == cursor and not _done
		d_rect(bx, y0, box_w, box_h, C_DEEP)
		d_frame(bx, y0, box_w, box_h, C_AMBER if sel else C_LINE, 2.0 if sel else 1.0)
		d_text(str(digits[i]), bx + box_w * 0.5, y0 + 52.0, 42, C_HI if sel else C_TEXT, A_C)
		if sel:
			d_text("▲", bx + box_w * 0.5, y0 - 8.0, 12, C_AMBER, A_C)
			d_text("▼", bx + box_w * 0.5, y0 + box_h + 18.0, 12, C_AMBER, A_C)

	# Mensaje
	if msg != "":
		d_text(msg, 340, 362, 14, C_RED if msg_bad else C_GREEN, A_C)
	else:
		d_text("Escribe los números o usa las flechas.", 340, 362, 12, C_MUTED, A_C)

	d_hint([["navh", "cifra"], ["navv", "número"], ["confirm", "probar"], ["cancel", "salir"]], 48)
