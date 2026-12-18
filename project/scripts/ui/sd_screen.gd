class_name SDScreen
extends Control
## Base de todas las pantallas de San Dimas.
## Dibuja sobre un lienzo de diseño de 680x400 y lo escala a la ventana,
## manteniendo la proporción. Las pantallas hijas solo sobrescriben _paint().

## Una pantalla pide algo a quien la use (Main): "new_game", "load" (arg = ranura), "save", "resume", "to_menu"...
signal action(action_name: String, arg: String)

const DESIGN := Vector2(680, 400)
const A_L := 0
const A_C := 1
const A_R := 2
const STICK_DEADZONE := 0.55

# Paleta
const C_DEEP := Color("#05080b")
const C_BG := Color("#0a0f14")
const C_PANEL := Color("#0e161d")
const C_LINE := Color("#2a3a34")
const C_TEXT := Color("#d9d2c0")
const C_HI := Color("#efe8d6")
const C_SOFT := Color("#9aa59f")
const C_MUTED := Color("#6f7c76")
const C_RED := Color("#b83a30")
const C_RED_D := Color("#8a2b25")
const C_AMBER := Color("#c9a24a")
const C_GREEN := Color("#5fa35f")
const C_PAPER := Color("#d8cfa8")
const C_INK := Color("#2b2318")

var font_mono: Font
var font_serif: Font
var selected: int = 0
var menu_count: int = 0
var _sc: float = 1.0
var _off: Vector2 = Vector2.ZERO
var _pad_toast: String = ""
var _pad_toast_timer: float = 0.0
var _pad_axis_cooldown: float = 0.0
var is_sub: bool = false # abierta desde otra pantalla (Opciones, Extras, Cargar...): al volver solo se cierra
var transparent: bool = false # el HUD no pinta fondo
var _subscreen: SDScreen = null

## true = el modo demostración (ui_demo.tscn) usa datos de ejemplo en lugar del juego real.
static var demo_mode: bool = false

# ---- Dispositivo de entrada (compartido por TODAS las pantallas) ----
## 0 = automático (según el último dispositivo usado), 1 = siempre teclado, 2 = siempre mando.
static var prompt_override: int = 0
static var _pad_active: bool = false
static var _pad_device: int = 0
static var _device_ready: bool = false

const KB_LABELS := {
	"confirm": "Enter", "cancel": "Esc", "nav": "Flechas", "navh": "←→", "navv": "↑↓",
	"prev": "Q", "next": "E", "tabs": "Q / E", "map": "M", "inv": "Tab",
	"aim": "Ctrl", "run": "Shift", "pause": "Esc", "interact": "E",
	"shoot": "Espacio", "reload": "R", "weapon_prev": "Z", "weapon_next": "X",
}
const PAD_LABELS := {
	"xbox": {
		"confirm": "A", "cancel": "B", "nav": "D-pad", "navh": "D-pad ←→", "navv": "D-pad ↑↓",
		"prev": "LB", "next": "RB", "tabs": "LB / RB", "map": "Back", "inv": "Y",
		"aim": "LT", "run": "B", "pause": "Start", "interact": "A",
		"shoot": "RT", "reload": "X", "weapon_prev": "LB", "weapon_next": "RB",
	},
	"ps": {
		"confirm": "Cruz", "cancel": "Círculo", "nav": "D-pad", "navh": "D-pad ←→", "navv": "D-pad ↑↓",
		"prev": "L1", "next": "R1", "tabs": "L1 / R1", "map": "Share", "inv": "Triángulo",
		"aim": "L2", "run": "Círculo", "pause": "Options", "interact": "Cruz",
		"shoot": "R2", "reload": "Cuadrado", "weapon_prev": "L1", "weapon_next": "R1",
	},
	"nintendo": {
		"confirm": "B", "cancel": "A", "nav": "Cruceta", "navh": "Cruceta ←→", "navv": "Cruceta ↑↓",
		"prev": "L", "next": "R", "tabs": "L / R", "map": "-", "inv": "X",
		"aim": "ZL", "run": "A", "pause": "+", "interact": "B",
		"shoot": "ZR", "reload": "Y", "weapon_prev": "L", "weapon_next": "R",
	},
}


