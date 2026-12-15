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

signal room_entered(room_id)
signal demo_end

const WALL_T := 0.2
const DOOR_W := 1.3
const DOOR_H := 2.3
const PANEL_T := {"pared": 0.09, "pared_con_reja": 0.16}

var rooms: Dictionary = {}
var doors: Dictionary = {}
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
var enemies_root: Node3D
var items_root: Node3D
var fx_time: float = 0.0
var mateo: Node3D = null
var ending: bool = false


func build(state: Dictionary) -> void:
    _make_environment()
    for r in Data.rooms():
        rooms[r["id"]] = r.duplicate()
        rooms[r["id"]]["cx"] = (float(r["x0"]) + float(r["x1"])) * 0.5
        rooms[r["id"]]["cz"] = (float(r["z0"]) + float(r["z1"])) * 0.5
    for id in rooms:
        _build_room(rooms[id])
    for d in Data.doors():
        _build_door(d)
    _build_props()
    items_root = Node3D.new()
    add_child(items_root)
    for p in Data.pickups():
        if not Game.flag("got:" + str(p["id"])):
            spawn_pickup(p)
    if Game.flag("piano_done") and not Game.flag("got:p_llave_enfermeria"):
        spawn_pickup({"id": "p_llave_enfermeria", "item": "llave_enfermeria", "pos": Vector3(9.4, 0.12, -0.9)})
    enemies_root = Node3D.new()
    add_child(enemies_root)
    for e in Data.enemies():
        if not Game.flag("dead:" + str(e["id"])):
            var en = EnemyScript.new()
            en.setup(e, self)
            enemies_root.add_child(en)
    _build_ghosts()
    _spawn_player(state)
    camera = Camera3D.new()
    camera.fov = 52.0
    camera.near = 0.1
    camera.far = 70.0
    add_child(camera)
    camera.make_current()
    Game.event.connect(_on_event)
    Game.settings_changed.connect(_apply_env)
    if bool(Game.celador_state.get("active", false)):
        var cp: Array = Game.celador_state.get("pos", [0.0, 0.0, -7.0])
        spawn_celador(Vector3(float(cp[0]), 0.0, float(cp[2])))
        if Game.flag("celador_key_dropped") and not Game.flag("got:p_llave_biblioteca") and not Game.has_item("llave_biblioteca"):
            spawn_pickup({"id": "p_llave_biblioteca", "item": "llave_biblioteca", "pos": Vector3(float(cp[0]), 0.12, float(cp[2]))})
    current_room = ""
    _update_camera(0.0, true)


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
    add_child(holder)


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
        add_child(l)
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
        add_child(holder)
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
        add_child(body)


func _build_door(def: Dictionary) -> void:
    var d = DoorScript.new()
    d.setup(def, DOOR_W, DOOR_H)
    add_child(d)
    doors[def["id"]] = d
    var line: float = def["line"]
    var pos: float = def["pos"]
    if def["axis"] == "x":
        _tile("piso", Vector3(pos, 0.0, line), DOOR_W + 0.3, 0.7)
        _tile("piso", Vector3(pos, DOOR_H, line), DOOR_W + 0.3, 0.7, true)
    else:
        _tile("piso", Vector3(line, 0.0, pos), 0.7, DOOR_W + 0.3)
        _tile("piso", Vector3(line, DOOR_H, pos), 0.7, DOOR_W + 0.3, true)


func _build_props() -> void:
    for p in Data.props():
        var holder := Node3D.new()
        holder.position = p["pos"]
        holder.rotation_degrees.y = float(p.get("rot", 0))
        var m: Node3D = Assets.model(p["model"])
        var sc: float = float(p.get("scale", 1.0))
        m.scale = Vector3(sc, sc, sc)
        holder.add_child(m)
        add_child(holder)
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
        var m2: Node3D = Assets.model(s["model"])
        m2.position = s["pos"]
        m2.rotation_degrees.y = float(s.get("rot", 0))
        add_child(m2)


func _build_ghosts() -> void:
    for g in Data.ghosts():
        var n: Node3D = Assets.model(g["model"], true)
        var positions: Array = g["positions"]
        n.position = positions[0]
        n.rotation_degrees.y = float(g.get("rot", 0))
        add_child(n)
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
    var it = InteractScript.new()
    it.setup(def, self)
    items_root.add_child(it)


func spawn_celador(at: Vector3) -> void:
    if celador != null:
        return
    var def: Dictionary = Data.celador().duplicate()
    def["pos"] = at
    celador = CeladorScript.new()
    celador.setup(def, self)
    enemies_root.add_child(celador)


func spawn_mateo() -> Node3D:
    mateo = Assets.model("mateo")
    mateo.position = Vector3(1.6, 0, 0.8)
    mateo.rotation.y = PI * 0.85
    add_child(mateo)
    return mateo


func mateo_leave() -> void:
    if mateo == null:
        return
    var dr = doors["d_vest_musica"]
    var tw := create_tween()
    mateo.rotation.y = -PI * 0.5
    tw.tween_property(mateo, "position", Vector3(5.2, 0, 0), 2.2)
    await tw.finished
    dr.open_door()
    var tw2 := create_tween()
    tw2.tween_property(mateo, "position", Vector3(9.0, 0, 0), 2.0)
    await tw2.finished
    mateo.queue_free()
    mateo = null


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
    for it in get_tree().get_nodes_in_group("interactable"):
        if it.has_method("get_prompt") and "kind" in it and it.kind in ["pickup", "weapon", "doc"]:
            if room_of(it.global_position) == room_id:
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
    var c: Vector3 = d.global_position
    var dist: float = Vector2(from.x - c.x, from.z - c.z).length()
    if dist < 0.9:
        return c + _door_dir(d, a) * 1.6
    return c


# ------------------------------------------------------------ Eventos y bucle

func _on_event(ev: String) -> void:
    if ev == "celador_start" and celador == null:
        Game.celador_state["active"] = true
        spawn_celador(Data.celador()["pos"])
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
        if rid == "biblioteca" and not ending:
            _start_ending()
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
    Game.say("Lucía", "Estanterías hasta el techo... y algo se mueve entre ellas.")
    await Game.wait(4.5)
    demo_end.emit()
