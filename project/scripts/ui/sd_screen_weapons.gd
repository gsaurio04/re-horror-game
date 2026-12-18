class_name SDScreenWeapons
extends SDScreen
## Armas del jugador: lista, estadísticas y equipar. Es la página "Armas" del inventario.
## Se abre desde el inventario con Q / E (L1 / R1). Esc / B vuelve a "Objetos".
## Lee de Game: owned_weapons, weapon, mags, knife_dur, weapon_info() y count_item().

const WEAPONS := [
	{"id": "pistola", "name": "Pistola reglamentaria", "type": "Arma de fuego", "ammo": "Balas 9 mm", "melee": false,
		"mag_size": 9, "dmg": 2, "rate": 3, "range": 3, "acc": 4, "icon": "pistol",
		"desc": ["Tu arma de servicio. Cargador de 9.", "Daño bajo y buena precisión."]},
	{"id": "escopeta", "name": "Escopeta de caza", "type": "Arma de fuego", "ammo": "Cartuchos", "melee": false,
		"mag_size": 6, "dmg": 5, "rate": 1, "range": 2, "acc": 2, "icon": "shotgun",
		"desc": ["Daño muy alto a corta distancia.", "Recarga lenta, cartucho a cartucho."]},
	{"id": "revolver", "name": "Revólver antiguo", "type": "Arma de fuego", "ammo": "Balas de revólver", "melee": false,
		"mag_size": 6, "dmg": 4, "rate": 2, "range": 3, "acc": 3, "icon": "revolver",
		"desc": ["Pocas balas, mucho daño.", "Se consigue en la Habitación 13."]},
	{"id": "cuchillo", "name": "Cuchillo de cocina", "type": "Cuerpo a cuerpo", "ammo": "No usa munición", "melee": true,
		"mag_size": 0, "dmg": 1, "rate": 4, "range": 1, "acc": 5, "icon": "knife",
		"desc": ["Silencioso y sin munición.", "Se desgasta con el uso."]},
]

var _state: Dictionary = {} # id -> {"owned", "mag", "mag_size", "reserve", "dur"}
var _equipped: String = ""
var _note: String = ""


func _setup() -> void:
	menu_count = WEAPONS.size()
	_read_state()
	for i in WEAPONS.size():
		if WEAPONS[i]["id"] == _equipped:
			selected = i


## weapon_info() describe el arma equipada. Si acepta un argumento, se le pide la de cualquier arma.
func _info_for(g, wid: String) -> Dictionary:
	for m in g.get_method_list():
		if m["name"] == "weapon_info":
			if m["args"].size() >= 1:
				var r = g.call("weapon_info", wid)
				return r if r is Dictionary else {}
			break
	if wid == str(g.weapon):
		var r2 = g.call("weapon_info")
		return r2 if r2 is Dictionary else {}
	return {}


func _read_state() -> void:
	_state.clear()
	_note = ""
	var g = game()
	if g == null: # modo demostración
		_state = {
			"pistola": {"owned": true, "mag": 6, "mag_size": 9, "reserve": 18, "dur": 0},
			"escopeta": {"owned": true, "mag": 2, "mag_size": 6, "reserve": 7, "dur": 0},
			"revolver": {"owned": false, "mag": 0, "mag_size": 6, "reserve": 0, "dur": 0},
			"cuchillo": {"owned": true, "mag": 0, "mag_size": 0, "reserve": 0, "dur": 14},
		}
		_equipped = "pistola"
		return
	var owned: Array = g.owned_weapons
	var mags = g.get("mags")
	_equipped = str(g.weapon)
	for w in WEAPONS:
		var wid: String = w["id"]
		var st: Dictionary = {"owned": owned.has(wid), "mag": 0, "mag_size": int(w["mag_size"]), "reserve": 0, "dur": 0}
		if mags is Dictionary:
			st["mag"] = int(mags.get(wid, 0))
		var info: Dictionary = _info_for(g, wid)
		if not info.is_empty() and not info.get("melee", false):
			st["mag_size"] = int(info.get("mag", st["mag_size"]))
			st["reserve"] = int(g.count_item(str(info.get("ammo", ""))))
		if wid == "cuchillo":
			st["dur"] = int(g.get("knife_dur"))
		_state[wid] = st


