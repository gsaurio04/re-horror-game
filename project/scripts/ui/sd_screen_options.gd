class_name SDScreenOptions
extends SDScreen
## Pantalla de opciones: pestañas de Sonido, Controles y Pantalla con remapeo de teclas.

const TABS := ["Sonido", "Controles", "Pantalla"]
const PROMPT_MODES := ["Automático", "Teclado", "Mando"]
const SAVE_PATH := "user://settings.cfg"
const CTRL_ROWS := 4 # ajustes fijos de la pestaña Controles antes de la lista de teclas

var tab: int = 0
var _snapshot: Dictionary = {} # ajustes al abrir (para "Volver")
var _snapshot_keys: Dictionary = {}
var listening_action: String = "" # Acción esperando nueva tecla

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

# Teclas configurables (accion_input_map -> etiqueta)
var keybinds := [
	{"action": "interact", "label": "Interactuar", "key": "E", "pad": "interact"},
	{"action": "run", "label": "Correr", "key": "Shift", "pad": "run"},
	{"action": "aim", "label": "Apuntar arma", "key": "Ctrl", "pad": "aim"},
	{"action": "inventory", "label": "Inventario", "key": "Tab", "pad": "inv"},
	{"action": "map", "label": "Mapa", "key": "M", "pad": "map"},
]


## Aplica al arrancar el juego lo guardado en user://settings.cfg (teclas, volumen, pantalla, iconos).
static func apply_saved() -> void:
	var o := SDScreenOptions.new()
	o._load_settings()
	if FileAccess.file_exists(SAVE_PATH):
		o._apply_keybinds_to_input_map()
	o._apply_settings()
	o.free()


func _setup() -> void:
	_load_settings()
	_apply_settings()
	_snapshot = settings.duplicate(true)
	_snapshot_keys = _keys_dict()
	_update_menu_count()
	grab_focus()


## Filas de ajustes de la pestaña actual (sin contar los 2 botones del final).
func _rows() -> int:
	match tab:
		0:
			return 4
		1:
			return CTRL_ROWS + keybinds.size()
		_:
			return 4


## Las filas más 2 botones: Confirmar (índice _rows()) y Volver (_rows() + 1).
func _update_menu_count() -> void:
	menu_count = _rows() + 2
	selected = clampi(selected, 0, menu_count - 1)


func _change_tab(delta_tab: int) -> void:
	tab = posmod(tab + delta_tab, TABS.size())
	_update_menu_count()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	# Si estamos escuchando una nueva tecla para remapeo
	if listening_action != "":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode != KEY_ESCAPE:
				var key_str := OS.get_keycode_string(event.keycode)
				for kb in keybinds:
					if kb["action"] == listening_action:
						kb["key"] = key_str
						_rebind_key_in_input_map(str(kb["action"]), event.keycode)
						break
			listening_action = ""
			accept_event()
			queue_redraw()
		return

	# Cancelar / volver sin guardar (Esc o botón B del mando)
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		_cancel()
		accept_event()
		return

	# Cambiar de pestaña con Q / E en teclado o LB / RB en mando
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


func _rebind_key_in_input_map(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		return
	for existing in InputMap.action_get_events(action_name):
		if existing is InputEventKey:
			InputMap.action_erase_event(action_name, existing)
	var new_ev := InputEventKey.new()
	new_ev.keycode = keycode
	new_ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, new_ev)


func _apply_keybinds_to_input_map() -> void:
	for kb in keybinds:
		var action_name: String = str(kb["action"])
		var key_text: String = str(kb["key"])
		if not InputMap.has_action(action_name):
			continue
		var primary_token: String = key_text.split("/")[0].strip_edges()
		var kc: Key = OS.find_keycode_from_string(primary_token)
		if kc != KEY_NONE:
			_rebind_key_in_input_map(action_name, kc)


func _on_move(dx: int, dy: int) -> void:
	if dy != 0:
		selected = posmod(selected + dy, menu_count)
	if dx != 0:
		if selected >= _rows():
			selected = _rows() + posmod(selected - _rows() + dx, 2) # alternar entre Confirmar y Volver
		else:
			_adjust_current(dx)


func _on_accept() -> void:
	if selected == _rows():
		_confirm()
		return
	if selected == _rows() + 1:
		_cancel()
		return
	if tab == 1 and selected >= CTRL_ROWS:
		if using_pad():
			return # los botones del mando son fijos
		var kb: Dictionary = keybinds[selected - CTRL_ROWS]
		listening_action = str(kb["action"])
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
		2: # Pantalla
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


func _keys_dict() -> Dictionary:
	var d: Dictionary = {}
	for kb in keybinds:
		d[kb["action"]] = kb["key"]
	return d


func _dirty() -> bool:
	return settings.hash() != _snapshot.hash() or _keys_dict().hash() != _snapshot_keys.hash()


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
	for kb in keybinds:
		kb["key"] = cfg.get_value("keys", kb["action"], kb["key"])


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	for kb in keybinds:
		cfg.set_value("keys", kb["action"], kb["key"])
	cfg.save(SAVE_PATH)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and not SDScreen.demo_mode:
		var g = tree.root.get_node_or_null("Game")
		if g != null:
			g.reload_settings()


## Confirmar: aplica, guarda en disco y vuelve a la pantalla anterior.
func _confirm() -> void:
	_apply_keybinds_to_input_map()
	_apply_settings()
	_save_settings()
	queue_free()


## Volver: descarta lo que no se confirmó, restaura lo anterior y vuelve.
func _cancel() -> void:
	settings = _snapshot.duplicate(true)
	for kb in keybinds:
		kb["key"] = _snapshot_keys.get(kb["action"], kb["key"])
	_apply_keybinds_to_input_map()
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
		2: _paint_display()

	# Botones Confirmar / Volver
	var n_rows: int = _rows()
	_draw_button(420, 356, 110, "Confirmar", selected == n_rows)
	_draw_button(540, 356, 100, "Volver", selected == n_rows + 1)
	if _dirty():
		d_text("Cambios sin confirmar", 40, 372, 11, C_AMBER)

	# Pie de pantalla
	if listening_action != "":
		d_text("Pulsa una tecla para asignar (Esc para cancelar)...", 40, 394, 11, C_AMBER)
	else:
		var pairs: Array = [["navv", "navegar"], ["navh", "ajustar"], ["cancel", "volver sin guardar"]]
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

	d_rect(66, 240, 548, 0.5, C_LINE)
	if using_pad():
		d_text("Botones del mando: %s (asignación fija)" % pad_name(), 66, 254, 11, C_MUTED)
	else:
		d_text("Asignación de teclas (Enter para cambiar)", 66, 254, 11, C_MUTED)

	for i in keybinds.size():
		var idx: int = CTRL_ROWS + i
		var y: float = 260 + i * 17
		var kb: Dictionary = keybinds[i]
		var sel: bool = _draw_row_bg(idx, y, 16.0)
		var is_listening: bool = (listening_action == str(kb["action"]))
		d_text(str(kb["label"]), 66, y + 12, 12, C_HI if sel else C_SOFT)
		var key_label: String = str(kb["key"])
		if using_pad():
			key_label = btn(str(kb["pad"]))
		if is_listening:
			key_label = "[ Pulsa tecla... ]"
		var col: Color = C_RED if is_listening else (C_AMBER if sel else C_TEXT)
		d_text(key_label, 616, y + 12, 12, col, A_R)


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