func _ready() -> void:
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	font_mono = mono
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "DejaVu Serif", "Liberation Serif", "serif"])
	font_serif = serif
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	set_process(true)
	resized.connect(queue_redraw)
	_init_device()
	if not Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.connect(_on_joy_changed)
	_setup()
	if not transparent:
		add_to_group("sd_menu") # el cambio de arma con L1 / R1 se ignora mientras haya un menú abierto
	if focus_mode != Control.FOCUS_NONE:
		grab_focus()
	queue_redraw()


func _process(delta: float) -> void:
	if _pad_axis_cooldown > 0.0:
		_pad_axis_cooldown = maxf(0.0, _pad_axis_cooldown - delta)
	if _pad_toast_timer > 0.0:
		_pad_toast_timer = maxf(0.0, _pad_toast_timer - delta)
		if _pad_toast_timer <= 0.0:
			_pad_toast = ""
			queue_redraw()


# ---- Para sobrescribir en cada pantalla ----
func _setup() -> void:
	pass


func _paint() -> void:
	pass


func _on_move(_dx: int, dy: int) -> void:
	if menu_count > 0 and dy != 0:
		selected = posmod(selected + dy, menu_count)


func _on_accept() -> void:
	pass


## Por defecto: si es una subpantalla se cierra; si no, pide volver al juego.
func _on_back() -> void:
	if is_sub:
		queue_free()
	else:
		request("resume")


func request(action_name: String, arg: String = "") -> void:
	action.emit(action_name, arg)


## Objeto Game (autoload) si existe y no estamos en modo demostración; si no, null.
func game():
	if demo_mode:
		return null
	return get_node_or_null("/root/Game")


func live() -> bool:
	return game() != null


func _open_subscreen(screen: SDScreen) -> void:
	if _subscreen != null:
		return
	_subscreen = screen
	screen.is_sub = true
	screen.action.connect(_bubble_action)
	add_child(_subscreen)
	_subscreen.tree_exited.connect(_on_subscreen_closed, CONNECT_ONE_SHOT)
	_subscreen.grab_focus()


func _bubble_action(action_name: String, arg: String) -> void:
	action.emit(action_name, arg)


func _on_subscreen_closed() -> void:
	_subscreen = null
	if not is_inside_tree() or is_queued_for_deletion():
		return
	grab_focus()
	queue_redraw()


# ---- Utilidades de texto y estado ----
static func wrap_lines(text: String, max_chars: int) -> Array:
	var out: Array = []
	for para in text.split("\n"):
		var line: String = ""
		for word in para.split(" "):
			if line == "":
				line = word
			elif line.length() + 1 + word.length() <= max_chars:
				line += " " + word
			else:
				out.append(line)
				line = word
		out.append(line)
	return out


static func time_text(secs: float) -> String:
	var t: int = int(secs)
	return "%02d:%02d:%02d" % [t / 3600, (t / 60) % 60, t % 60]


static func state_name(pct: float) -> String:
	if pct > 70.0:
		return "Bien"
	if pct > 35.0:
		return "Precaución"
	return "Peligro"


static func state_color(pct: float) -> Color:
	if pct > 70.0:
		return C_GREEN
	if pct > 35.0:
		return C_AMBER
	return C_RED


# ---- Detección de teclado / mando ----
static func _init_device() -> void:
	if _device_ready:
		return
	_device_ready = true
	var pads: Array = Input.get_connected_joypads()
	_pad_active = not pads.is_empty()
	if _pad_active:
		_pad_device = pads[0]


## Se conecta o desconecta un mando: cambia solo a mando al conectar, vuelve a teclado al quitar el último.
func _on_joy_changed(device: int, connected: bool) -> void:
	var pad_label: String = Input.get_joy_name(device).strip_edges()
	if pad_label == "":
		pad_label = "Mando %d" % (device + 1)
	if connected:
		_pad_active = true
		_pad_device = device
		_pad_toast = "Mando conectado: %s" % pad_label
	else:
		_pad_active = not Input.get_connected_joypads().is_empty()
		_pad_toast = "Mando desconectado: %s" % pad_label
	_pad_toast_timer = 3.5
	queue_redraw()


## Cambia de dispositivo según lo último que el jugador tocó (tecla o mando).
func _input(event: InputEvent) -> void:
	var was: bool = _pad_active
	if event is InputEventKey and event.pressed:
		_pad_active = false
	elif event is InputEventJoypadButton and event.pressed:
		_pad_active = true
		_pad_device = event.device
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
		_pad_active = true
		_pad_device = event.device
	if was != _pad_active:
		queue_redraw()


