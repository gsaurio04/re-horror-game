extends Node3D
# Construye el nivel a partir de Data (salas, muros, puertas, props, objetos, enemigos),
# gestiona las cámaras fijas, las luces, las apariciones y la navegación del Celador.

const Data = preload("res://scripts/data.gd")
const Assets = preload("res://scripts/assets.gd")
const DoorScript = preload("res://scripts/door.gd")
const InteractScript = preload("res://scripts/interactable.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const CeladorScript = preload("res://scripts/celador.gd")
const MateoScript = preload("res://scripts/mateo.gd")
const DoorTransitionScript = preload("res://scripts/door_transition.gd")
const ArchivistaScript = preload("res://scripts/archivista.gd")

# Carga de salas por puertas (estilo Resident Evil): solo existe la sala donde está Lucía. Al cruzar una puerta se
# reproduce la animación de la puerta mientras se prepara la sala siguiente; al terminar, Lucía aparece pegada a la
# puerta de la sala nueva. Pon false para volver al comportamiento anterior (todas las salas cargadas a la vez,
# puertas que se abren con una animación).
const STREAM_ROOMS := true
const CE_HOP_TIME := 6.0     # segundos que tarda el Celador en pasar de una sala a la siguiente cuando no estás en ella
const ARRIVE_DIST := 1.1     # a qué distancia de la puerta aparece Lucía en la sala nueva (metros)


## Datos de una puerta del nivel. Existen siempre, aunque la sala de la puerta no esté cargada (el mapa los usa).
class DoorInfo:
	var id: String = ""
	var room_a: String = ""
	var room_b: String = ""
	var axis: String = "x"
	var lock: String = ""
	var line: float = 0.0
	var pos: float = 0.0
	var is_open: bool:
		get:
			return Game.flag("door:" + id)

	func world_pos() -> Vector3:
		return Vector3(pos, 0.0, line) if axis == "x" else Vector3(line, 0.0, pos)

signal room_entered(room_id)
signal demo_end

const WALL_T := 0.2
const DOOR_W := 1.3
const DOOR_H := 2.3
const PANEL_T := {"pared": 0.09, "pared_con_reja": 0.16}

var rooms: Dictionary = {}
var doors: Dictionary = {}        # id -> DoorInfo (todas las puertas del nivel)
var door_nodes: Dictionary = {}   # id -> Door (solo las de las salas cargadas)
var chunks: Dictionary = {}       # id de sala -> {"root", "items", "enemies"} (solo las salas cargadas)
var runtime_pickups: Dictionary = {}   # objetos soltados en la partida (los del Celador): sobreviven a descargar la sala
var enemy_hp: Dictionary = {}     # vida de los enemigos de salas descargadas
var transitioning: bool = false
var stream_rooms: bool = STREAM_ROOMS   # copia de la constante, para que otros scripts la lean
var ce_room: String = ""          # sala donde está el Celador cuando no está cargado
var ce_timer: float = 0.0
var _target: Node3D = null        # dónde se añaden los nodos mientras se construye una sala
var _prefetch_paths: Array = []
var _prefetched: Dictionary = {}
var player: CharacterBody3D = null
var camera: Camera3D = null
var celador = null
var current_room: String = ""
var cam_points: Array = []
var cam_idx: int = -1
var cam_target: Vector3 = Vector3.ZERO
var lights: Dictionary = {}
var ghosts: Array = []
var env: Environment
var fx_time: float = 0.0
var mateo: Node3D = null
var ending: bool = false


func build(state: Dictionary) -> void:
	_make_environment()
	for r in Data.rooms():
		rooms[r["id"]] = r.duplicate()
		rooms[r["id"]]["cx"] = (float(r["x0"]) + float(r["x1"])) * 0.5
		rooms[r["id"]]["cz"] = (float(r["z0"]) + float(r["z1"])) * 0.5
	for d in Data.doors():
		var di := DoorInfo.new()
		di.id = d["id"]
		di.room_a = d["a"]
		di.room_b = d["b"]
		di.axis = d["axis"]
		di.lock = d.get("lock", "")
		di.line = float(d["line"])
		di.pos = float(d["pos"])
		doors[di.id] = di
	_spawn_player(state)
	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.1
	camera.far = 70.0
	add_child(camera)
	camera.make_current()
	Game.event.connect(_on_event)
	Game.settings_changed.connect(_apply_env)
	if STREAM_ROOMS:
		_load_room(room_of(player.position))
	else:
		for id in rooms:
			_load_room(id)
	if bool(Game.celador_state.get("active", false)):
		var cp: Array = Game.celador_state.get("pos", [0.0, 0.0, -7.0])
		var cpos := Vector3(float(cp[0]), 0.0, float(cp[2]))
		ce_room = room_of(cpos)
		if Game.flag("celador_key_dropped") and not Game.flag("got:p_llave_biblioteca") and not Game.has_item("llave_biblioteca"):
			spawn_pickup({"id": "p_llave_biblioteca", "item": "llave_biblioteca", "pos": Vector3(cpos.x, 0.12, cpos.z), "runtime": true})
		if chunks.has(ce_room):
			spawn_celador(cpos)
		else:
			ce_timer = CE_HOP_TIME
	current_room = ""
	_update_camera(0.0, true)


# ------------------------------------------------------------ Salas (se cargan y descargan por separado)

func _add(n: Node) -> void:
	if _target != null:
		_target.add_child(n)
	else:
		add_child(n)


func _load_room(rid: String) -> void:
	if chunks.has(rid) or not rooms.has(rid):
		return
	var root := Node3D.new()
	root.name = "Sala_" + rid
	add_child(root)
	var items := Node3D.new()
	root.add_child(items)
	var enemies := Node3D.new()
	root.add_child(enemies)
	chunks[rid] = {"root": root, "items": items, "enemies": enemies}
	_target = root
	_build_room(rooms[rid])
	for d in Data.doors():
		if (d["a"] == rid or d["b"] == rid) and not door_nodes.has(d["id"]):
			_build_door(d)
	_build_props(rid)
	_build_ghosts(rid)
	_target = null
	for p in Data.pickups():
		if room_of(p["pos"]) == rid and not Game.flag("got:" + str(p["id"])):
			spawn_pickup(p)
	var piano_key := Vector3(9.4, 0.12, -0.9)
	if room_of(piano_key) == rid and Game.flag("piano_done") and not Game.flag("got:p_llave_enfermeria"):
		spawn_pickup({"id": "p_llave_enfermeria", "item": "llave_enfermeria", "pos": piano_key})
	for k in runtime_pickups.keys():
		var rp: Dictionary = runtime_pickups[k]
		if room_of(rp["pos"]) == rid and not Game.flag("got:" + str(rp["id"])):
			spawn_pickup(rp)
	for e in Data.enemies():
		if str(e.get("room", "")) == rid and not Game.flag("dead:" + str(e["id"])):
			var en = EnemyScript.new()
			en.setup(e, self)
			if enemy_hp.has(e["id"]):
				en.hp = float(enemy_hp[e["id"]])
			enemies.add_child(en)
	for a in Data.archivistas():
		if str(a.get("room", "")) == rid:
			var ar = ArchivistaScript.new()
			ar.setup(a, self)
			root.add_child(ar)


func _unload_room(rid: String) -> void:
	if not chunks.has(rid):
		return
	var ch: Dictionary = chunks[rid]
	var root: Node3D = ch["root"]
	for en in (ch["enemies"] as Node3D).get_children():
		if en != celador and "hp" in en and "id" in en:
			enemy_hp[str(en.id)] = float(en.hp)
	for did in door_nodes.keys():
		var dn = door_nodes[did]
		if not is_instance_valid(dn) or root.is_ancestor_of(dn):
			door_nodes.erase(did)
	lights.erase(rid)
	var keep: Array = []
	for g in ghosts:
		if is_instance_valid(g["node"]) and not root.is_ancestor_of(g["node"]):
			keep.append(g)
	ghosts = keep
	root.queue_free()
	chunks.erase(rid)


# ------------------------------------------------------------ Cambio de sala por puerta

## La puerta pide cruzar: door_transition.gd reproduce la animación y, al terminar, llama a complete_transition().
func begin_transition(door_id: String) -> void:
	if transitioning or not STREAM_ROOMS or not doors.has(door_id):
		return
	transitioning = true
	player.locked = true
	var tr = DoorTransitionScript.new()
	tr.world = self
	tr.door_id = door_id
	get_tree().root.add_child(tr)   # fuera del SubViewport de baja resolución: el video se ve a pantalla completa


func cancel_transition() -> void:
	transitioning = false
	if player != null:
		player.locked = false


func _other_room(di: DoorInfo, from_room: String) -> String:
	return di.room_b if di.room_a == from_room else di.room_a


## Empieza a leer en segundo plano los modelos pesados (enemigos) de la sala de destino, mientras suena la animación.
func prefetch_for_door(door_id: String) -> void:
	_prefetch_paths.clear()
	_prefetched.clear()
	if not doors.has(door_id):
		return
	var to: String = _other_room(doors[door_id], room_of(player.global_position))
	for e in Data.enemies():
		if str(e.get("room", "")) == to and not Game.flag("dead:" + str(e["id"])):
			for pth in EnemyScript.prefetch_paths(e):
				if not _prefetch_paths.has(pth):
					_prefetch_paths.append(pth)
	if bool(Game.celador_state.get("active", false)) and ce_room == to:
		for pth in EnemyScript.prefetch_paths(Data.celador()):
			if not _prefetch_paths.has(pth):
				_prefetch_paths.append(pth)
	for pth in _prefetch_paths:
		ResourceLoader.load_threaded_request(pth)


## Recoge lo que terminó de cargarse (así Godot lo mantiene en memoria y construir la sala es instantáneo).
func finish_prefetch() -> void:
	for pth in _prefetch_paths:
		if ResourceLoader.load_threaded_get_status(pth) == ResourceLoader.THREAD_LOAD_LOADED:
			_prefetched[pth] = ResourceLoader.load_threaded_get(pth)
	_prefetch_paths.clear()


func complete_transition(door_id: String) -> void:
	if not transitioning or not doors.has(door_id):
		transitioning = false
		return
	var di: DoorInfo = doors[door_id]
	var from_room: String = room_of(player.global_position)
	var to_room: String = _other_room(di, from_room)
	# Si el Celador estaba en la sala, deja de existir físicamente y llegará más tarde por esta misma puerta.
	if celador != null and is_instance_valid(celador):
		var cpos: Vector3 = celador.global_position
		Game.celador_state["pos"] = [cpos.x, cpos.y, cpos.z]
		ce_room = room_of(cpos)
		var delay: float = cpos.distance_to(di.world_pos()) / maxf(celador.speed, 0.5) + 1.0
		if celador.state == "down":
			delay = maxf(0.0, celador.down_time - celador.st) + 2.0
		ce_timer = clampf(delay, 2.0, 14.0)
		celador.queue_free()
		celador = null
	_unload_room(from_room)
	_load_room(to_room)
	# Lucía aparece pegada a la puerta de la sala nueva, mirando hacia dentro.
	var dir: Vector3 = _door_dir(di, from_room)
	player.global_position = di.world_pos() + dir * ARRIVE_DIST
	player.rotation.y = atan2(-dir.x, -dir.z)
	player.velocity = Vector3.ZERO
	current_room = ""
	_update_camera(0.0, true)
	transitioning = false


## Mientras el Celador no está cargado, avanza una sala cada CE_HOP_TIME segundos hacia la sala de Lucía.
func _celador_abstract(delta: float) -> void:
	if not STREAM_ROOMS or transitioning or get_tree().paused:
		return
	if celador != null or not bool(Game.celador_state.get("active", false)):
		return
	ce_timer -= delta
	if ce_timer > 0.0:
		return
	var here: String = room_of(player.global_position)
	if ce_room == "":
		var cp: Array = Game.celador_state.get("pos", [0.0, 0.0, -7.0])
		ce_room = room_of(Vector3(float(cp[0]), 0.0, float(cp[2])))
	if ce_room == here:
		var sp: Array = Game.celador_state.get("pos", [0.0, 0.0, -7.0])
		var spos := Vector3(float(sp[0]), 0.0, float(sp[2]))
		if room_of(spos) != here:
			# su última posición guardada era de otra sala: aparece en el centro de esta
			spos = Vector3(float(rooms[here]["cx"]), 0.0, float(rooms[here]["cz"]))
		spawn_celador(spos)
		ce_timer = 1.0
		return
	var path: Array = _room_path(ce_room, here)
	if path.is_empty():
		ce_timer = CE_HOP_TIME
		return
	var di: DoorInfo = path[0]
	var prev: String = ce_room
	ce_room = _other_room(di, prev)
	if ce_room == here:
		_celador_enters(di, prev)
	else:
		ce_timer = CE_HOP_TIME
		if path.size() == 2:
			Game.sfx("keys", -10.0, randf_range(0.9, 1.0))   # ya está en la sala de al lado


func _close_door_later(dn, secs: float) -> void:
	await get_tree().create_timer(secs).timeout
	if is_instance_valid(dn):
		dn.close_door()


func _celador_enters(di: DoorInfo, from_room: String) -> void:
	var dir: Vector3 = _door_dir(di, from_room)
	var at: Vector3 = di.world_pos() + dir * 0.9
	var dn = door_nodes.get(di.id)
	if dn != null and is_instance_valid(dn):
		dn.open_door()
		_close_door_later(dn, 3.0)
	spawn_celador(at)
	if celador != null:
		celador.rotation.y = atan2(-dir.x, -dir.z)
	Game.sfx("keys", 0.0)


# ------------------------------------------------------------ Entorno

func _make_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.22, 0.28)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.055, 0.07)
	env.fog_density = 0.03
	env.adjustment_enabled = true
	_apply_env()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _apply_env() -> void:
	if env != null:
		env.adjustment_brightness = float(Game.settings["brightness"])


