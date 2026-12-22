extends Node
# Autoload "Game": estado global, inventario, guardado, ajustes, mapa de entradas y utilidades de audio.

const Data = preload("res://scripts/data.gd")
const Sfx = preload("res://scripts/sfx.gd")

signal message(text)
signal dialog(speaker, text, seconds)
signal event(event_name)
signal inventory_changed
signal chest_inventory_changed
signal damaged
signal settings_changed
signal ui_request(what)
signal doc_opened(doc_id)

# Mixamo exporta los personajes mirando a +Z; Godot usa -Z como "adelante".
# Si Lucía camina de espaldas, cambia este valor a false.
const LUCIA_FACING_FLIP := true
const INVENTORY_SLOTS := 8
const SAVE_SLOTS := 3
const SETTINGS_PATH := "user://settings.cfg"

# Se rellena desde user://settings.cfg (lo escribe la pantalla Opciones de la interfaz SD).
var settings: Dictionary = {"tank": true, "quick_turn": true, "auto_aim": true, "ps1": true, "brightness": 1.0, "subtitles": true}
var location: String = "Vestíbulo"
var cam_no: int = 1

var hp: float = 100.0
var max_hp: float = 100.0
var inventory: Array = []
var flags: Dictionary = {}
var docs_read: Array = []
var owned_weapons: Array = ["pistola"]
var weapon: String = "pistola"
var mags: Dictionary = {"pistola": 9, "escopeta": 0, "revolver": 0}
var knife_dur: int = 25
var tapes: int = 3
var play_time: float = 0.0
var stats: Dictionary = {"kills": 0, "saves": 0}
var celador_state: Dictionary = {"active": false, "downs": 0, "pos": [0.0, 0.0, -7.0]}
var pending_state: Dictionary = {}
# chest_inventory: Array[{id, count}] — objetos guardados en el baúl (compartido entre todos los baúles).
var chest_inventory: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_setup_input()
	reload_settings()


# ------------------------------------------------------------ Partida

func new_game() -> void:
	hp = max_hp
	inventory = []
	flags = {}
	docs_read = []
	owned_weapons = ["pistola"]
	weapon = "pistola"
	mags = {"pistola": 9, "escopeta": 0, "revolver": 0}
	knife_dur = 25
	tapes = 3
	play_time = 0.0
	stats = {"kills": 0, "saves": 0}
	celador_state = {"active": false, "downs": 0, "pos": [0.0, 0.0, -7.0]}
	pending_state = {}
	chest_inventory = []
	add_item("balas_9mm", 9)
	inventory_changed.emit()


func weapon_info() -> Dictionary:
	return Data.weapons()[weapon]


func rank_text() -> String:
	return Data.rank(play_time, int(stats["saves"]))


func item_info(id: String) -> Dictionary:
	return Data.items().get(id, {"name": id, "type": "misc", "desc": ""})


func count_item(id: String) -> int:
	var c := 0
	for it in inventory:
		if it["id"] == id:
			c += int(it["count"])
	return c


func has_item(id: String) -> bool:
	return count_item(id) > 0


func add_item(id: String, count: int = 1) -> bool:
	var info := item_info(id)
	if info["type"] == "ammo":
		for it in inventory:
			if it["id"] == id:
				it["count"] = int(it["count"]) + count
				inventory_changed.emit()
				return true
	if inventory.size() >= INVENTORY_SLOTS:
		return false
	inventory.append({"id": id, "count": count})
	inventory_changed.emit()
	return true


func remove_item(id: String, count: int = 1) -> void:
	for i in range(inventory.size() - 1, -1, -1):
		if inventory[i]["id"] == id:
			var left: int = int(inventory[i]["count"]) - count
			if left <= 0:
				inventory.remove_at(i)
			else:
				inventory[i]["count"] = left
			break
	inventory_changed.emit()


# --- Baúl: guardado de objetos entre partidas ------------------------------
# Los baúles son compartidos: un objeto guardado en uno aparece en todos (al estilo RE clásico).

func chest_add(id: String, count: int = 1) -> void:
	var info := item_info(id)
	if info["type"] == "ammo":
		for it in chest_inventory:
			if it["id"] == id:
				it["count"] = int(it["count"]) + count
				chest_inventory_changed.emit()
				return
	chest_inventory.append({"id": id, "count": count})
	chest_inventory_changed.emit()


func chest_remove_at(idx: int, count: int = 1) -> void:
	if idx < 0 or idx >= chest_inventory.size():
		return
	var left: int = int(chest_inventory[idx]["count"]) - count
	if left <= 0:
		chest_inventory.remove_at(idx)
	else:
		chest_inventory[idx]["count"] = left
	chest_inventory_changed.emit()


func chest_count(id: String) -> int:
	var c: int = 0
	for it in chest_inventory:
		if it["id"] == id:
			c += int(it["count"])
	return c


