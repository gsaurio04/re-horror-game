extends CharacterBody3D
# Lucía Ferrer: controles tanque, apuntado con auto-apuntado, disparo, recarga, linterna e interacción.

signal died(cause)
signal prompt_changed(text)

const Data = preload("res://scripts/data.gd")
const Assets = preload("res://scripts/assets.gd")

const LUCIA_DIR := "res://assets/characters/lucia/"
# nombre interno -> posibles nombres de archivo (acepta guion bajo, espacios y mayúsculas distintas)
const ANIM_FILES := {
    "idle": ["Idle.fbx", "idle.fbx"],
    "walk": ["caminar.fbx", "Walk.fbx", "walk.fbx"],
    "run": ["run.fbx", "Run.fbx"],
    "aim": ["Pistol_Idle.fbx", "Pistol Idle.fbx", "pistol_idle.fbx", "pistol idle.fbx", "aim.fbx"],   # sujetar/apuntar el arma
    "back": ["Backward_Right_Turn.fbx", "Backward Right Turn.fbx", "backward_right_turn.fbx", "backward right turn.fbx", "Walking_Backward_Arc_Right.fbx", "Walking Backward Arc Right.fbx", "walking_backward_arc_right.fbx", "walking backward arc right.fbx", "Backwards_Rifle_Walk.fbx", "Backwards Rifle Walk.fbx", "backwards_rifle_walk.fbx", "backwards rifle walk.fbx"],
    "dying": ["Dying.fbx", "dying.fbx"],
    "hurt": ["Injured_Walking.fbx", "Injured Walking.fbx", "injured_walking.fbx", "injured walking.fbx"],   # caminar herida
}
const LOW_HP_RATIO := 0.35   # por debajo de este % de vida camina herida (igual que el latido del HUD)
# Ajuste fino del arma respecto a las manos (x = derecha, y = arriba, z = adelante, en metros).
const WEAPON_HAND_OFFSET := Vector3(0.0, 0.03, -0.05)
const ONE_SHOT_ANIMS := ["dying"]   # se reproducen una vez y se quedan en el último cuadro
const TARGET_HEIGHT := 2.2    # altura de Lucía en metros (las puertas miden 2.3)
const HEIGHT_K := TARGET_HEIGHT / 1.70   # factor para alturas de linterna, arma y disparo
const WALK_SPEED := 2.3
const RUN_SPEED := 4.2
const BACK_SPEED := 1.4
const TURN_SPEED := 2.7

var world: Node3D
var visual: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var dead: bool = false
var locked: bool = false
var aiming: bool = false
var reloading: bool = false
var fire_t: float = 0.0
var invuln: float = 0.0
var step_t: float = 0.0
var block_t: float = 0.0
var flash_t: float = 0.0
var ammo_show: float = 0.0
var quick_turning: bool = false
var cur_anim: String = ""
var prompt: String = ""
var weapon_node: Node3D
var weapon_name: String = ""
var muzzle: OmniLight3D
var flashlight: SpotLight3D

# --- Ajuste de pies al suelo (corrige que el modelo flote sobre el piso) ---
const FOOT_SOLE_OFFSET := 0.07   # distancia hueso del pie -> suela (solo si el esqueleto no tiene huesos de dedos)
const FOOT_EXTRA_LIFT := 0.0     # ajuste fino manual en metros (positivo = sube el modelo, negativo = lo baja)
const FOOT_CALIB_START := 0.25   # segundos a esperar tras cambiar de animación (deja pasar la mezcla)
const FOOT_CALIB_END := 1.1      # segundos durante los que se mide el punto más bajo de los pies
var hand_bones: PackedInt32Array = PackedInt32Array()
var foot_bones: PackedInt32Array = PackedInt32Array()
var foot_extra: float = 0.0
var base_vis_y: float = 0.0
var foot_offsets: Dictionary = {}
var calib_anim: String = ""
var calib_t: float = 0.0
var calib_min: float = INF


func _ready() -> void:
    collision_layer = 2
    collision_mask = 1 | 4
    motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
    var cs := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.32
    cap.height = TARGET_HEIGHT
    cs.shape = cap
    cs.position = Vector3(0, TARGET_HEIGHT * 0.5, 0)
    add_child(cs)
    _build_visual()
    muzzle = OmniLight3D.new()
    muzzle.light_color = Color(1.0, 0.8, 0.5)
    muzzle.light_energy = 0.0
    muzzle.omni_range = 5.0
    muzzle.position = Vector3(0.2, 1.3 * HEIGHT_K, -0.7)
    add_child(muzzle)
    flashlight = SpotLight3D.new()
    flashlight.light_color = Color(1.0, 0.95, 0.8)
    flashlight.light_energy = 2.2
    flashlight.spot_range = 9.0
    flashlight.spot_angle = 38.0
    flashlight.position = Vector3(0.15, 1.35 * HEIGHT_K, -0.3)
    add_child(flashlight)
    _equip_visual()


