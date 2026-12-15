extends "res://scripts/enemy.gd"
# El Celador: némesis. Persigue entre habitaciones, abre puertas, se oye por las llaves.
# No se puede matar: 8 disparos lo derriban unos segundos y suelta un objeto. Se adapta (más rápido tras cada derribo).

var downs: int = 0
var jingle_t: float = 0.0
var down_time: float = 7.0
var key_item: String = "llave_biblioteca"


func setup(def: Dictionary, w: Node3D) -> void:
    super.setup(def, w)
    state = "chase"
    turn_speed = 4.0
    windup = 0.9
    attack_cd = 2.0
    downs = int(Game.celador_state.get("downs", 0))
    speed *= pow(1.1, downs)


func _st_chase(delta: float) -> void:
    var p = world.player
    if p.dead:
        return
    for d in world.doors.values():
        if not d.is_open and d.global_position.distance_to(global_position) < 2.0:
            d.open_door()
    var diff: Vector3 = p.global_position - global_position
    diff.y = 0.0
    if diff.length() < attack_range and cooldown <= 0.0:
        state = "attack"
        st = 0.0
        velocity = Vector3.ZERO
        return
    jingle_t -= delta
    if jingle_t <= 0.0:
        jingle_t = 0.65
        Game.sfx3d("keys", world, global_position + Vector3(0, 1.0, 0), 1.0, randf_range(0.95, 1.05))
    if diff.length() > attack_range * 0.8:
        _move_toward(world.path_target(global_position, p.global_position), speed, delta)


func _on_hurt() -> void:
    # El Celador no se tambalea con cada bala: solo se derriba al agotar su resistencia.
    pass


func _die() -> void:
    state = "down"
    st = 0.0
    downs += 1
    Game.celador_state["downs"] = downs
    lunge = 0.0
    shape.set_deferred("disabled", true)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(holder, "rotation:x", PI * 0.5, 0.5)
    tw.tween_property(holder, "position:y", 0.15, 0.5)
    Game.sfx3d("door_slam", world, global_position, -6.0, 1.4)
    var drop_at := Vector3(global_position.x, 0.12, global_position.z)
    if not Game.flag("celador_key_dropped"):
        Game.flags["celador_key_dropped"] = true
        world.spawn_pickup({"id": "p_llave_biblioteca", "item": key_item, "pos": drop_at})
        Game.msg("El Celador cae... y suelta algo.")
    else:
        world.spawn_pickup({"id": "drop_%d" % downs, "item": "balas_9mm", "count": 4, "pos": drop_at})
        Game.msg("El Celador cae de nuevo. Suelta munición.")


func _st_down(delta: float) -> void:
    st += delta
    if st >= down_time:
        hp = max_hp
        speed *= 1.1
        state = "chase"
        shape.set_deferred("disabled", false)
        var tw := create_tween()
        tw.set_parallel(true)
        tw.tween_property(holder, "rotation:x", 0.0, 0.6)
        tw.tween_property(holder, "position:y", 0.0, 0.6)
        Game.sfx3d("keys", world, global_position, 3.0, 0.8)
        Game.msg("El Celador se levanta... y es un poco más rápido.")
