extends Node3D
# Objeto interactuable: recoger objeto/arma, leer documento, grabadora (guardar) y piano.

const Data = preload("res://scripts/data.gd")
const Assets = preload("res://scripts/assets.gd")
const Sfx = preload("res://scripts/sfx.gd")

var kind: String = "pickup"
var id: String = ""
var item_id: String = ""
var weapon_id: String = ""
var count: int = 1
var doc_id: String = ""
var trigger: String = ""
var radius: float = 1.6
var world: Node3D
var visual: Node3D
var base_y: float = 0.0
var t: float = 0.0
var consumed: bool = false


func setup(def: Dictionary, w: Node3D) -> void:
    world = w
    kind = def.get("kind", "pickup")
    id = def["id"]
    item_id = def.get("item", "")
    weapon_id = def.get("weapon", "")
    count = int(def.get("count", 1))
    doc_id = def.get("doc", "")
    trigger = def.get("trigger", "")
    radius = float(def.get("radius", 1.6))
    position = def["pos"]
    base_y = position.y
    t = randf() * 6.0
    add_to_group("interactable")
    match kind:
        "pickup": _build_pickup()
        "weapon": _build_weapon()
        "doc": _build_doc()


func _glow(col: Color) -> void:
    var l := OmniLight3D.new()
    l.light_color = col
    l.light_energy = 0.7
    l.omni_range = 1.8
    l.position = Vector3(0, 0.35, 0)
    add_child(l)


func _box_mesh(size: Vector3, col: Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.roughness = 0.8
    m.emission_enabled = true
    m.emission = col * 0.35
    bm.material = m
    mi.mesh = bm
    return mi


func _build_pickup() -> void:
    var info: Dictionary = Game.item_info(item_id)
    var model_name: String = info.get("model", "")
    if model_name != "":
        visual = Assets.model(model_name)
    else:
        match info["type"]:
            "key": visual = _box_mesh(Vector3(0.16, 0.03, 0.05), Color(0.85, 0.7, 0.25))
            "ammo": visual = _box_mesh(Vector3(0.16, 0.07, 0.1), Color(0.4, 0.45, 0.25))
            "puzzle": visual = _box_mesh(Vector3(0.22, 0.012, 0.16), Color(0.85, 0.8, 0.6))
            _: visual = _box_mesh(Vector3(0.18, 0.1, 0.12), Color(0.85, 0.85, 0.85))
    add_child(visual)
    _glow(Color(1.0, 0.85, 0.5))


func _build_weapon() -> void:
    var w: Dictionary = Data.weapons()[weapon_id]
    visual = Assets.model(w["model"])
    visual.rotation.y = PI * 0.5
    add_child(visual)
    _glow(Color(1.0, 0.7, 0.4))


func _build_doc() -> void:
    visual = _box_mesh(Vector3(0.3, 0.012, 0.22), Color(0.9, 0.88, 0.75))
    visual.rotation.y = randf() * TAU
    add_child(visual)
    _glow(Color(0.9, 0.9, 1.0))


func _process(delta: float) -> void:
    if visual == null or consumed:
        return
    t += delta
    visual.position.y = 0.05 + sin(t * 2.0) * 0.03
    if kind != "doc":
        visual.rotate_y(delta * 0.9)


func get_prompt() -> String:
    match kind:
        "pickup":
            return "Recoger: " + str(Game.item_info(item_id)["name"])
        "weapon":
            return "Recoger: " + str(Data.weapons()[weapon_id]["name"])
        "doc":
            return "Leer: " + str(Data.docs()[doc_id]["title"])
        "save":
            return "Grabadora (cintas: %d)" % Game.tapes
        "piano":
            return "Examinar piano"
    return "Examinar"


func can_interact(p: Node3D) -> bool:
    if consumed:
        return false
    var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
    return d < radius


func interact(p: Node3D) -> void:
    if consumed:
        return
    match kind:
        "pickup": _take_pickup()
        "weapon": _take_weapon()
        "doc": _read_doc()
        "save": Game.ui_request.emit("save")
        "piano": _use_piano(p)


func _finish() -> void:
    consumed = true
    remove_from_group("interactable")
    Game.flags["got:" + id] = true
    queue_free()


func _take_pickup() -> void:
    if not Game.add_item(item_id, count):
        Game.sfx("click")
        Game.msg("No tienes espacio en el inventario.")
        return
    Game.sfx("pickup")
    var nm: String = Game.item_info(item_id)["name"]
    Game.msg("Recogiste: %s%s" % [nm, (" x%d" % count) if count > 1 else ""])
    if trigger != "":
        Game.event.emit(trigger)
    _finish()


func _take_weapon() -> void:
    if not Game.owned_weapons.has(weapon_id):
        Game.owned_weapons.append(weapon_id)
    Game.sfx("pickup")
    Game.msg("Recogiste: " + str(Data.weapons()[weapon_id]["name"]) + " (tecla 2 para equipar)")
    Game.inventory_changed.emit()
    _finish()


func _read_doc() -> void:
    Game.sfx("pickup")
    Game.read_doc(doc_id)
    if trigger != "":
        Game.event.emit(trigger)
    _finish()


func _use_piano(p: Node3D) -> void:
    if Game.flag("piano_done"):
        Game.msg("El compartimento del piano ya está vacío.")
        return
    if not Game.has_item("partitura_7"):
        Game.sfx("click")
        Game.msg("Un piano vertical. Si tuvieras la partitura completa podrías tocar algo.")
        return
    Game.remove_item("partitura_7")
    Game.flags["piano_done"] = true
    p.locked = true
    Game.msg("Colocas la partitura y tocas la melodía...")
    for f in [392.0, 440.0, 523.25, 440.0, 392.0, 329.63, 392.0]:
        Game.play_stream(Sfx.piano(f), -4.0)
        await Game.wait(0.55)
    await Game.wait(0.6)
    Game.sfx("door_locked")
    Game.msg("Se abre un compartimento secreto en el piano.")
    world.spawn_pickup({"id": "p_llave_enfermeria", "item": "llave_enfermeria", "pos": Vector3(global_position.x, 0.12, global_position.z + 0.9)})
    p.locked = false