# ------------------------------------------------------------ Visual y animaciones

func _build_visual() -> void:
    visual = Node3D.new()
    add_child(visual)
    var packed = load("res://assets/characters/lucia/lucia_base.fbx")
    if packed == null:
        var mi := MeshInstance3D.new()
        var cm := CapsuleMesh.new()
        cm.radius = 0.3
        cm.height = TARGET_HEIGHT
        mi.mesh = cm
        mi.position.y = TARGET_HEIGHT * 0.5
        visual.add_child(mi)
        return
    var model: Node3D = packed.instantiate()
    visual.add_child(model)
    Assets.style(model)
    if Game.LUCIA_FACING_FLIP:
        visual.rotation.y = PI
    _fit_height(model)
    var aps := model.find_children("*", "AnimationPlayer", true, false)
    if aps.size() > 0:
        anim = aps[0]
    else:
        # El modelo base (T-pose) puede no traer animaciones: Godot entonces no crea AnimationPlayer.
        anim = AnimationPlayer.new()
        anim.name = "LuciaAnim"
        model.add_child(anim)
        anim.root_node = NodePath("..")
    skeleton = _find_skeleton(model)
    base_vis_y = visual.position.y
    _find_foot_bones()
    _find_hand_bones()
    _load_animations()


# Busca los huesos que tocan el suelo: dedos (Toe_End / ToeBase) o, si no hay, los pies.
func _find_foot_bones() -> void:
    foot_bones = PackedInt32Array()
    foot_extra = FOOT_SOLE_OFFSET
    if skeleton == null:
        return
    var toe_end := PackedInt32Array()
    var toe := PackedInt32Array()
    var foot := PackedInt32Array()
    for b in skeleton.get_bone_count():
        var n := skeleton.get_bone_name(b).to_lower()
        if n.contains("toe_end") or n.contains("toeend"):
            toe_end.append(b)
        elif n.contains("toe"):
            toe.append(b)
        elif n.ends_with("foot"):
            foot.append(b)
    if toe_end.size() > 0:
        foot_bones = toe_end
        foot_extra = 0.0
    elif toe.size() > 0:
        foot_bones = toe
        foot_extra = 0.015
    else:
        foot_bones = foot


# Huesos de las manos (muñecas): el arma se coloca entre ellos.
func _find_hand_bones() -> void:
    hand_bones = PackedInt32Array()
    if skeleton == null:
        return
    for b in skeleton.get_bone_count():
        var n := skeleton.get_bone_name(b).to_lower()
        if n.ends_with("righthand") or n.ends_with("lefthand"):
            hand_bones.append(b)


# Coloca el arma (y la boca del cañón) donde están las manos de Lucía en la animación actual.
func _follow_hand() -> void:
    if weapon_node == null or not weapon_node.visible or skeleton == null or hand_bones.is_empty():
        return
    var inv: Transform3D = global_transform.affine_inverse()
    var sum := Vector3.ZERO
    for b in hand_bones:
        sum += inv * (skeleton.global_transform * skeleton.get_bone_global_pose(b).origin)
    var hand: Vector3 = sum / float(hand_bones.size()) + WEAPON_HAND_OFFSET
    var len_w: float = float(Data.weapons()[Game.weapon]["len"])
    weapon_node.position = Vector3(hand.x, hand.y, hand.z - len_w * 0.4)
    muzzle.position = Vector3(hand.x, hand.y, hand.z - len_w * 0.9 - 0.05)


# Altura (en el espacio del jugador) del punto más bajo de los pies en la pose actual.
func _lowest_foot_y() -> float:
    var inv: Transform3D = global_transform.affine_inverse()
    var low: float = INF
    for b in foot_bones:
        var p: Vector3 = inv * (skeleton.global_transform * skeleton.get_bone_global_pose(b).origin)
        low = minf(low, p.y)
    return low - foot_extra


