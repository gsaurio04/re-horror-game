class_name SDScreenOptions
extends SDScreen
## Pantalla de opciones: Sonido, Controles, Asignación (teclado y mando) y Pantalla.

const TABS := ["Sonido", "Controles", "Asignación", "Pantalla"]
const PROMPT_MODES := ["Automático", "Teclado", "Mando"]
const SAVE_PATH := "user://settings.cfg"

var tab: int = 0
var _snapshot: Dictionary = {} # ajustes al abrir (para "Volver")
var _snapshot_ctrl: Dictionary = {}
var listening_id: String = "" # acción esperando una nueva tecla o botón
var listening_col: int = 0 # 0 = teclado, 1 = mando
var bind_col: int = 0 # columna activa en la pestaña Asignación
var _listen_time: float = 0.0
var _msg: String = ""
var _msg_time: float = 0.0
var _acts: Array = [] # acciones que existen en el InputMap

# Estado de configuración
var settings := {
	# Sonido
	"vol_master": 80,
	"vol_music": 70,
	"vol_sfx": 90,
	"audio_mode": 0, # 0: Estéreo, 1: Mono
	# Controles
	"move_style": 0, # 0: Tanque, 1: Moderno
	"quick_turn": true,
	"auto_aim": true,
	"prompt_mode": 0, # 0: Automático, 1: Teclado, 2: Mando
	# Pantalla / Accesibilidad
	"fullscreen": false,
	"brightness": 50,
	"crt_filter": true,
	"subtitles": true,
}


## Aplica al arrancar el juego lo guardado en user://settings.cfg (teclas, botones del mando, volumen, pantalla, iconos).
## Llamar una vez al inicio, igual que antes.
static func apply_saved() -> void:
	SDControls.ensure_loaded()
	SDControls.apply_all()
	var o := SDScreenOptions.new()
	o._load_settings()
	o._apply_settings()
	o.free()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not SDScreen.demo_mode:
		SDWeaponSwitch.install(tree)


func _setup() -> void:
	SDControls.ensure_loaded()
	SDControls.apply_all()
	_load_settings()
	_apply_settings()
	_snapshot = settings.duplicate(true)
	_snapshot_ctrl = SDControls.snapshot()
	_acts = SDControls.visible_defs()
	bind_col = 1 if using_pad() else 0
	_update_menu_count()
	grab_focus()


func _process(delta: float) -> void:
	super._process(delta)
	if _msg_time > 0.0:
		_msg_time = maxf(0.0, _msg_time - delta)
		if _msg_time <= 0.0:
			_msg = ""
		queue_redraw()
	if listening_id != "" and listening_col == 1:
		_listen_time -= delta
		if _listen_time <= 0.0:
			listening_id = ""
			_toast("Tiempo agotado: no se cambió el botón.")
		queue_redraw()


func _toast(text: String) -> void:
	_msg = text
	_msg_time = 4.0
	queue_redraw()


## Filas de ajustes de la pestaña actual (sin contar los botones del final).
func _rows() -> int:
	match tab:
		0:
			return 4
		1:
			return 4
		2:
			return _acts.size()
		_:
			return 4


## Botones del final: Confirmar y Volver (y Restablecer en la pestaña Asignación).
func _btn_count() -> int:
	return 3 if tab == 2 else 2


func _update_menu_count() -> void:
	menu_count = _rows() + _btn_count()
	selected = clampi(selected, 0, menu_count - 1)


func _change_tab(delta_tab: int) -> void:
	tab = posmod(tab + delta_tab, TABS.size())
	_update_menu_count()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Esperando una tecla o un botón nuevo
	if listening_id != "":
		_handle_listening(event)
		return

	# Cancelar / volver sin guardar (Esc o botón B del mando)
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		_cancel()
		accept_event()
		return

	# Cambiar de pestaña con Q / E en teclado o LB / RB (L1 / R1) en mando
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			_change_tab(-1)
			accept_event()
			return
		elif event.keycode == KEY_E:
			_change_tab(1)
			accept_event()
			return

	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_change_tab(-1)
			accept_event()
			return
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_change_tab(1)
			accept_event()
			return
		elif event.button_index == JOY_BUTTON_START:
			_confirm()
			accept_event()
			return

	super._gui_input(event)