# ------------------------------------------------------------ Construcción de salas

func _tile(model_name: String, pos: Vector3, sx: float, sz: float, flip: bool = false) -> void:
	var holder := Node3D.new()
	holder.add_child(Assets.model(model_name))
	holder.scale = Vector3(sx, 1.0, sz)
	holder.position = pos
	if flip:
		holder.rotation.x = PI
	_add(holder)


func _build_room(r: Dictionary) -> void:
	var x0: float = r["x0"]
	var z0: float = r["z0"]
	var w: float = float(r["x1"]) - x0
	var d: float = float(r["z1"]) - z0
	var h: float = r["h"]
	var nx: int = maxi(1, int(ceil(w / 3.0)))
	var nz: int = maxi(1, int(ceil(d / 3.0)))
	var tw: float = w / nx
	var td: float = d / nz
	for i in nx:
		for j in nz:
			var c := Vector3(x0 + tw * (i + 0.5), 0.0, z0 + td * (j + 0.5))
			_tile("piso", c, tw + 0.02, td + 0.02)
			_tile("piso", Vector3(c.x, h, c.z), tw + 0.02, td + 0.02, true)
	_build_walls(r)
	var arr: Array = []
	var idx := 0
	for lp in r["lights"]:
		var l := OmniLight3D.new()
		l.light_color = r["light"]
		l.light_energy = float(r["energy"])
		l.omni_range = float(r["range"])
		l.shadow_enabled = (idx == 0)
		l.position = lp
		l.set_meta("base", float(r["energy"]))
		l.set_meta("ph", randf() * 6.0)
		_add(l)
		arr.append(l)
		idx += 1
	lights[r["id"]] = arr


