class_name SDControls
extends RefCounted
## Esquema de controles de San Dimas (teclado + mando).
## - Define las acciones del juego con su tecla y su botón de mando por defecto.
## - Las aplica al InputMap (también los botones del mando) y guarda/carga lo que el jugador cambie.
## - Genera las etiquetas que muestran los menús y las ayudas de pantalla, según teclado o mando.
##
## Los botones del mando se guardan como texto: "btn:N" (botón N de Godot) o "axis:N" (gatillo).
## Mismos números para todos los mandos: lo que cambia es el nombre (Cruz / A / B según la marca).

const SAVE_PATH := "user://settings.cfg"

## id, etiqueta, nombres posibles en el InputMap (se usa el primero que exista), tecla por defecto,
## botón de mando por defecto ("" = movimiento con stick/D-pad, fijo) y si se crea cuando no existe.
const DEFS := [
	{"id": "interact", "label": "Interactuar", "aliases": ["interact", "interactuar"], "key": KEY_E, "pad": "btn:0", "create": false},
	{"id": "run", "label": "Correr", "aliases": ["run", "sprint", "correr"], "key": KEY_SHIFT, "pad": "btn:1", "create": false},
	{"id": "aim", "label": "Apuntar arma", "aliases": ["aim", "apuntar"], "key": KEY_CTRL, "pad": "axis:4", "create": false},
	{"id": "shoot", "label": "Disparar", "aliases": ["shoot", "fire", "attack", "disparar"], "key": KEY_SPACE, "pad": "axis:5", "create": false},
	{"id": "reload", "label": "Recargar", "aliases": ["reload", "recargar"], "key": KEY_R, "pad": "btn:2", "create": false},
	{"id": "weapon_prev", "label": "Arma anterior", "aliases": ["weapon_prev", "prev_weapon", "previous_weapon", "weapon_previous", "arma_anterior"], "key": KEY_Z, "pad": "btn:9", "create": true},
	{"id": "weapon_next", "label": "Arma siguiente", "aliases": ["weapon_next", "next_weapon", "switch_weapon", "weapon_switch", "cycle_weapon", "arma_siguiente"], "key": KEY_X, "pad": "btn:10", "create": true},
	{"id": "inventory", "label": "Inventario", "aliases": ["inventory", "inventario"], "key": KEY_TAB, "pad": "btn:3", "create": false},
	{"id": "map", "label": "Mapa", "aliases": ["map", "mapa"], "key": KEY_M, "pad": "btn:4", "create": false},
	{"id": "pause", "label": "Pausa", "aliases": ["pause", "pausa"], "key": KEY_ESCAPE, "pad": "btn:6", "create": false},
	{"id": "move_forward", "label": "Avanzar", "aliases": ["move_forward", "forward", "move_up", "walk_forward", "adelante"], "key": KEY_W, "pad": "", "create": false},
	{"id": "move_back", "label": "Retroceder", "aliases": ["move_back", "move_backward", "backward", "move_down", "retroceder"], "key": KEY_S, "pad": "", "create": false},
	{"id": "turn_left", "label": "Girar a la izquierda", "aliases": ["turn_left", "rotate_left", "move_left", "girar_izquierda"], "key": KEY_A, "pad": "", "create": false},
	{"id": "turn_right", "label": "Girar a la derecha", "aliases": ["turn_right", "rotate_right", "move_right", "girar_derecha"], "key": KEY_D, "pad": "", "create": false},
]

## Nombre lógico de las ayudas de pantalla -> id de acción.
const LOGICAL := {
	"run": "run", "aim": "aim", "interact": "interact", "inv": "inventory", "map": "map", "pause": "pause",
	"shoot": "shoot", "reload": "reload", "weapon_prev": "weapon_prev", "weapon_next": "weapon_next",
}

const PAD_BTN := {
	"xbox": {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 5: "Guide", 6: "Start", 7: "L3", 8: "R3", 9: "LB", 10: "RB",
		11: "D-pad ↑", 12: "D-pad ↓", 13: "D-pad ←", 14: "D-pad →"},
	"ps": {0: "Cruz", 1: "Círculo", 2: "Cuadrado", 3: "Triángulo", 4: "Share", 5: "PS", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1",
		11: "D-pad ↑", 12: "D-pad ↓", 13: "D-pad ←", 14: "D-pad →", 20: "Touchpad"},
	"nintendo": {0: "B", 1: "A", 2: "Y", 3: "X", 4: "-", 5: "Home", 6: "+", 7: "LS", 8: "RS", 9: "L", 10: "R",
		11: "Cruceta ↑", 12: "Cruceta ↓", 13: "Cruceta ←", 14: "Cruceta →"},
}
const PAD_AXIS := {
	"xbox": {4: "LT", 5: "RT"},
	"ps": {4: "L2", 5: "R2"},
	"nintendo": {4: "ZL", 5: "ZR"},
}