## Captura la nueva tecla (columna Teclado) o el nuevo botón / gatillo (columna Mando).
func _handle_listening(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		listening_id = ""
		_toast("Asignación cancelada.")
		accept_event()
		return
	if listening_col == 0:
		if event is InputEventKey and event.pressed and not event.echo:
			var kc: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
			if kc != KEY_NONE:
				_finish_listening(SDControls.set_key(listening_id, kc))
				accept_event()
	else:
		var tok: String = SDControls.token_from_event(event)
		if tok != "":
			_finish_listening(SDControls.set_pad(listening_id, tok))
			accept_event()


func _finish_listening(swapped: String) -> void:
	listening_id = ""
	if swapped != "":
		_toast("Intercambiado con «%s»." % swapped)
	else:
		_toast("Asignado.")


func _on_move(dx: int, dy: int) -> void:
	if dy != 0:
		selected = posmod(selected + dy, menu_count)
	if dx != 0:
		if selected >= _rows():
			selected = _rows() + posmod(selected - _rows() + dx, _btn_count()) # alternar entre botones
		elif tab == 2:
			bind_col = clampi(bind_col + dx, 0, 1) # Teclado <-> Mando
		else:
			_adjust_current(dx)


func _on_accept() -> void:
	var n_rows: int = _rows()
	if selected == n_rows:
		_confirm()
		return
	if selected == n_rows + 1:
		_cancel()
		return
	if selected == n_rows + 2:
		SDControls.reset_defaults()
		_toast("Controles restablecidos a los valores por defecto.")
		return
	if tab == 2:
		var d: Dictionary = _acts[selected]
		if bind_col == 1 and str(d["pad"]) == "":
			_toast("El movimiento usa el stick izquierdo y la cruceta (fijo).")
			return
		listening_id = str(d["id"])
		listening_col = bind_col
		_listen_time = 6.0
	else:
		_adjust_current(1)


func _adjust_current(dir: int) -> void:
	match tab:
		0: # Sonido
			match selected:
				0: settings["vol_master"] = clampi(settings["vol_master"] + dir * 10, 0, 100)
				1: settings["vol_music"] = clampi(settings["vol_music"] + dir * 10, 0, 100)
				2: settings["vol_sfx"] = clampi(settings["vol_sfx"] + dir * 10, 0, 100)
				3: settings["audio_mode"] = posmod(settings["audio_mode"] + dir, 2)
		1: # Controles
			match selected:
				0: settings["move_style"] = posmod(settings["move_style"] + dir, 2)
				1: settings["quick_turn"] = not settings["quick_turn"]
				2: settings["auto_aim"] = not settings["auto_aim"]
				3:
					settings["prompt_mode"] = posmod(settings["prompt_mode"] + dir, 3)
					SDScreen.prompt_override = settings["prompt_mode"]
		3: # Pantalla
			match selected:
				0:
					settings["fullscreen"] = not settings["fullscreen"]
					DisplayServer.window_set_mode(
						DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
					)
				1: settings["brightness"] = clampi(settings["brightness"] + dir * 10, 10, 100)
				2: settings["crt_filter"] = not settings["crt_filter"]
				3: settings["subtitles"] = not settings["subtitles"]
	_apply_settings()


func _dirty() -> bool:
	return settings.hash() != _snapshot.hash() or SDControls.snapshot().hash() != _snapshot_ctrl.hash()


func _set_bus(bus_name: String, pct: int) -> void:
	var i: int = AudioServer.get_bus_index(bus_name)
	if i < 0:
		return # el bus todavía no existe en el proyecto
	AudioServer.set_bus_volume_db(i, linear_to_db(pct / 100.0))
	AudioServer.set_bus_mute(i, pct == 0)


## Aplica los ajustes al motor (pantalla, iconos de botones y volumen).
func _apply_settings() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	)
	SDScreen.prompt_override = settings["prompt_mode"]
	_set_bus("Master", settings["vol_master"])
	_set_bus("Music", settings["vol_music"])
	_set_bus("SFX", settings["vol_sfx"])
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not SDScreen.demo_mode:
		var g = tree.root.get_node_or_null("Game")
		if g != null:
			g.reload_settings()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for k in settings.keys():
		settings[k] = cfg.get_value("settings", k, settings[k])


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	SDControls.save_to(cfg)
	cfg.save(SAVE_PATH)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not SDScreen.demo_mode:
		var g = tree.root.get_node_or_null("Game")
		if g != null:
			g.reload_settings()


## Confirmar: aplica, guarda en disco y vuelve a la pantalla anterior.
func _confirm() -> void:
	SDControls.apply_all()
	_apply_settings()
	_save_settings()
	queue_free()


## Volver: descarta lo que no se confirmó, restaura lo anterior y vuelve.
func _cancel() -> void:
	settings = _snapshot.duplicate(true)
	SDControls.restore(_snapshot_ctrl)
	_apply_settings()
	queue_free()