func _build_walls(r: Dictionary) -> void:
	var T := WALL_T
	var h: float = r["h"]
	var sides: Array = [
		["x", float(r["z0"]) - T * 0.5, float(r["x0"]) - T, float(r["x1"]) + T],
		["x", float(r["z1"]) + T * 0.5, float(r["x0"]) - T, float(r["x1"]) + T],
		["z", float(r["x0"]) - T * 0.5, float(r["z0"]), float(r["z1"])],
		["z", float(r["x1"]) + T * 0.5, float(r["z0"]), float(r["z1"])],
	]
	for s in sides:
		var axis: String = s[0]
		var line: float = s[1]
		var a0: float = s[2]
		var a1: float = s[3]
		var gaps: Array = []
		for d in Data.doors():
			var dp: float = float(d["pos"])
			if d["axis"] == axis and absf(float(d["line"]) - line) < 0.45 and dp > a0 and dp < a1:
				gaps.append(dp)
		gaps.sort()
		var cur: float = a0
		for g in gaps:
			_wall_span(axis, line, cur, g - DOOR_W * 0.5, 0.0, h)
			_wall_span(axis, line, g - DOOR_W * 0.5, g + DOOR_W * 0.5, DOOR_H, h)
			cur = g + DOOR_W * 0.5
		_wall_span(axis, line, cur, a1, 0.0, h)