# Mantiene las suelas de Lucía exactamente sobre el piso (y = 0) en cada animación.
func _process(delta: float) -> void:
    _follow_hand()
    if dead or skeleton == null or visual == null or foot_bones.is_empty() or cur_anim == "":
        return
    if cur_anim != calib_anim:
        calib_anim = cur_anim
        calib_t = 0.0
        calib_min = INF
    if not foot_offsets.has(cur_anim):
        calib_t += delta
        if calib_t >= FOOT_CALIB_START:
            # Altura de los pies sin contar la corrección que ya tiene aplicada el modelo.
            var raw: float = _lowest_foot_y() - (visual.position.y - base_vis_y)
            calib_min = minf(calib_min, raw)
        if calib_t >= FOOT_CALIB_END and calib_min != INF:
            var first: bool = foot_offsets.is_empty()
            foot_offsets[cur_anim] = calib_min
            if first:
                visual.position.y = base_vis_y - calib_min + FOOT_EXTRA_LIFT
        return
    var target: float = base_vis_y - float(foot_offsets[cur_anim]) + FOOT_EXTRA_LIFT
    visual.position.y = lerpf(visual.position.y, target, clampf(10.0 * delta, 0.0, 1.0))


func _find_skeleton(model: Node) -> Skeleton3D:
    var sks := model.find_children("*", "Skeleton3D", true, false)
    if sks.size() > 0:
        return sks[0]
    return null


# Las animaciones vienen de otros FBX de Mixamo (mismo esqueleto). Reapunta cada pista de hueso
# al Skeleton3D real del modelo de Lucía, por si la jerarquía de nodos no coincide exactamente.
func _retarget_tracks(a: Animation) -> void:
    if skeleton == null or anim == null:
        return
    var root: Node = anim.get_node_or_null(anim.root_node)
    if root == null:
        return
    var sk_path: String = str(root.get_path_to(skeleton))
    for t in a.get_track_count():
        var p: NodePath = a.track_get_path(t)
        if p.get_subname_count() == 0:
            continue
        var bone := String(p.get_concatenated_subnames())
        if skeleton.find_bone(bone) < 0:
            # Intenta con el nombre alterno de Mixamo ("mixamorig:X" <-> "mixamorig_X").
            var alt := bone.replace(":", "_") if bone.contains(":") else bone.replace("_", ":")
            if skeleton.find_bone(alt) >= 0:
                bone = alt
            else:
                continue
        a.track_set_path(t, NodePath(sk_path + ":" + bone))


func _fit_height(model: Node3D) -> void:
    var inv: Transform3D = visual.global_transform.affine_inverse()
    var mn := Vector3(INF, INF, INF)
    var mx := Vector3(-INF, -INF, -INF)
    var sk := _find_skeleton(model)
    if sk != null and sk.get_bone_count() > 0:
        # En mallas con esqueleto, get_aabb() va en las unidades originales del FBX (cm) mientras
        # que lo que se dibuja ya está en metros; los huesos sí reflejan el tamaño real visible.
        var tfs: Transform3D = inv * sk.global_transform
        for b in sk.get_bone_count():
            var c: Vector3 = tfs * sk.get_bone_global_rest(b).origin
            mn = mn.min(c)
            mx = mx.max(c)
        mx.y += (mx.y - mn.y) * 0.04  # margen para el pelo/cabeza por encima del último hueso
    else:
        for n in model.find_children("*", "MeshInstance3D", true, false):
            var mi: MeshInstance3D = n
            if mi.mesh == null:
                continue
            var bb: AABB = mi.get_aabb()
            var tf: Transform3D = inv * mi.global_transform
            for i in 8:
                var c2: Vector3 = tf * bb.get_endpoint(i)
                mn = mn.min(c2)
                mx = mx.max(c2)
    var h: float = mx.y - mn.y
    if h < 0.001 or is_inf(h):
        return
    print("Lucía: altura original ", h, " -> escala ", TARGET_HEIGHT / h)
    var s: float = TARGET_HEIGHT / h
    visual.scale = Vector3(s, s, s)
    visual.position.y = -mn.y * s


func _get_animation(path: String) -> Animation:
    if not ResourceLoader.exists(path):
        return null
    var res = load(path)
    var found: Animation = null
    if res is AnimationLibrary:
        for n in res.get_animation_list():
            if n != &"RESET" and found == null:
                found = res.get_animation(n).duplicate()
    elif res is PackedScene:
        var inst: Node = res.instantiate()
        var aps := inst.find_children("*", "AnimationPlayer", true, false)
        if aps.size() > 0:
            for n in aps[0].get_animation_list():
                if n != &"RESET" and found == null:
                    found = aps[0].get_animation(n).duplicate()
        inst.free()
    return found