static func using_pad() -> bool:
	if prompt_override == 1:
		return false
	if prompt_override == 2:
		return true
	return _pad_active


static func _pad_family() -> String:
	var n: String = Input.get_joy_name(_pad_device).to_lower()
	for k in ["playstation", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
		if k in n:
			return "ps"
	for k in ["nintendo", "switch", "joy-con", "pro controller"]:
		if k in n:
			return "nintendo"
	return "xbox"


static func pad_name() -> String:
	if using_pad():
		var n: String = Input.get_joy_name(_pad_device)
		return n if n != "" else "Mando"
	return "Teclado"


## Nombre del botón/tecla para una acción lógica, según el dispositivo activo.
static func btn(key: String) -> String:
	var live: String = SDControls.label_for_logical(key, using_pad(), _pad_family() if using_pad() else "")
	if live != "":
		return live
	if using_pad():
		var fam: Dictionary = PAD_LABELS[_pad_family()]
		return str(fam.get(key, key))
	return str(KB_LABELS.get(key, key))


## Une pares [acción, texto]: "Enter: seleccionar · Esc: volver" o "A: seleccionar · B: volver".
static func hint_text(pairs: Array) -> String:
	var parts := PackedStringArray()
	for p in pairs:
		parts.append("%s: %s" % [btn(p[0]), p[1]])
	return " · ".join(parts)


# ---- Motor de dibujo ----
func _draw() -> void:
	_sc = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	_off = (size - DESIGN * _sc) * 0.5
	if not transparent:
		draw_rect(Rect2(Vector2.ZERO, size), C_DEEP)
	_apply()
	_paint()
	_draw_pad_toast()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _apply() -> void:
	draw_set_transform(_off, 0.0, Vector2(_sc, _sc))


func _draw_pad_toast() -> void:
	if _pad_toast == "":
		return
	var box_w: float = 290.0
	var box_h: float = 24.0
	var bx: float = 680.0 - box_w - 20.0
	var by: float = 16.0
	d_rect(bx, by, box_w, box_h, ca(C_PANEL, 0.95))
	d_frame(bx, by, box_w, box_h, C_AMBER, 1.0)
	d_text(_pad_toast, bx + 10.0, by + 16.0, 11, C_HI, A_L)


func _gui_input(event: InputEvent) -> void:
	if _subscreen != null:
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A:
				_on_accept()
			JOY_BUTTON_B:
				_on_back()
			JOY_BUTTON_DPAD_UP:
				_on_move(0, -1)
			JOY_BUTTON_DPAD_DOWN:
				_on_move(0, 1)
			JOY_BUTTON_DPAD_LEFT:
				_on_move(-1, 0)
			JOY_BUTTON_DPAD_RIGHT:
				_on_move(1, 0)
			_:
				return
		accept_event()
		queue_redraw()
		return

	if event is InputEventJoypadMotion:
		if _pad_axis_cooldown > 0.0:
			return # espera entre pasos del stick
		if event.axis == JOY_AXIS_LEFT_Y:
			if event.axis_value < -STICK_DEADZONE:
				_pad_axis_cooldown = 0.18
				_on_move(0, -1)
				accept_event()
				queue_redraw()
				return
			elif event.axis_value > STICK_DEADZONE:
				_pad_axis_cooldown = 0.18
				_on_move(0, 1)
				accept_event()
				queue_redraw()
				return
		elif event.axis == JOY_AXIS_LEFT_X:
			if event.axis_value < -STICK_DEADZONE:
				_pad_axis_cooldown = 0.18
				_on_move(-1, 0)
				accept_event()
				queue_redraw()
				return
			elif event.axis_value > STICK_DEADZONE:
				_pad_axis_cooldown = 0.18
				_on_move(1, 0)
				accept_event()
				queue_redraw()
				return
		return # el stick solo navega por el bloque de arriba

	if event.is_action_pressed("ui_accept"):
		_on_accept()
	elif event.is_action_pressed("ui_left"):
		_on_move(-1, 0)
	elif event.is_action_pressed("ui_right"):
		_on_move(1, 0)
	elif event.is_action_pressed("ui_up"):
		_on_move(0, -1)
	elif event.is_action_pressed("ui_down"):
		_on_move(0, 1)
	elif event.is_action_pressed("ui_cancel"):
		_on_back()
	else:
		return
	accept_event()
	queue_redraw()


# ---- Utilidades de dibujo (coordenadas de diseño 680x400) ----
func ca(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size() - 1, 2):
		out.append(Vector2(a[i], a[i + 1]))
	return out


func d_rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func d_frame(x: float, y: float, w: float, h: float, c: Color, wd: float = 1.0) -> void:
	draw_rect(Rect2(x, y, w, h), c, false, wd)


func d_poly(a: Array, c: Color) -> void:
	draw_colored_polygon(_pts(a), c)


func d_poly_outline(a: Array, c: Color, wd: float = 1.0) -> void:
	var p := _pts(a)
	p.append(p[0])
	draw_polyline(p, c, wd, true)


func d_polyline(a: Array, c: Color, wd: float = 1.0) -> void:
	draw_polyline(_pts(a), c, wd, true)


func d_line(x1: float, y1: float, x2: float, y2: float, c: Color, wd: float = 1.0) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), c, wd, true)