func _wall_span(axis: String, line: float, a0: float, a1: float, y0: float, y1: float) -> void:
	var wlen: float = a1 - a0
	if wlen < 0.02 or y1 - y0 < 0.02:
		return
	var n: int = maxi(1, int(ceil(wlen / 3.2)))
	var wi: float = wlen / n
	for i in n:
		var c: float = a0 + wi * (i + 0.5)
		var model_name := "pared"
		if axis == "z" and absf(line + 6.1) < 0.05 and c > 1.0 and c < 4.5 and y0 == 0.0:
			model_name = "pared_con_reja"
		var holder := Node3D.new()
		holder.add_child(Assets.model(model_name))
		holder.scale = Vector3(WALL_T / float(PANEL_T[model_name]), y1 - y0, wi + 0.01)
		if axis == "x":
			holder.position = Vector3(c, y0, line)
			holder.rotation.y = PI * 0.5
		else:
			holder.position = Vector3(line, y0, c)
		_add(holder)
	if y0 == 0.0:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var mid: float = (a0 + a1) * 0.5
		if axis == "x":
			bs.size = Vector3(wlen, y1, WALL_T + 0.1)
			body.position = Vector3(mid, y1 * 0.5, line)
		else:
			bs.size = Vector3(WALL_T + 0.1, y1, wlen)
			body.position = Vector3(line, y1 * 0.5, mid)
		cs.shape = bs
		body.add_child(cs)
		_add(body)