func _strip_root_motion(a: Animation) -> void:
    for t in a.get_track_count():
        if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
            var p := str(a.track_get_path(t)).to_lower()
            if p.ends_with("hips"):
                var n := a.track_get_key_count(t)
                if n == 0:
                    continue
                var first: Vector3 = a.track_get_key_value(t, 0)
                for k in n:
                    var v: Vector3 = a.track_get_key_value(t, k)
                    a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


func _resolve_anim_path(names: Array) -> String:
    for n in names:
        var path: String = LUCIA_DIR + str(n)
        if ResourceLoader.exists(path):
            return path
    return ""


func _load_animations() -> void:
    var lib := AnimationLibrary.new()
    for key in ANIM_FILES.keys():
        var path := _resolve_anim_path(ANIM_FILES[key])
        if path == "":
            push_warning("Lucía: no encuentro el FBX de la animación '" + key + "' en " + LUCIA_DIR + " (busqué: " + ", ".join(ANIM_FILES[key]) + ")")
            continue
        var a := _get_animation(path)
        if a == null:
            push_warning("Lucía: el archivo " + path + " no contiene una animación válida")
            continue
        a.loop_mode = Animation.LOOP_NONE if ONE_SHOT_ANIMS.has(key) else Animation.LOOP_LINEAR
        _retarget_tracks(a)
        _strip_root_motion(a)
        lib.add_animation(key, a)
    anim.add_animation_library("game", lib)
    _play("idle")


func _play(anim_name: String, spd: float = 1.0, force: bool = false) -> void:
    if anim == null or not anim.has_animation("game/" + anim_name):
        return
    if force or cur_anim != anim_name:
        cur_anim = anim_name
        anim.play("game/" + anim_name, 0.2)
    anim.speed_scale = spd


func _equip_visual() -> void:
    if weapon_node != null:
        weapon_node.queue_free()
        weapon_node = null
    weapon_name = Game.weapon
    var w: Dictionary = Data.weapons()[weapon_name]
    weapon_node = Assets.model(w["model"])
    weapon_node.visible = false
    add_child(weapon_node)


# ------------------------------------------------------------ Bucle principal

func _physics_process(delta: float) -> void:
    if invuln > 0.0:
        invuln -= delta
    if fire_t > 0.0:
        fire_t -= delta
    if block_t > 0.0:
        block_t -= delta
    if ammo_show > 0.0:
        ammo_show -= delta
    if flash_t > 0.0:
        flash_t -= delta
        if flash_t <= 0.0:
            muzzle.light_energy = 0.0
    if weapon_name != Game.weapon:
        _equip_visual()
    if dead or locked or quick_turning:
        velocity = Vector3.ZERO
        if not dead and not quick_turning:
            _play("idle")
        _set_prompt("")
        return

    if Input.is_action_just_pressed("flashlight"):
        flashlight.visible = not flashlight.visible
    for i in [1, 2, 3]:
        if Input.is_action_just_pressed("weapon_%d" % i):
            _switch_weapon(i)

    aiming = Input.is_action_pressed("aim") and not reloading and block_t <= 0.0
    var fwd: float = Input.get_axis("move_back", "move_forward")
    var turn: float = Input.get_axis("turn_right", "turn_left")
    var running: bool = Input.is_action_pressed("run")
    var spd: float = 0.0

    if bool(Game.settings["tank"]):
        if running and Input.is_action_just_pressed("move_back") and not aiming and bool(Game.settings["quick_turn"]):
            _quick_turn()
            return
        rotation.y += turn * TURN_SPEED * delta
        if aiming or reloading:
            if bool(Game.settings["auto_aim"]):
                _auto_aim(delta)
            velocity = Vector3.ZERO
        else:
            if fwd > 0.1:
                spd = RUN_SPEED if running else WALK_SPEED
            elif fwd < -0.1:
                spd = -BACK_SPEED
            velocity = -transform.basis.z * spd
    else:
        var strafe: float = Input.get_axis("turn_left", "turn_right")
        var dir := Vector3(strafe, 0, -fwd)
        if aiming or reloading:
            rotation.y += -strafe * TURN_SPEED * delta
            if bool(Game.settings["auto_aim"]):
                _auto_aim(delta)
            velocity = Vector3.ZERO
        elif dir.length() > 0.1 and world.camera != null:
            var cb: Basis = world.camera.global_transform.basis
            var f3: Vector3 = -cb.z
            f3.y = 0.0
            f3 = f3.normalized()
            var r3: Vector3 = cb.x
            r3.y = 0.0
            r3 = r3.normalized()
            var mv: Vector3 = (f3 * -dir.z + r3 * dir.x).normalized()
            rotation.y = lerp_angle(rotation.y, atan2(-mv.x, -mv.z), clampf(12.0 * delta, 0.0, 1.0))
            spd = RUN_SPEED if running else WALK_SPEED
            velocity = mv * spd
        else:
            velocity = Vector3.ZERO
    move_and_slide()
    position.y = 0.0

    var moving: bool = velocity.length() > 0.2
    if moving:
        step_t -= delta
        if step_t <= 0.0:
            step_t = 0.32 if running else 0.55
            Game.sfx("step", -14.0, randf_range(0.9, 1.1))
        var hurt: bool = Game.hp < Game.max_hp * LOW_HP_RATIO and anim != null and anim.has_animation("game/hurt")
        if hurt and spd > 0.0:
            _play("hurt", clampf(spd / WALK_SPEED, 0.6, 1.6))
        elif running and spd > 0.0:
            _play("run", 1.0)
        elif spd < 0.0 and anim != null and anim.has_animation("game/back"):
            _play("back", clampf(absf(spd) / BACK_SPEED, 0.5, 1.3))
        else:
            _play("walk", clampf(absf(spd) / WALK_SPEED, 0.5, 1.3))
    else:
        _play("aim" if ((aiming or reloading) and anim != null and anim.has_animation("game/aim")) else "idle")

    _update_weapon()

    if aiming and Input.is_action_pressed("fire"):
        _try_fire()
    elif not aiming and Input.is_action_just_pressed("fire") and Game.weapon == "cuchillo":
        _try_fire()
    if Input.is_action_just_pressed("reload"):
        _reload()
    _scan_interactables()
    if Input.is_action_just_pressed("interact") and block_t <= 0.0 and not aiming:
        var best = _best_interactable()
        if best != null:
            best.interact(self)