static var _keys: Dictionary = {} # id -> código de tecla
static var _pads: Dictionary = {} # id -> "btn:N" / "axis:N" / ""
static var _loaded: bool = false
static var _reported: bool = false
## Acciones que creó SDControls porque el juego no las tenía (las lee SDWeaponSwitch).
static var created: PackedStringArray = PackedStringArray()


# ---------------------------------------------------------------- consulta
static func def_of(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}


## Nombre real de la acción en el InputMap ("" si el juego no la tiene).
static func resolve(id: String) -> String:
	var d: Dictionary = def_of(id)
	if d.is_empty():
		return ""
	for a in d["aliases"]:
		if InputMap.has_action(a):
			return str(a)
	return ""


## Acciones que existen en el juego (las que se pueden mostrar y cambiar).
static func visible_defs() -> Array:
	ensure_loaded()
	var out: Array = []
	for d in DEFS:
		if resolve(d["id"]) != "":
			out.append(d)
	return out


static func _kc(id: String) -> Key:
	return int(_keys.get(id, KEY_NONE)) as Key


static func _existing_key(action_name: String) -> int:
	if action_name == "" or not InputMap.has_action(action_name):
		return KEY_NONE
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			if ev.physical_keycode != KEY_NONE:
				return ev.physical_keycode
			return ev.keycode
	return KEY_NONE


# ---------------------------------------------------------------- carga / guardado
static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for d in DEFS:
		var id: String = d["id"]
		var existing: int = _existing_key(resolve(id))
		_keys[id] = existing if existing != KEY_NONE else int(d["key"])
		_pads[id] = str(d["pad"])
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		load_from(cfg)


static func _valid_token(tok: String) -> bool:
	var parts: PackedStringArray = tok.split(":")
	return parts.size() == 2 and (parts[0] == "btn" or parts[0] == "axis") and parts[1].is_valid_int()


static func load_from(cfg: ConfigFile) -> void:
	for d in DEFS:
		var id: String = d["id"]
		if cfg.has_section_key("keys", id):
			var txt: String = str(cfg.get_value("keys", id, "")).split("/")[0].strip_edges()
			var kc: int = OS.find_keycode_from_string(txt)
			if kc != KEY_NONE:
				_keys[id] = kc
		if cfg.has_section_key("pad", id):
			var tok: String = str(cfg.get_value("pad", id, ""))
			if _valid_token(tok) and str(d["pad"]) != "":
				_pads[id] = tok


static func save_to(cfg: ConfigFile) -> void:
	ensure_loaded()
	for d in DEFS:
		var id: String = d["id"]
		cfg.set_value("keys", id, OS.get_keycode_string(_kc(id)))
		cfg.set_value("pad", id, str(_pads.get(id, d["pad"])))


static func snapshot() -> Dictionary:
	ensure_loaded()
	return {"keys": _keys.duplicate(), "pads": _pads.duplicate()}


static func restore(s: Dictionary) -> void:
	_keys = (s["keys"] as Dictionary).duplicate()
	_pads = (s["pads"] as Dictionary).duplicate()
	apply_all()


static func reset_defaults() -> void:
	ensure_loaded()
	for d in DEFS:
		_keys[d["id"]] = int(d["key"])
		_pads[d["id"]] = str(d["pad"])
	apply_all()


# ---------------------------------------------------------------- aplicar al InputMap
static func apply_all() -> void:
	ensure_loaded()
	var lines := PackedStringArray()
	for d in DEFS:
		var id: String = d["id"]
		var action_name: String = resolve(id)
		if action_name == "":
			if not d["create"]:
				lines.append("  " + id.rpad(13) + " -> no existe en el InputMap (se omite)")
				continue
			action_name = str(d["aliases"][0])
			InputMap.add_action(action_name, 0.5)
			created.append(action_name)
		_apply_key(action_name, _kc(id))
		var tok: String = str(_pads.get(id, d["pad"]))
		if str(d["pad"]) != "":
			_apply_pad(action_name, tok)
		lines.append("  " + id.rpad(13) + " -> " + action_name.rpad(16) + " teclado: " + key_label(id).rpad(8) + " mando: " + token_label(tok, "xbox"))
	if not _reported:
		_reported = true
		print("[SDControls] Acciones del InputMap:\n" + "\n".join(lines))