func _build_door(def: Dictionary) -> void:
	var d = DoorScript.new()
	d.world = self
	d.setup(def, DOOR_W, DOOR_H)
	_add(d)
	door_nodes[def["id"]] = d
	var line: float = def["line"]
	var pos: float = def["pos"]
	if def["axis"] == "x":
		_tile("piso", Vector3(pos, 0.0, line), DOOR_W + 0.3, 0.7)
		_tile("piso", Vector3(pos, DOOR_H, line), DOOR_W + 0.3, 0.7, true)
	else:
		_tile("piso", Vector3(line, 0.0, pos), 0.7, DOOR_W + 0.3)
		_tile("piso", Vector3(line, DOOR_H, pos), 0.7, DOOR_W + 0.3, true)


func _build_props(rid: String) -> void:
	for p in Data.props():
		if room_of(p["pos"]) != rid:
			continue
		var holder := Node3D.new()
		holder.position = p["pos"]
		holder.rotation_degrees.y = float(p.get("rot", 0))
		var m: Node3D = Assets.model(p["model"])
		var sc: float = float(p.get("scale", 1.0))
		m.scale = Vector3(sc, sc, sc)
		holder.add_child(m)
		_add(holder)
		if p.has("box"):
			var bsz: Vector3 = p["box"]
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = bsz
			cs.shape = bs
			cs.position = Vector3(0, bsz.y * 0.5, 0)
			body.add_child(cs)
			holder.add_child(body)
	for s in Data.scenery():
		if room_of(s["pos"]) != rid:
			continue
		var m2: Node3D = Assets.model(s["model"])
		m2.position = s["pos"]
		m2.rotation_degrees.y = float(s.get("rot", 0))
		_add(m2)