func _switch_weapon(i: int) -> void:
    var names := ["pistola", "escopeta", "cuchillo"]
    var wn: String = names[i - 1]
    if Game.owned_weapons.has(wn) and Game.weapon != wn and not reloading:
        Game.weapon = wn
        Game.sfx("click")
        Game.msg("Equipada: " + str(Data.weapons()[wn]["name"]))
        Game.inventory_changed.emit()


func _quick_turn() -> void:
    quick_turning = true
    var tw := create_tween()
    tw.tween_property(self, "rotation:y", rotation.y + PI, 0.28)
    tw.tween_callback(func(): quick_turning = false)


func _auto_aim(delta: float) -> void:
    var best = null
    var best_d: float = 14.0
    var fwd3: Vector3 = -global_transform.basis.z
    for e in get_tree().get_nodes_in_group("enemies"):
        if not e.is_targetable():
            continue
        var d: Vector3 = e.global_position - global_position
        d.y = 0.0
        var dist: float = d.length()
        if dist < best_d and dist > 0.1 and fwd3.dot(d / dist) > 0.7:
            best_d = dist
            best = e
    if best != null:
        var dd: Vector3 = best.global_position - global_position
        rotation.y = lerp_angle(rotation.y, atan2(-dd.x, -dd.z), clampf(5.0 * delta, 0.0, 1.0))


func _update_weapon() -> void:
    if weapon_node == null:
        return
    var w: Dictionary = Data.weapons()[Game.weapon]
    var visible_w: bool = aiming or reloading
    if w.get("melee", false):
        visible_w = fire_t > 0.2 or aiming
    weapon_node.visible = visible_w
    if visible_w and hand_bones.is_empty():
        var len_w: float = float(w["len"])
        weapon_node.position = Vector3(0.2, 1.28 * HEIGHT_K, -0.2 - len_w * 0.4)
        muzzle.position = Vector3(0.2, 1.28 * HEIGHT_K, -0.25 - len_w * 0.9)


# ------------------------------------------------------------ Combate