## Intenta sacar del baúl un objeto al inventario. Devuelve true si se movió todo lo pedido.
func chest_take(id: String, count: int = 1) -> bool:
	var in_inv: int = count_item(id)
	var free: int = INVENTORY_SLOTS - in_inv
	if free <= 0:
		return false
	var moved: int = 0
	for i in range(chest_inventory.size() - 1, -1, -1):
		if chest_inventory[i]["id"] == id:
			var avail: int = int(chest_inventory[i]["count"])
			var move: int = mini(mini(avail, free - moved), count)
			if move <= 0:
				continue
			chest_inventory[i]["count"] = avail - move
			if chest_inventory[i]["count"] <= 0:
				chest_inventory.remove_at(i)
			moved += move
	if moved > 0:
		add_item(id, moved)
		chest_inventory_changed.emit()
	return moved >= count


## Intenta guardar un objeto del inventario en el baúl. Devuelve true si procedió.
func chest_store(id: String, count: int = 1) -> bool:
	var in_inv: int = count_item(id)
	if in_inv < count:
		return false
	remove_item(id, count)
	chest_add(id, count)
	return true


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	inventory_changed.emit()


func read_doc(doc_id: String) -> void:
	if not docs_read.has(doc_id):
		docs_read.append(doc_id)
	doc_opened.emit(doc_id)


func flag(key: String) -> bool:
	return bool(flags.get(key, false))


func objective_short() -> String:
	if flag("demo_done"):
		return "Fin de la demo"
	if has_item("llave_biblioteca"):
		return "Ir a la Biblioteca"
	if bool(celador_state["active"]):
		return "Derribar al Celador"
	if has_item("llave_enfermeria") or flag("door:d_pas_enf"):
		return "Registrar Enfermería"
	if has_item("partitura_7"):
		return "Tocar el piano"
	var frags := 0
	for k in ["got:p_part1", "got:p_part2", "got:p_part4"]:
		if flag(k):
			frags += 1
	if flag("door:d_vest_pasillo") or frags > 0:
		return "Partitura (%d/3)" % frags
	if has_item("llave_recepcion"):
		return "Abrir Ala Médica"
	return "Llave de Recepción"


func objective() -> String:
	if flag("demo_done"):
		return "Fin de la demo."
	if has_item("llave_biblioteca"):
		return "Llega a la puerta de la Biblioteca, al norte del Ala Médica."
	if bool(celador_state["active"]):
		return "El Celador tiene la llave de la Biblioteca. Derríbalo (8 disparos) o esquívalo."
	if has_item("llave_enfermeria") or flag("door:d_pas_enf"):
		return "Registra la Enfermería."
	if has_item("partitura_7"):
		return "Toca la partitura en el piano de la Sala de Música."
	var frags := 0
	for k in ["got:p_part1", "got:p_part2", "got:p_part4"]:
		if flag(k):
			frags += 1
	if flag("door:d_vest_pasillo") or frags > 0:
		return "Reúne los 3 fragmentos de la partitura (%d/3) y combínalos en el inventario." % frags
	if has_item("llave_recepcion"):
		return "Abre la puerta norte del Vestíbulo (Ala Médica)."
	return "Busca la llave de Recepción en el vestíbulo."


# ------------------------------------------------------------ Guardado

func slot_path(slot: int) -> String:
	return "user://save_%d.json" % slot

## Acepta tanto el formato nuevo (Array[{id,count}]) como el antiguo
## (Dictionary baul_id -> Array[{id,count}]) y normaliza a Array[{id,count}].
func _normalize_chests(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for it in raw:
			if it is Dictionary and it.has("id"):
				out.append({"id": str(it["id"]), "count": int(it.get("count", 1))})
	elif raw is Dictionary:
		for slot in raw.values():
			if slot is Array:
				for it in slot:
					if it is Dictionary and it.has("id"):
						out.append({"id": str(it["id"]), "count": int(it.get("count", 1))})
	return out



func make_snapshot(pos: Vector3, rot: float, room: String) -> Dictionary:
	return {
		"v": 1, "room": room, "pos": [pos.x, pos.y, pos.z], "rot": rot,
		"hp": hp, "inventory": inventory.duplicate(true), "flags": flags.duplicate(true),
		"docs": docs_read.duplicate(), "owned": owned_weapons.duplicate(), "weapon": weapon,
		"mags": mags.duplicate(), "knife": knife_dur, "tapes": tapes, "time": play_time,
		"stats": stats.duplicate(), "celador": celador_state.duplicate(true),
		"chests": chest_inventory.duplicate(true),
		"date": Time.get_datetime_string_from_system(),
	}


func save_to_slot(slot: int, snap: Dictionary) -> bool:
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(snap))
	f.close()
	return true