func _build_ghosts(rid: String) -> void:
	for g in Data.ghosts():
		var gpos: Array = g["positions"]
		if room_of(gpos[0]) != rid:
			continue
		var n: Node3D = Assets.model(g["model"], true)
		var positions: Array = g["positions"]
		n.position = positions[0]
		n.rotation_degrees.y = float(g.get("rot", 0))
		_add(n)
		Assets.set_alpha(n, 0.0)
		ghosts.append({"node": n, "positions": positions, "fade": float(g["fade_dist"]), "max": float(g["alpha"]), "a": 0.0})


func _spawn_player(state: Dictionary) -> void:
	player = PlayerScript.new()
	player.world = self
	var pos := Vector3(0, 0, 3.6)
	var rot := 0.0
	if state.has("pos"):
		var pp: Array = state["pos"]
		pos = Vector3(float(pp[0]), 0.0, float(pp[2]))
		rot = float(state.get("rot", 0.0))
	player.position = pos
	player.rotation.y = rot
	add_child(player)


# ------------------------------------------------------------ Objetos

func spawn_pickup(def: Dictionary) -> void:
	if def.get("runtime", false):
		runtime_pickups[str(def["id"])] = def
	var rid: String = room_of(def["pos"])
	if not chunks.has(rid):
		return
	var it = InteractScript.new()
	it.setup(def, self)
	(chunks[rid]["items"] as Node3D).add_child(it)


func spawn_celador(at: Vector3) -> void:
	if celador != null:
		return
	var rid: String = room_of(at)
	if not chunks.has(rid):
		return
	var def: Dictionary = Data.celador().duplicate()
	def["pos"] = at
	celador = CeladorScript.new()
	celador.setup(def, self)
	(chunks[rid]["enemies"] as Node3D).add_child(celador)


func spawn_mateo() -> Node3D:
	mateo = MateoScript.new()
	mateo.position = Vector3(1.6, 0, 0.8)
	mateo.rotation.y = PI * 0.85
	add_child(mateo)
	return mateo


func mateo_leave() -> void:
	if mateo == null:
		return
	var dr = door_nodes.get("d_vest_musica")
	var tw := create_tween()
	mateo.rotation.y = -PI * 0.5
	if mateo.has_method("play_anim"):
		mateo.call("play_anim", "walk", 1.3)
	tw.tween_property(mateo, "position", Vector3(5.2, 0, 0), 2.2)
	await tw.finished
	if dr != null:
		dr.open_door()
	var tw2 := create_tween()
	# Con salas por puertas, la Sala de Música no está cargada: Mateo se pierde justo al cruzar la puerta.
	tw2.tween_property(mateo, "position", Vector3(6.9 if STREAM_ROOMS else 9.0, 0, 0), 1.0 if STREAM_ROOMS else 2.0)
	await tw2.finished
	mateo.queue_free()
	mateo = null
	if STREAM_ROOMS and dr != null and is_instance_valid(dr):
		await get_tree().create_timer(0.4).timeout
		if is_instance_valid(dr):
			dr.close_door()