func _try_fire() -> void:
    if fire_t > 0.0 or reloading:
        return
    var w: Dictionary = Data.weapons()[Game.weapon]
    if w.get("melee", false):
        _melee(w)
        return
    var mag: int = int(Game.mags.get(Game.weapon, 0))
    if mag <= 0:
        Game.sfx("click")
        fire_t = 0.35
        ammo_show = 2.5
        _reload()
        return
    Game.mags[Game.weapon] = mag - 1
    fire_t = float(w["cooldown"])
    ammo_show = 2.5
    Game.sfx(str(w["sfx"]), -2.0)
    muzzle.light_energy = 3.5
    flash_t = 0.06
    var origin: Vector3 = global_position + Vector3(0, 1.25 * HEIGHT_K, 0)
    var base_dir: Vector3 = -global_transform.basis.z
    var right: Vector3 = global_transform.basis.x
    var space := get_world_3d().direct_space_state
    for i in int(w["pellets"]):
        var dir: Vector3 = base_dir
        var sp: float = float(w["spread"])
        if sp > 0.0:
            dir = dir.rotated(Vector3.UP, randf_range(-sp, sp)).rotated(right, randf_range(-sp * 0.4, sp * 0.4))
        var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * float(w["range"]), 1 | 4)
        q.exclude = [get_rid()]
        var res: Dictionary = space.intersect_ray(q)
        if res.is_empty():
            continue
        var col = res["collider"]
        if col != null and col.has_method("take_hit"):
            col.take_hit(float(w["dmg"]), dir, self)
        else:
            world.spark(res["position"], Color(0.8, 0.7, 0.4))


func _melee(w: Dictionary) -> void:
    fire_t = float(w["cooldown"])
    Game.sfx("knife", -2.0)
    var fwd3: Vector3 = -global_transform.basis.z
    var hit := false
    for e in get_tree().get_nodes_in_group("enemies"):
        if not e.is_targetable():
            continue
        var d: Vector3 = e.global_position - global_position
        d.y = 0.0
        if d.length() < float(w["range"]) and fwd3.dot(d.normalized()) > 0.4:
            e.take_hit(float(w["dmg"]), fwd3, self)
            hit = true
    if hit:
        Game.knife_dur -= 1
        if Game.knife_dur <= 0:
            Game.owned_weapons.erase("cuchillo")
            Game.weapon = "pistola"
            Game.msg("El cuchillo se ha roto.")


func _reload() -> void:
    var w: Dictionary = Data.weapons()[Game.weapon]
    if w.get("melee", false) or reloading:
        return
    var mag: int = int(Game.mags.get(Game.weapon, 0))
    var reserve: int = Game.count_item(str(w["ammo"]))
    if mag >= int(w["mag"]) or reserve <= 0:
        if reserve <= 0 and mag <= 0:
            Game.msg("Sin munición.")
        return
    reloading = true
    ammo_show = 3.0
    Game.sfx("reload")
    await get_tree().create_timer(float(w["reload"])).timeout
    if dead:
        return
    var take: int = mini(int(w["mag"]) - mag, Game.count_item(str(w["ammo"])))
    Game.remove_item(str(w["ammo"]), take)
    Game.mags[Game.weapon] = mag + take
    reloading = false


func take_damage(amount: float, cause: String) -> void:
    if dead or invuln > 0.0:
        return
    invuln = 0.9
    Game.hp -= amount
    Game.sfx("hit_player")
    Game.damaged.emit()
    if Game.hp <= 0.0:
        Game.hp = 0.0
        _die(cause)


func _die(cause: String) -> void:
    dead = true
    aiming = false
    if weapon_node != null:
        weapon_node.visible = false
    var wait: float = 1.6
    if anim != null and anim.has_animation("game/dying"):
        _play("dying", 1.0, true)
        wait = clampf(anim.get_animation("game/dying").length, 1.6, 3.5) + 0.5
    else:
        var tw := create_tween()
        tw.tween_property(visual, "rotation:x", -PI * 0.5, 0.8)
    await get_tree().create_timer(wait).timeout
    died.emit(cause)


# ------------------------------------------------------------ Interacción

func _set_prompt(text: String) -> void:
    if text != prompt:
        prompt = text
        prompt_changed.emit(text)


func _best_interactable():
    var best = null
    var best_d: float = 1e9
    for n in get_tree().get_nodes_in_group("interactable"):
        if n.has_method("can_interact") and n.can_interact(self):
            var d: float = Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()
            if d < best_d:
                best_d = d
                best = n
    return best


func _scan_interactables() -> void:
    if aiming or block_t > 0.0:
        _set_prompt("")
        return
    var best = _best_interactable()
    if best == null:
        _set_prompt("")
    else:
        _set_prompt(best.get_prompt())