func _draw_button(x: float, y: float, w: float, label: String, sel: bool) -> void:
	if sel:
		d_rect(x, y, w, 24, ca(C_RED_D, 0.45))
		d_frame(x, y, w, 24, C_RED)
	else:
		d_rect(x, y, w, 24, C_PANEL)
		d_frame(x, y, w, 24, Color("#4a5a54"))
	d_text(label, x + w / 2, y + 16, 12, C_HI if sel else C_SOFT, A_C)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Opciones", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_text("%s: cambiar sección" % btn("tabs"), 640, 52, 11, C_MUTED, A_R)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Pestañas
	for i in TABS.size():
		var tx: float = 40 + i * 135
		var active: bool = (i == tab)
		d_rect(tx, 76, 125, 24, ca(C_RED_D, 0.35) if active else C_PANEL)
		d_frame(tx, 76, 125, 24, C_RED if active else C_LINE)
		d_text(TABS[i], tx + 62.5, 92, 12, C_HI if active else C_SOFT, A_C)

	# Panel principal
	d_rect(40, 110, 600, 236, C_PANEL)
	d_frame(40, 110, 600, 236, C_LINE)

	match tab:
		0: _paint_sound()
		1: _paint_controls()
		2: _paint_assign()
		3: _paint_display()

	# Botones
	var n_rows: int = _rows()
	if tab == 2:
		_draw_button(300, 356, 110, "Restablecer", selected == n_rows + 2)
	_draw_button(420, 356, 110, "Confirmar", selected == n_rows)
	_draw_button(540, 356, 100, "Volver", selected == n_rows + 1)
	if _msg != "":
		d_text(_msg, 40, 372, 11, C_GREEN)
	elif _dirty():
		d_text("Cambios sin confirmar", 40, 372, 11, C_AMBER)

	# Pie de pantalla
	if listening_id != "":
		if listening_col == 0:
			d_text("Pulsa la nueva tecla (Esc para cancelar)...", 40, 394, 11, C_AMBER)
		else:
			d_text("Pulsa el botón o gatillo del mando (%d s)... Esc en teclado cancela." % int(ceil(_listen_time)), 40, 394, 11, C_AMBER)
	else:
		var pairs: Array = [["navv", "navegar"], ["navh", "ajustar"]]
		if tab == 2:
			pairs = [["navv", "navegar"], ["navh", "teclado / mando"], ["confirm", "cambiar"]]
		pairs.append(["cancel", "volver sin guardar"])
		if using_pad():
			pairs.append(["pause", "confirmar"])
		d_hint(pairs, 40.0, A_L, 394.0)


func _draw_row_bg(idx: int, y: float, h: float = 28.0) -> bool:
	var sel: bool = (idx == selected)
	if sel:
		d_rect(50, y, 580, h, ca(C_RED_D, 0.3))
		d_rect(50, y, 3, h, C_RED)
	return sel


func _draw_bar_option(idx: int, y: float, label: String, val: int) -> void:
	var sel := _draw_row_bg(idx, y)
	var base := y + 19
	d_text(label, 66, base, 13, C_HI if sel else C_SOFT)

	# Barra de 10 segmentos estilo retro
	var bx: float = 380
	for s in 10:
		var filled: bool = (s * 10) < val
		var col: Color = (C_RED if sel else C_AMBER) if filled else Color("#1e282d")
		d_rect(bx + s * 16, y + 8, 12, 12, col)
		d_frame(bx + s * 16, y + 8, 12, 12, C_LINE, 0.8)

	d_text("%d%%" % val, 616, base, 12, C_HI if sel else C_MUTED, A_R)


func _draw_toggle_option(idx: int, y: float, label: String, value_text: String) -> void:
	var sel := _draw_row_bg(idx, y)
	var base := y + 19
	d_text(label, 66, base, 13, C_HI if sel else C_SOFT)
	var disp := "< %s >" % value_text if sel else value_text
	d_text(disp, 616, base, 13, C_AMBER if sel else C_TEXT, A_R)


func _paint_sound() -> void:
	_draw_bar_option(0, 126, "Volumen general", settings["vol_master"])
	_draw_bar_option(1, 162, "Música ambiental", settings["vol_music"])
	_draw_bar_option(2, 198, "Efectos de sonido (SFX)", settings["vol_sfx"])
	_draw_toggle_option(3, 234, "Salida de audio", "Estéreo" if settings["audio_mode"] == 0 else "Mono")

	# Nota estética inferior
	d_rect(66, 286, 548, 0.5, C_LINE)
	d_text("Consejo: usa auriculares para percibir pasos y puertas cercanas.", 66, 312, 11, C_MUTED)