func read_slot(slot: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {}
	var f := FileAccess.open(slot_path(slot), FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed
	return {}


func latest_slot() -> int:
	var best := 0
	var best_date := ""
	for s in range(1, SAVE_SLOTS + 1):
		var d := read_slot(s)
		if not d.is_empty() and str(d.get("date", "")) > best_date:
			best_date = str(d.get("date", ""))
			best = s
	return best


func apply_snapshot(d: Dictionary) -> void:
	hp = float(d.get("hp", 100.0))
	inventory = []
	for it in d.get("inventory", []):
		inventory.append({"id": str(it["id"]), "count": int(it["count"])})
	flags = d.get("flags", {}).duplicate()
	docs_read = d.get("docs", []).duplicate()
	owned_weapons = d.get("owned", ["pistola"]).duplicate()
	weapon = str(d.get("weapon", "pistola"))
	var m: Dictionary = d.get("mags", {})
	mags = {"pistola": int(m.get("pistola", 9)), "escopeta": int(m.get("escopeta", 0)), "revolver": int(m.get("revolver", 0))}
	knife_dur = int(d.get("knife", 25))
	tapes = int(d.get("tapes", 3))
	play_time = float(d.get("time", 0.0))
	var s: Dictionary = d.get("stats", {})
	stats = {"kills": int(s.get("kills", 0)), "saves": int(s.get("saves", 0))}
	celador_state = d.get("celador", {"active": false, "downs": 0, "pos": [0.0, 0.0, -7.0]}).duplicate(true)
	pending_state = d
	chest_inventory = _normalize_chests(d.get("chests", []))
	inventory_changed.emit()
	chest_inventory_changed.emit()


# ------------------------------------------------------------ Ajustes

func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")


## Lee los ajustes que guarda la pantalla Opciones (sección [settings]).
func reload_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		settings["tank"] = int(cfg.get_value("settings", "move_style", 0)) == 0
		settings["quick_turn"] = bool(cfg.get_value("settings", "quick_turn", true))
		settings["auto_aim"] = bool(cfg.get_value("settings", "auto_aim", true))
		settings["ps1"] = bool(cfg.get_value("settings", "crt_filter", true))
		settings["brightness"] = 0.5 + float(cfg.get_value("settings", "brightness", 50)) / 100.0
		settings["subtitles"] = bool(cfg.get_value("settings", "subtitles", true))
	settings_changed.emit()


# ------------------------------------------------------------ Utilidades

func msg(text: String) -> void:
	message.emit(text)


func say(speaker: String, text: String, secs: float = 0.0) -> void:
	if secs <= 0.0:
		secs = 2.2 + text.length() * 0.05
	dialog.emit(speaker, text, secs)


func wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _vol_db() -> float:
	return 0.0


func sfx(sound_name: String, db: float = 0.0, pitch: float = 1.0) -> void:
	play_stream(Sfx.get_sound(sound_name), db, pitch)


func play_stream(stream: AudioStream, db: float = 0.0, pitch: float = 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db + _vol_db()
	p.pitch_scale = pitch
	p.bus = "SFX"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func sfx3d(sound_name: String, parent: Node, pos: Vector3, db: float = 0.0, pitch: float = 1.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.get_sound(sound_name)
	p.volume_db = db + _vol_db()
	p.pitch_scale = pitch
	p.unit_size = 5.0
	p.max_distance = 30.0
	p.bus = "SFX"
	parent.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


# ------------------------------------------------------------ Entradas

func _add_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.4)


func _key(action: String, code: Key) -> void:
	_add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	_add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _joy(action: String, button: JoyButton) -> void:
	_add_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	_add_action(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_key("move_forward", KEY_W)
	_key("move_forward", KEY_UP)
	_joy("move_forward", JOY_BUTTON_DPAD_UP)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_key("move_back", KEY_S)
	_key("move_back", KEY_DOWN)
	_joy("move_back", JOY_BUTTON_DPAD_DOWN)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_key("turn_left", KEY_A)
	_key("turn_left", KEY_LEFT)
	_joy("turn_left", JOY_BUTTON_DPAD_LEFT)
	_axis("turn_left", JOY_AXIS_LEFT_X, -1.0)
	_key("turn_right", KEY_D)
	_key("turn_right", KEY_RIGHT)
	_joy("turn_right", JOY_BUTTON_DPAD_RIGHT)
	_axis("turn_right", JOY_AXIS_LEFT_X, 1.0)
	_key("run", KEY_SHIFT)
	_joy("run", JOY_BUTTON_RIGHT_SHOULDER)
	_mouse("aim", MOUSE_BUTTON_RIGHT)
	_key("aim", KEY_CTRL)
	_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_key("fire", KEY_SPACE)
	_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_key("interact", KEY_E)
	_key("interact", KEY_ENTER)
	_joy("interact", JOY_BUTTON_A)
	_key("reload", KEY_R)
	_joy("reload", JOY_BUTTON_X)
	_key("inventory", KEY_TAB)
	_key("inventory", KEY_I)
	_joy("inventory", JOY_BUTTON_Y)
	_key("pause", KEY_ESCAPE)
	_key("pause", KEY_P)
	_joy("pause", JOY_BUTTON_START)
	_key("map", KEY_M)
	_joy("map", JOY_BUTTON_BACK)
	_key("docs", KEY_L)
	_key("flashlight", KEY_F)
	_joy("flashlight", JOY_BUTTON_LEFT_SHOULDER)
	_key("weapon_1", KEY_1)
	_key("weapon_2", KEY_2)
	_key("weapon_3", KEY_3)