static func _apply_key(action_name: String, kc: Key) -> void:
	if kc == KEY_NONE:
		return
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and (ev.physical_keycode == kc or ev.keycode == kc):
			return # ya está: se respetan las teclas extra que tuviera
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			InputMap.action_erase_event(action_name, ev)
	var nev := InputEventKey.new()
	nev.keycode = kc
	nev.physical_keycode = kc
	InputMap.action_add_event(action_name, nev)


static func _apply_pad(action_name: String, tok: String) -> void:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			InputMap.action_erase_event(action_name, ev)
	var parts: PackedStringArray = tok.split(":")
	if parts.size() != 2:
		return
	var idx: int = int(parts[1])
	if parts[0] == "btn":
		var b := InputEventJoypadButton.new()
		b.button_index = idx as JoyButton
		b.device = -1
		InputMap.action_add_event(action_name, b)
	elif parts[0] == "axis":
		var m := InputEventJoypadMotion.new()
		m.axis = idx as JoyAxis
		m.axis_value = 1.0
		m.device = -1
		InputMap.action_add_event(action_name, m)


# ---------------------------------------------------------------- cambiar una asignación
## Devuelve la etiqueta de la acción con la que se intercambió (o "" si no hubo choque).
static func set_key(id: String, kc: Key) -> String:
	ensure_loaded()
	var swapped: String = ""
	for d in DEFS:
		var other: String = d["id"]
		if other != id and int(_keys.get(other, -1)) == int(kc) and resolve(other) != "":
			_keys[other] = _keys[id]
			swapped = str(d["label"])
	_keys[id] = int(kc)
	apply_all()
	return swapped


static func set_pad(id: String, tok: String) -> String:
	ensure_loaded()
	if str(def_of(id).get("pad", "")) == "" or not _valid_token(tok):
		return ""
	var swapped: String = ""
	for d in DEFS:
		var other: String = d["id"]
		if other != id and str(_pads.get(other, "")) == tok and resolve(other) != "":
			_pads[other] = _pads[id]
			swapped = str(d["label"])
	_pads[id] = tok
	apply_all()
	return swapped


## Convierte lo que pulse el jugador en un botón asignable ("" si no sirve).
static func token_from_event(ev: InputEvent) -> String:
	if ev is InputEventJoypadButton and ev.pressed:
		return "btn:%d" % int(ev.button_index)
	if ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.7:
		if ev.axis == JOY_AXIS_TRIGGER_LEFT or ev.axis == JOY_AXIS_TRIGGER_RIGHT:
			return "axis:%d" % int(ev.axis)
	return ""


# ---------------------------------------------------------------- etiquetas
static func key_label(id: String) -> String:
	ensure_loaded()
	var kc: Key = _kc(id)
	return OS.get_keycode_string(kc) if kc != KEY_NONE else "—"


static func token_label(tok: String, family: String) -> String:
	if tok == "":
		return "Stick / D-pad"
	var parts: PackedStringArray = tok.split(":")
	if parts.size() != 2:
		return tok
	var idx: int = int(parts[1])
	var fam: String = family if PAD_BTN.has(family) else "xbox"
	if parts[0] == "axis":
		return str(PAD_AXIS[fam].get(idx, "Eje %d" % idx))
	return str(PAD_BTN[fam].get(idx, "Botón %d" % idx))


static func pad_label(id: String, family: String) -> String:
	ensure_loaded()
	return token_label(str(_pads.get(id, "")), family)


## Etiqueta viva de una ayuda de pantalla ("run", "aim", "weapon_next"...). "" si no la gestiona SDControls.
static func label_for_logical(logical: String, pad: bool, family: String) -> String:
	var id: String = str(LOGICAL.get(logical, ""))
	if id == "" or resolve(id) == "":
		return ""
	ensure_loaded()
	if pad:
		var tok: String = str(_pads.get(id, ""))
		return "" if tok == "" else token_label(tok, family)
	return key_label(id)