func _paint_controls() -> void:
	_draw_toggle_option(0, 116, "Estilo de movimiento", "Tanque (Clásico)" if settings["move_style"] == 0 else "Moderno (Cámara)")
	_draw_toggle_option(1, 146, "Giro rápido (180°)", "Activado" if settings["quick_turn"] else "Desactivado")
	_draw_toggle_option(2, 176, "Apuntado automático", "Activado" if settings["auto_aim"] else "Desactivado")
	_draw_toggle_option(3, 206, "Iconos de botones", PROMPT_MODES[settings["prompt_mode"]])

	# Resumen de los controles actuales (según el dispositivo en uso)
	d_rect(66, 240, 548, 0.5, C_LINE)
	d_text("Controles actuales: %s" % pad_name(), 66, 256, 11, C_MUTED)
	var fam: String = _pad_family() if using_pad() else ""
	var shown: Array = []
	for d in _acts:
		if str(d["pad"]) != "":
			shown.append(d)
	for i in shown.size():
		var d: Dictionary = shown[i]
		var x: float = 66 + (0 if i < 5 else 1) * 290
		var y: float = 276 + (i if i < 5 else i - 5) * 16
		var value: String = SDControls.pad_label(str(d["id"]), fam) if using_pad() else SDControls.key_label(str(d["id"]))
		d_text(str(d["label"]), x, y, 11, C_SOFT)
		d_text(value, x + 250, y, 11, C_TEXT, A_R)
	if shown.is_empty():
		d_text("No se encontraron acciones en el InputMap.", 66, 280, 11, C_MUTED)


func _paint_assign() -> void:
	# Cabecera de columnas
	d_text("Acción", 66, 126, 11, C_MUTED)
	var hot_k: bool = (bind_col == 0)
	d_text("Teclado", 400, 126, 11, C_AMBER if hot_k else C_MUTED, A_C)
	d_text("Mando · %s" % (pad_name() if using_pad() else "no conectado"), 545, 126, 11, C_AMBER if not hot_k else C_MUTED, A_C)
	d_rect(345.0 if hot_k else 490.0, 129, 110, 1.0, C_AMBER)
	var fam: String = _pad_family() if using_pad() else "xbox"
	for i in _acts.size():
		var d: Dictionary = _acts[i]
		var y: float = 134 + i * 16
		var sel: bool = _draw_row_bg(i, y, 15.0)
		d_text(str(d["label"]), 66, y + 12, 12, C_HI if sel else C_SOFT)
		for c in 2:
			var cx: float = 400 if c == 0 else 545
			var is_listening: bool = (listening_id == str(d["id"]) and listening_col == c)
			var fixed: bool = (c == 1 and str(d["pad"]) == "")
			var txt: String
			if is_listening:
				txt = "[ Pulsa tecla ]" if c == 0 else "[ Pulsa botón ]"
			elif c == 0:
				txt = SDControls.key_label(str(d["id"]))
			else:
				txt = SDControls.pad_label(str(d["id"]), fam)
			var col: Color = C_RED if is_listening else (C_MUTED if fixed else (C_AMBER if (sel and c == bind_col) else C_TEXT))
			if sel and c == bind_col:
				d_frame(cx - 65, y, 130, 15, C_AMBER if not fixed else C_MUTED, 1.0)
			d_text(txt, cx, y + 12, 12, col, A_C)
	if _acts.is_empty():
		d_text("No se encontraron acciones en el InputMap.", 66, 150, 12, C_MUTED)


func _paint_display() -> void:
	_draw_toggle_option(0, 126, "Modo de pantalla", "Pantalla completa" if settings["fullscreen"] else "Ventana")
	_draw_bar_option(1, 162, "Brillo / Gamma", settings["brightness"])
	_draw_toggle_option(2, 198, "Filtro CRT / Scanlines", "Activado" if settings["crt_filter"] else "Desactivado")
	_draw_toggle_option(3, 234, "Subtítulos de diálogos", "Activado" if settings["subtitles"] else "Desactivado")

	# Muestra de calibración de brillo clásica de survival horror
	d_rect(66, 280, 548, 64, Color("#06090c"))
	d_frame(66, 280, 548, 64, C_LINE)
	var alpha_eye := clampf((settings["brightness"] - 10) / 150.0, 0.04, 0.65)
	d_ellipse(115, 312, 18, 9, ca(C_TEXT, alpha_eye))
	d_disc(115, 312, 5, Color("#06090c"))
	d_text("Calibración: ajusta el brillo hasta que el símbolo de la izquierda", 150, 307, 11, C_SOFT)
	d_text("sea apenas visible en la oscuridad.", 150, 323, 11, C_MUTED)