func _on_accept() -> void:
	var w: Dictionary = WEAPONS[selected]
	var st: Dictionary = _state.get(w["id"], {})
	if not st.get("owned", false):
		_note = "Aún no has encontrado esta arma."
		return
	var g = game()
	if g != null:
		g.weapon = str(w["id"])
		if g.has_method("sfx"):
			g.sfx("pickup")
		_read_state()
	else:
		_equipped = str(w["id"])
	request("equip_weapon", str(w["id"]))
	_note = "Equipada: %s." % w["name"]


func _gui_input(event: InputEvent) -> void:
	if _subscreen == null:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_Q or event.keycode == KEY_E):
			_on_back()
			accept_event()
			return
		if event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_LEFT_SHOULDER or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
			_on_back()
			accept_event()
			return
	super._gui_input(event)


# ---------------------------------------------------------------- dibujo
func _icon(kind: String, cx: float, cy: float, k: float, col: Color) -> void:
	match kind:
		"pistol":
			d_rect(cx - 14 * k, cy - 9 * k, 27 * k, 9 * k, col)
			d_poly([cx + 3 * k, cy, cx + 12 * k, cy, cx + 8 * k, cy + 14 * k, cx + 1 * k, cy + 14 * k], col)
			d_rect(cx - 14 * k, cy, 10 * k, 3 * k, col)
		"shotgun":
			d_rect(cx - 24 * k, cy - 6 * k, 40 * k, 4 * k, col)
			d_rect(cx - 24 * k, cy - 1 * k, 32 * k, 3 * k, col)
			d_poly([cx + 14 * k, cy - 7 * k, cx + 26 * k, cy + 7 * k, cx + 18 * k, cy + 9 * k, cx + 10 * k, cy - 1 * k], col)
		"revolver":
			d_rect(cx - 16 * k, cy - 8 * k, 24 * k, 5 * k, col)
			d_disc(cx + 2 * k, cy - 3 * k, 6 * k, col)
			d_poly([cx + 6 * k, cy - 1 * k, cx + 14 * k, cy + 1 * k, cx + 10 * k, cy + 14 * k, cx + 3 * k, cy + 12 * k], col)
		"knife":
			d_poly([cx - 24 * k, cy + 2 * k, cx - 2 * k, cy - 6 * k, cx + 4 * k, cy - 6 * k, cx + 4 * k, cy + 2 * k], col)
			d_rect(cx + 4 * k, cy - 6 * k, 16 * k, 8 * k, ca(col, 0.6))


func _stat(label: String, val: int, x: float, y: float) -> void:
	d_text(label, x, y, 11, C_MUTED)
	for s in 5:
		var filled: bool = s < val
		d_rect(x + 70 + s * 20, y - 9, 16, 9, C_AMBER if filled else Color("#1e282d"))
		d_frame(x + 70 + s * 20, y - 9, 16, 9, C_LINE, 0.8)