func spark(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 0.04)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = m
	p.mesh = bm
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func items_left_in(room_id: String) -> int:
	var n := 0
	for p in Data.pickups():
		var k: String = str(p.get("kind", "pickup"))
		if k in ["pickup", "weapon", "doc"] and room_of(p["pos"]) == room_id and not Game.flag("got:" + str(p["id"])):
			n += 1
	for key in runtime_pickups.keys():
		var rp: Dictionary = runtime_pickups[key]
		if room_of(rp["pos"]) == room_id and not Game.flag("got:" + str(rp["id"])):
			n += 1
	if Game.flag("piano_done") and room_of(Vector3(9.4, 0.12, -0.9)) == room_id and not Game.flag("got:p_llave_enfermeria"):
		n += 1
	return n


# ------------------------------------------------------------ Navegación

func room_of(p: Vector3) -> String:
	var best := ""
	var bd := 1e9
	for id in rooms:
		var r: Dictionary = rooms[id]
		var dx: float = maxf(maxf(float(r["x0"]) - p.x, 0.0), p.x - float(r["x1"]))
		var dz: float = maxf(maxf(float(r["z0"]) - p.z, 0.0), p.z - float(r["z1"]))
		var d: float = dx * dx + dz * dz
		if d < bd:
			bd = d
			best = id
	return best


func _room_path(from_room: String, to_room: String) -> Array:
	var queue: Array = [from_room]
	var came: Dictionary = {from_room: null}
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to_room:
			break
		for d in doors.values():
			var other := ""
			if d.room_a == cur:
				other = d.room_b
			elif d.room_b == cur:
				other = d.room_a
			if other != "" and not came.has(other):
				came[other] = [cur, d]
				queue.append(other)
	var path: Array = []
	var node: String = to_room
	while came.has(node) and came[node] != null:
		var step: Array = came[node]
		path.push_front(step[1])
		node = step[0]
	return path


func _door_dir(d, from_room: String) -> Vector3:
	var other: String = d.room_b if d.room_a == from_room else d.room_a
	if other == "" or not rooms.has(other):
		return Vector3.ZERO
	var a: Dictionary = rooms[from_room]
	var b: Dictionary = rooms[other]
	if d.axis == "x":
		return Vector3(0, 0, signf(float(b["cz"]) - float(a["cz"])))
	return Vector3(signf(float(b["cx"]) - float(a["cx"])), 0, 0)


func path_target(from: Vector3, to: Vector3) -> Vector3:
	var a: String = room_of(from)
	var b: String = room_of(to)
	if a == b:
		return to
	var path: Array = _room_path(a, b)
	if path.is_empty():
		return to
	var d = path[0]
	var c: Vector3 = d.world_pos()
	var dist: float = Vector2(from.x - c.x, from.z - c.z).length()
	if dist < 0.9:
		return c + _door_dir(d, a) * 1.6
	return c


# ------------------------------------------------------------ Eventos y bucle

func _on_event(ev: String) -> void:
	if ev == "final_c_note":
		Game.flags["final_c"] = true   # la nota de la Habitación 13 desbloquea el Final C
	if ev == "celador_start" and celador == null:
		Game.celador_state["active"] = true
		var spos: Vector3 = Data.celador()["pos"]
		if chunks.has(room_of(spos)):
			spawn_celador(spos)
		else:
			ce_room = room_of(spos)
			ce_timer = 3.0
		Game.sfx("keys", 2.0)
		Game.msg("Oyes un tintineo de llaves en el pasillo...")
		Game.say("Lucía", "Eso son llaves... y se acercan.")


func _process(delta: float) -> void:
	fx_time += delta
	if player == null:
		return
	_update_camera(delta, false)
	_update_ghosts(delta)
	_update_lights()
	_celador_abstract(delta)
	if celador != null:
		var p: Vector3 = celador.global_position
		Game.celador_state["pos"] = [p.x, p.y, p.z]