func d_disc(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(Vector2(x, y), r, c)


func d_ring(x: float, y: float, r: float, c: Color, wd: float = 1.0) -> void:
	draw_arc(Vector2(x, y), r, 0.0, TAU, 40, c, wd, true)


func d_ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	var p := PackedVector2Array()
	for i in 32:
		var a: float = TAU * i / 32.0
		p.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	draw_colored_polygon(p, c)


func d_dashed_frame(x: float, y: float, w: float, h: float, c: Color, wd: float = 1.0, dash: float = 5.0) -> void:
	draw_dashed_line(Vector2(x, y), Vector2(x + w, y), c, wd, dash)
	draw_dashed_line(Vector2(x + w, y), Vector2(x + w, y + h), c, wd, dash)
	draw_dashed_line(Vector2(x + w, y + h), Vector2(x, y + h), c, wd, dash)
	draw_dashed_line(Vector2(x, y + h), Vector2(x, y), c, wd, dash)


func _text_width(s: String, fs: int, f: Font, spacing: float) -> float:
	if spacing == 0.0:
		return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / _sc
	var w: float = 0.0
	for i in s.length():
		w += f.get_string_size(s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / _sc + spacing
	return w - spacing


## Texto nítido: se dibuja al tamaño real de pantalla, no escalado.
func d_text(s: String, x: float, y: float, font_size: float, c: Color, align: int = A_L, serif: bool = false, spacing: float = 0.0) -> void:
	if s == "":
		return
	var f: Font = font_serif if serif else font_mono
	var fs: int = maxi(1, int(round(font_size * _sc)))
	var w: float = _text_width(s, fs, f, spacing)
	var ox: float = x
	if align == A_C:
		ox = x - w * 0.5
	elif align == A_R:
		ox = x - w
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if spacing == 0.0:
		draw_string(f, Vector2(ox, y) * _sc + _off, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	else:
		var cx: float = ox
		for i in s.length():
			var ch: String = s[i]
			draw_string(f, Vector2(cx, y) * _sc + _off, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
			cx += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / _sc + spacing
	_apply()


## Título con el efecto de "impresión corrida" (copia roja desplazada).
func d_title(s: String, x: float, y: float, font_size: float, c: Color = C_TEXT, align: int = A_L, spacing: float = 2.0) -> void:
	d_text(s, x + 1.5, y + 1.5, font_size, ca(C_RED_D, 0.6), align, true, spacing)
	d_text(s, x, y, font_size, c, align, true, spacing)


## Línea de ayuda inferior que cambia sola entre teclado y mando.
func d_hint(pairs: Array, x: float = 40.0, align: int = A_L, y: float = 384.0) -> void:
	d_text(hint_text(pairs), x, y, 11, C_MUTED, align)


## Lista vertical numerada con la opción seleccionada resaltada.
func d_menu(items: Array, x: float, y0: float, step: float, band_w: float, label_size: float = 16.0, band_h: float = 28.0, disabled: Array = []) -> void:
	for i in items.size():
		var y: float = y0 + i * step
		var sel: bool = (i == selected)
		if sel:
			d_rect(x, y, band_w, band_h, ca(C_RED_D, 0.3))
			d_rect(x, y, 3, band_h, C_RED)
		var base: float = y + band_h * 0.5 + 6.0
		var off: bool = disabled.has(i)
		d_text("%02d" % (i + 1), x + 14, base - 1, 12, C_RED if sel and not off else C_MUTED)
		d_text(items[i], x + 44, base, label_size, C_MUTED if off else (C_HI if sel else C_SOFT))
