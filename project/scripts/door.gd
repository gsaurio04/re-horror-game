extends Node3D
# Puerta con bisagra. Se abre con E (o con llave). El Celador puede abrirlas todas.

const Assets = preload("res://scripts/assets.gd")

var id: String = ""
var room_a: String = ""
var room_b: String = ""
var axis: String = "x"
var lock: String = ""
var label: String = "Puerta"
var is_open: bool = false
var unlocked: bool = false
var radius: float = 1.9
var hinge: Node3D
var body: StaticBody3D
var door_w: float = 1.3
var world: Node = null   # lo asigna world.gd antes de setup()


func setup(def: Dictionary, w: float, h: float) -> void:
    id = def["id"]
    room_a = def["a"]
    room_b = def["b"]
    axis = def["axis"]
    lock = def.get("lock", "")
    label = def.get("name", "Puerta")
    door_w = w
    var line: float = def["line"]
    var pos: float = def["pos"]
    var model_name := "puerta" if def.get("kind", "puerta") == "puerta" else "puerta_oxidada"
    var native_t := 0.20 if model_name == "puerta" else 0.15
    if axis == "x":
        position = Vector3(pos, 0, line)
        rotation.y = PI * 0.5
    else:
        position = Vector3(line, 0, pos)
    hinge = Node3D.new()
    hinge.position = Vector3(0, 0, -w * 0.5)
    add_child(hinge)
    var holder := Node3D.new()
    holder.scale = Vector3(0.09 / native_t, h, w)
    holder.position = Vector3(0, 0, w * 0.5)
    holder.add_child(Assets.model(model_name))
    hinge.add_child(holder)
    body = StaticBody3D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(0.14, h, w)
    cs.shape = bs
    cs.position = Vector3(0, h * 0.5, w * 0.5)
    body.add_child(cs)
    hinge.add_child(body)
    add_to_group("interactable")
    if Game.flag("door:" + id):
        unlocked = true
        # Con salas por puertas la puerta no se queda abierta: cruzarla es una transición. Solo se restaura abierta
        # en el modo antiguo (todas las salas cargadas).
        if world == null or not world.stream_rooms:
            restore_open()


func get_prompt() -> String:
    if lock == "" or unlocked:
        return "Abrir puerta"
    if lock == "codigo":
        return "Cerradura de combinación|Necesita un código de 4 cifras"
    if lock == "bloqueada":
        return "Examinar puerta|Bloqueada desde fuera"
    var nm: String = Game.item_info(lock)["name"]
    if Game.has_item(lock):
        return "Abrir puerta|Usarás: " + nm
    return "Abrir puerta|Necesita: " + nm


func can_interact(p: Node3D) -> bool:
    if is_open:
        return false
    var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
    return d < radius


func interact(_p: Node3D) -> void:
    if is_open:
        return
    if lock == "" or unlocked:
        _pass()
        return
    if lock == "codigo":
        _try_code()
        return
    if lock == "bloqueada":
        Game.sfx("door_locked")
        Game.msg("La puerta se ha bloqueado desde fuera. No hay vuelta atrás.")
        return
    if Game.has_item(lock):
        var nm: String = Game.item_info(lock)["name"]
        Game.remove_item(lock)
        unlocked = true
        Game.msg("Usaste: " + nm)
        _pass()
    else:
        Game.sfx("door_locked")
        var need: String = Game.item_info(lock)["name"]
        Game.msg("Cerrada con llave. Necesitas: " + need)


# Cerradura de combinación: abre la pantalla de cuatro cifras (la misma de las cajas fuertes) y espera el resultado.
func _try_code() -> void:
    Game.ui_request.emit("safe:" + id)
    var result: String = ""
    while result == "":
        var ev = await Game.event
        if ev == "safe_open" or ev == "safe_cancel":
            result = ev
    if result != "safe_open":
        return
    unlocked = true
    Game.sfx("door_open", -6.0)
    Game.msg("La cerradura cede.")
    _pass()


# Cruzar la puerta: con salas por puertas se reproduce la animación de la puerta y se carga la sala siguiente.
func _pass() -> void:
    if world != null and world.stream_rooms and room_b != "":
        unlocked = true
        Game.flags["door:" + id] = true
        Game.sfx("door_open", -6.0)
        world.begin_transition(id)
    else:
        open_door()


func close_door() -> void:
    if not is_open:
        return
    is_open = false
    var tw := create_tween()
    tw.tween_property(hinge, "rotation:y", 0.0, 0.6)
    await tw.finished
    body.collision_layer = 1


func open_door() -> void:
    if is_open:
        return
    is_open = true
    unlocked = true
    Game.flags["door:" + id] = true
    Game.sfx3d("door_open", self, global_position + Vector3(0, 1, 0))
    body.collision_layer = 0
    var tw := create_tween()
    tw.tween_property(hinge, "rotation:y", deg_to_rad(105.0), 0.7)


func restore_open() -> void:
    is_open = true
    body.collision_layer = 0
    hinge.rotation.y = deg_to_rad(105.0)