func _ammo_line(w: Dictionary, st: Dictionary) -> String:
	if w["melee"]:
		return "Durabilidad %d" % int(st.get("dur", 0)) if live() else "Sin munición"
	return "%d/%d · reserva %d" % [int(st.get("mag", 0)), int(st.get("mag_size", 0)), int(st.get("reserve", 0))]


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Inventario", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_text("Objetos", 250, 50, 13, C_MUTED)
	d_text("Armas", 340, 50, 13, C_HI)
	d_rect(340, 56, 50, 1.5, C_RED)
	d_text("%s: objetos" % btn("tabs"), 640, 52, 11, C_MUTED, A_R)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Lista de armas
	d_rect(40, 84, 200, 270, C_PANEL)
	d_frame(40, 84, 200, 270, C_LINE)
	for i in WEAPONS.size():
		var w: Dictionary = WEAPONS[i]
		var st: Dictionary = _state.get(w["id"], {})
		var owned: bool = st.get("owned", false)
		var y: float = 92 + i * 64
		var sel: bool = (i == selected)
		if sel:
			d_rect(44, y, 192, 58, ca(C_RED_D, 0.3))
			d_rect(44, y, 3, 58, C_RED)
		_icon(str(w["icon"]), 78, y + 30, 0.95, C_TEXT if owned else Color("#3b4742"))
		d_text(str(w["name"]), 108, y + 22, 11, (C_HI if sel else C_SOFT) if owned else C_MUTED)
		d_text(_ammo_line(w, st) if owned else "No encontrada", 108, y + 38, 11, C_SOFT if owned else C_MUTED)
		if owned and str(w["id"]) == _equipped:
			d_text("Equipada", 108, y + 52, 11, C_GREEN)

	# Detalle
	var cw: Dictionary = WEAPONS[selected]
	var cs: Dictionary = _state.get(cw["id"], {})
	var cowned: bool = cs.get("owned", false)
	d_rect(260, 84, 380, 270, C_PANEL)
	d_frame(260, 84, 380, 270, C_LINE)
	d_rect(276, 100, 76, 60, C_BG)
	d_frame(276, 100, 76, 60, C_LINE)
	_icon(str(cw["icon"]), 314, 132, 1.35, C_TEXT if cowned else Color("#3b4742"))
	d_text(str(cw["name"]), 366, 118, 14, C_HI)
	d_text(str(cw["type"]), 366, 136, 11, C_MUTED)
	d_text(str(cw["ammo"]), 366, 152, 11, C_SOFT)

	_stat("Daño", int(cw["dmg"]), 276, 186)
	_stat("Cadencia", int(cw["rate"]), 276, 204)
	_stat("Alcance", int(cw["range"]), 276, 222)
	_stat("Precisión", int(cw["acc"]), 276, 240)

	# Munición o durabilidad
	if cowned:
		if cw["melee"]:
			d_text("Durabilidad", 500, 186, 11, C_MUTED)
			d_text(str(int(cs.get("dur", 0))) if live() else "—", 500, 204, 14, C_TEXT)
		else:
			d_text("Cargador", 500, 186, 11, C_MUTED)
			d_text("%d / %d" % [int(cs.get("mag", 0)), int(cs.get("mag_size", 0))], 500, 204, 14, C_TEXT)
			d_text("Reserva", 500, 226, 11, C_MUTED)
			d_text("%d" % int(cs.get("reserve", 0)), 500, 244, 14, C_TEXT)

	d_rect(276, 254, 348, 0.5, C_LINE)
	for i in cw["desc"].size():
		d_text(str(cw["desc"][i]), 276, 274 + i * 16, 12, C_TEXT)

	# Estado / acción
	if cowned and str(cw["id"]) == _equipped:
		d_text("Equipada", 276, 332, 12, C_GREEN)
	elif cowned:
		d_rect(276, 318, 130, 24, ca(C_RED_D, 0.45))
		d_frame(276, 318, 130, 24, C_RED)
		d_text("%s: Equipar" % btn("confirm"), 341, 334, 12, C_HI, A_C)
	else:
		d_text("No encontrada", 276, 332, 12, C_MUTED)
	if _note != "":
		d_text(_note, 416, 334, 11, C_AMBER)

	d_text("En juego: %s / %s cambian de arma" % [btn("weapon_prev"), btn("weapon_next")], 40, 372, 11, C_SOFT)
	d_hint([["navv", "elegir"], ["confirm", "equipar"], ["cancel", "volver"]])