func _cam_candidates(rid: String) -> Array:
	var r: Dictionary = rooms[rid]
	var x0: float = r["x0"]
	var x1: float = r["x1"]
	var z0: float = r["z0"]
	var z1: float = r["z1"]
	var y: float = float(r["h"]) - 0.4
	var pts: Array = []
	if (z1 - z0) > (x1 - x0) * 2.5:
		pts.append(Vector3((x0 + x1) * 0.5, y, z1 - 0.4))
		pts.append(Vector3((x0 + x1) * 0.5, y, z0 + 0.4))
	elif (x1 - x0) > (z1 - z0) * 2.5:
		pts.append(Vector3(x1 - 0.4, y, (z0 + z1) * 0.5))
		pts.append(Vector3(x0 + 0.4, y, (z0 + z1) * 0.5))
	else:
		pts.append(Vector3(x0 + 0.5, y, z0 + 0.5))
		pts.append(Vector3(x1 - 0.5, y, z0 + 0.5))
		pts.append(Vector3(x0 + 0.5, y, z1 - 0.5))
		pts.append(Vector3(x1 - 0.5, y, z1 - 0.5))
	return pts


func _update_camera(delta: float, force: bool) -> void:
	if player == null or camera == null:
		return
	var pp: Vector3 = player.global_position
	var rid: String = room_of(pp)
	if rid != current_room:
		current_room = rid
		cam_points = _cam_candidates(rid)
		cam_idx = -1
		if not Game.flag("visited:" + rid):
			Game.flags["visited:" + rid] = true
		room_entered.emit(rid)
	var best := 0
	var bestd := -1.0
	for i in cam_points.size():
		var dd: float = (cam_points[i] as Vector3).distance_to(pp)
		if dd > bestd:
			bestd = dd
			best = i
	var cut := false
	if cam_idx == -1:
		cam_idx = best
		cut = true
	else:
		var curd: float = (cam_points[cam_idx] as Vector3).distance_to(pp)
		if curd < bestd * 0.6 and best != cam_idx:
			cam_idx = best
			cut = true
	camera.global_position = cam_points[cam_idx]
	Game.location = str(rooms[rid]["name"])
	Game.cam_no = cam_idx + 1
	var want: Vector3 = pp + Vector3(0, 1.0, 0)
	if cut or force:
		cam_target = want
	else:
		cam_target = cam_target.lerp(want, clampf(7.0 * delta, 0.0, 1.0))
	if camera.global_position.distance_to(cam_target) > 0.1:
		camera.look_at(cam_target, Vector3.UP)


func _update_ghosts(delta: float) -> void:
	for g in ghosts:
		var n: Node3D = g["node"]
		var d: float = player.global_position.distance_to(n.global_position)
		var want: float = g["max"]
		if d < g["fade"]:
			want = 0.0
		var old: float = g["a"]
		g["a"] = move_toward(old, want, delta * 1.2)
		if g["a"] != old:
			Assets.set_alpha(n, g["a"])
			n.visible = g["a"] > 0.02
		if g["a"] <= 0.01 and d > g["fade"] + 2.5 and g["positions"].size() > 1:
			n.position = g["positions"].pick_random()


func _update_lights() -> void:
	var near: Array = [current_room]
	for d in doors.values():
		if d.room_a == current_room:
			near.append(d.room_b)
		elif d.room_b == current_room:
			near.append(d.room_a)
	for id in lights:
		var on: bool = near.has(id)
		var i := 0
		for l in lights[id]:
			l.visible = on
			# Las sombras de luces omnidireccionales son carísimas: solo la luz principal de la sala actual las proyecta.
			var want_shadow: bool = on and i == 0 and id == current_room
			if l.shadow_enabled != want_shadow:
				l.shadow_enabled = want_shadow
			if on:
				var base: float = l.get_meta("base")
				var ph: float = l.get_meta("ph")
				var k: float = 0.93 + 0.07 * sin(fx_time * 9.0 + ph)
				if id == "pasillo" and fmod(fx_time * 0.7 + ph, 5.0) < 0.12:
					k = 0.25
				l.light_energy = base * k
			i += 1


func _start_ending() -> void:
	ending = true
	Game.flags["demo_done"] = true
	Game.say("Lucía", "Un pasadizo detrás de la estantería... y huele a agua estancada. Las termas.")
	await Game.wait(4.5)
	demo_end.emit()
