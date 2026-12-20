extends CharacterBody3D
# Enemigo base. Cada uno repite una rutina de su vida pasada (Olvidado) o emboscada desde el techo (Susurrante).

const Assets = preload("res://scripts/assets.gd")

# ------------------------------------------------------------------------------------------------
# OLVIDADOS ANIMADOS (Mixamo). Si los FBX existen en res://assets/characters/olvidado/ se usan;
# si no, el enemigo funciona como antes con el modelo .glb estático.
# ------------------------------------------------------------------------------------------------
const OLV_DIR := "res://assets/characters/olvidado/"
# nombre del modelo en data.gd  ->  carpetas donde puede estar (se usa la primera que exista)
# Las animaciones se buscan en la MISMA carpeta que el modelo.
const MODEL_DIRS := {
	"olvidado": [OLV_DIR],
	"olvidado_2": [OLV_DIR],
	"enfermera": [   # Susurrante (cuelga del techo)
		"res://assets/characters/enfermera infectada/",
		"res://assets/characters/enfermera_infectada/",
		"res://assets/characters/enfermera/",
	],
	"celador_base": [   # El Celador
		"res://assets/characters/celador/",
		"res://assets/characters/el celador/",
		"res://assets/characters/el_celador/",
	],
}
# nombre del modelo en data.gd  ->  archivo FBX con malla + esqueleto
const MODEL_NAMES := {
	"olvidado": ["olvidado.fbx"],
	"olvidado_2": ["olvidado_2.fbx"],
	"enfermera": ["enfermera.fbx"],
	"celador_base": ["el_celador_base.fbx", "el celador base.fbx", "celador_base.fbx", "celador.fbx"],
}
# nombre interno de la animación -> posibles nombres de archivo (acepta guion bajo o espacios)
const ANIM_NAMES := {
	"idle": ["zombie_idle.fbx", "zombie idle.fbx"],
	"walk": ["zombie_walk.fbx", "zombie walk.fbx"],
	"run": ["zombie_run.fbx", "zombie run.fbx"],
	"attack": ["zombie_attack.fbx", "zombie attack.fbx"],
	"bite": ["zombie_biting.fbx", "zombie biting.fbx"],
	"bite2": ["zombie_biting_2.fbx", "zombie_biting__2_.fbx", "zombie biting 2.fbx", "zombie biting (2).fbx", "zombie biting2.fbx"],
	"scream": ["zombie_scream.fbx", "zombie scream.fbx"],
	"death": ["zombie_death.fbx", "zombie death.fbx"],
	"dying": ["zombie_dying.fbx", "zombie dying.fbx"],
}
# Animaciones del Celador (en la carpeta de su modelo). "idle" es opcional: si no está, usa la de los Olvidados.
const ANIM_NAMES_CELADOR := {
	"idle": ["Idle.fbx", "idle.fbx", "zombie_idle.fbx", "zombie idle.fbx"],
	"walk": ["Walking.fbx", "walking.fbx"],
	"turn": ["Walking_Turn_180.fbx", "Walking Turn 180.fbx", "walking_turn_180.fbx"],
	"punch": ["Zombie_Punching.fbx", "Zombie Punching.fbx", "zombie_punching.fbx"],
	"kick": ["Zombie_Kicking.fbx", "Zombie Kicking.fbx", "zombie_kicking.fbx"],
	"death": ["Falling_Back_Death.fbx", "Falling Back Death.fbx", "falling_back_death.fbx"],
	"standup": ["Zombie_Stand_Up.fbx", "Zombie Stand Up.fbx", "zombie_stand_up.fbx"],
}
const CELADOR_SIZE_K := 1.1         # el Celador ya era alto (2.15 m): crece menos que los demás
const CULL_DISTANCE := 18.0         # más lejos que esto (m) del jugador no se dibuja ni se anima
const LOOP_ANIMS := ["idle", "walk", "run"]
const ATTACK_ANIMS := ["attack", "bite", "bite2"]   # se elige una al azar en cada ataque
const DEATH_ANIMS := ["death", "dying"]             # se elige una al azar al morir

const ENEMY_FACING_FLIP := true     # pon false si el olvidado camina de espaldas
const ENEMY_SIZE_K := 1.25          # multiplica la altura de data.gd (Lucía mide 2.2 m, así que ellos también crecen)
const SCREAM_ON_SIGHT := true       # grita la primera vez que ve a Lucía
const SCREAM_MAX := 1.8             # segundos máximos que dura el grito antes de perseguir
const ATTACK_ANIM_SPEED := 1.2      # velocidad de la animación de ataque
const ATTACK_HIT_FRAC := 0.5        # en qué punto de la animación (0-1) se aplica el daño
const WALK_REF_SPEED := 1.0         # velocidad (m/s) a la que la animación de caminar se ve natural
const RUN_THRESHOLD := 2.2          # si speed >= esto, al perseguir usa la animación de correr

const FOOT_SOLE_OFFSET := 0.07
const FOOT_EXTRA_LIFT := 0.0        # ajuste fino de pies al suelo, en metros (positivo = sube)
const FOOT_CALIB_START := 0.25
const FOOT_CALIB_END := 1.1

var world: Node3D
var id: String = ""
var kind: String = "olvidado"
var model_key: String = "olvidado"
var hp: float = 5.0
var max_hp: float = 5.0
var speed: float = 0.95
var turn_speed: float = 3.0
var dmg: float = 18.0
var height: float = 1.7
var sight: float = 6.5
var attack_range: float = 1.35
var attack_cd: float = 1.7
var windup: float = 0.55
var home_room: String = ""
var routine: Array = []
var routine_i: int = 0
var state: String = "idle"
var st: float = 0.0
var cooldown: float = 0.0
var visual: Node3D
var holder: Node3D
var shape: CollisionShape3D
var mats: Array = []
var hit_flash: float = 0.0
var phase: float = 0.0
var moan_t: float = 5.0
var ceiling: bool = false
var ceiling_h: float = 3.0
var alive: bool = true
var wait_t: float = 0.0
var lunge: float = 0.0
var moving: bool = false

# --- estado de animación esquelética ---
var use_anim: bool = false
var culled: bool = false
var cull_t: float = 0.0
var model_path: String = ""
var anim_names: Dictionary = ANIM_NAMES
var attack_anims: Array = ATTACK_ANIMS
var death_anims: Array = DEATH_ANIMS
var walk_ref: float = WALK_REF_SPEED
var turn_len: float = 1.0
var anim_dir: String = OLV_DIR
var run_threshold: float = RUN_THRESHOLD
var body: Node3D                     # nodo que escala/gira/apoya el modelo FBX
var anim: AnimationPlayer
var skeleton: Skeleton3D
var cur_anim: String = ""
var cur_speed: float = 0.0
var screamed: bool = false
var attack_len: float = 1.0
var hit_done: bool = false
var foot_bones: PackedInt32Array = PackedInt32Array()
var foot_extra: float = 0.0
var base_y: float = 0.0
var foot_offsets: Dictionary = {}
var calib_anim: String = ""
var calib_t: float = 0.0
var calib_min: float = INF
static var _anim_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}   # PackedScene de cada modelo FBX (para no releer 25 MB al volver a una sala)


func setup(def: Dictionary, w: Node3D) -> void:
	world = w
	id = def["id"]
	kind = def.get("kind", "olvidado")
	hp = float(def.get("hp", 5.0))
	max_hp = hp
	speed = float(def.get("speed", 0.95))
	dmg = float(def.get("dmg", 18.0))
	height = float(def.get("height", 1.7))
	sight = float(def.get("sight", 6.5))
	attack_range = float(def.get("attack_range", 1.35))
	home_room = def.get("room", "")
	routine = def.get("routine", [])
	ceiling = def.get("ceiling", false)
	phase = randf() * 6.0
	moan_t = randf_range(3.0, 8.0)
	var model_name: String = def.get("model", "olvidado")
	model_key = model_name
	process_mode = Node.PROCESS_MODE_PAUSABLE   # el mundo cuelga de un nodo ALWAYS; sin esto atacan en pausa
	model_path = _find_model_path(model_name)
	use_anim = model_path != ""
	if use_anim:
		height *= CELADOR_SIZE_K if kind == "celador" else ENEMY_SIZE_K
		anim_dir = model_path.get_base_dir() + "/"
		if kind == "celador":
			anim_names = ANIM_NAMES_CELADOR
			attack_anims = ["punch", "kick"]
			death_anims = ["death"]
			walk_ref = 1.4
		if kind == "susurrante":
			run_threshold = 1.6   # su speed (1.9) es menor que la de un Olvidado "rápido": corre en vez de caminar
	position = def["pos"]
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_to_group("enemies")
	shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = height
	shape.shape = cap
	shape.position = Vector3(0, height * 0.5, 0)
	add_child(shape)
	holder = Node3D.new()
	add_child(holder)
	if use_anim:
		visual = Node3D.new()
		holder.add_child(visual)
	else:
		visual = Assets.model(model_name)
		holder.add_child(visual)
		_collect_mats()
	if ceiling:
		state = "ceiling"
		ceiling_h = float(def.get("ceiling_h", 3.0))
		holder.rotation.z = PI
		holder.position.y = ceiling_h - 0.03
		shape.disabled = true
	elif routine.size() > 1:
		state = "idle"


static func _find_model_path(model_name: String) -> String:
	if not MODEL_DIRS.has(model_name):
		return ""
	for d in MODEL_DIRS[model_name]:
		for n in MODEL_NAMES[model_name]:
			var path: String = str(d) + str(n)
			if ResourceLoader.exists(path):
				return path
	push_warning("Enemigo '" + model_name + "': no encuentro " + ", ".join(MODEL_NAMES[model_name]) + " en " + ", ".join(MODEL_DIRS[model_name]) + " (uso el modelo estático)")
	return ""


## Archivos FBX que necesita un enemigo (modelo + animaciones), para pedirlos a ResourceLoader en segundo plano.
static func prefetch_paths(def: Dictionary) -> Array:
	var out: Array = []
	var model_name: String = str(def.get("model", "olvidado"))
	var mp: String = _find_model_path(model_name)
	if mp == "":
		return out
	out.append(mp)
	var names: Dictionary = ANIM_NAMES_CELADOR if str(def.get("kind", "")) == "celador" else ANIM_NAMES
	var dir: String = mp.get_base_dir() + "/"
	for key in names.keys():
		var ap: String = _resolve_anim_path(names[key], dir)
		if ap == "" and key == "idle":
			ap = _resolve_anim_path(names[key], OLV_DIR)
		if ap != "" and not out.has(ap):
			out.append(ap)
	return out


func _ready() -> void:
	if use_anim:
		_build_fbx_visual()


# ------------------------------------------------------------ Modelo y animaciones (FBX Mixamo)

func _build_fbx_visual() -> void:
	var packed = _scene_cache.get(model_path)
	if packed == null:
		packed = load(model_path)
		if packed != null:
			_scene_cache[model_path] = packed
	if packed == null:
		# Si el FBX no carga, vuelve al modelo estático de siempre.
		use_anim = false
		visual.add_child(Assets.model(model_key))
		_collect_mats()
		return
	var model: Node3D = packed.instantiate()
	body = Node3D.new()
	visual.add_child(body)
	body.add_child(model)
	Assets.style(model)
	if ENEMY_FACING_FLIP:
		body.rotation.y = PI
	_fit_height(model)
	base_y = body.position.y
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		anim = aps[0]
	else:
		anim = AnimationPlayer.new()
		anim.name = "OlvidadoAnim"
		model.add_child(anim)
		anim.root_node = NodePath("..")
	skeleton = _find_skeleton(model)
	_find_foot_bones()
	_load_animations()
	_collect_mats()


func _find_skeleton(model: Node) -> Skeleton3D:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		return sks[0]
	return null


# Escala el modelo para que mida `height` y lo apoya sobre y = 0 (usa los huesos, no el AABB en cm).
func _fit_height(model: Node3D) -> void:
	var inv: Transform3D = body.global_transform.affine_inverse()
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	var sk := _find_skeleton(model)
	if sk != null and sk.get_bone_count() > 0:
		var tfs: Transform3D = inv * sk.global_transform
		for b in sk.get_bone_count():
			var c: Vector3 = tfs * sk.get_bone_global_rest(b).origin
			mn = mn.min(c)
			mx = mx.max(c)
		mx.y += (mx.y - mn.y) * 0.04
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
	var s: float = height / h
	body.scale = Vector3(s, s, s)
	body.position.y = -mn.y * s


func _get_animation(path: String) -> Animation:
	if _anim_cache.has(path):
		var cached = _anim_cache[path]
		return cached.duplicate() if cached != null else null
	var found: Animation = null
	if ResourceLoader.exists(path):
		var res = load(path)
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
	_anim_cache[path] = found
	return found.duplicate() if found != null else null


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
			var alt := bone.replace(":", "_") if bone.contains(":") else bone.replace("_", ":")
			if skeleton.find_bone(alt) >= 0:
				bone = alt
			else:
				continue
		a.track_set_path(t, NodePath(sk_path + ":" + bone))


# Quita el desplazamiento horizontal de la cadera (lo mueve el código), conserva la altura.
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


# Busca el FBX de una animación en la carpeta del modelo. Acepta el nombre exacto o el mismo nombre
# con un código al final que añaden algunas descargas (zombie_idle_04ad09.fbx).
static func _resolve_anim_path(names: Array, dir: String) -> String:
	for n in names:
		var path: String = dir + str(n)
		if ResourceLoader.exists(path):
			return path
	var files: Dictionary = {}   # nombre normalizado -> nombre real
	for f in DirAccess.get_files_at(dir):
		var real: String = f.trim_suffix(".import").trim_suffix(".remap")
		if real.to_lower().ends_with(".fbx"):
			files[real.to_lower().replace(" ", "_")] = real
	for n in names:
		var base: String = str(n).to_lower().replace(" ", "_").trim_suffix(".fbx")
		if files.has(base + ".fbx"):
			return dir + String(files[base + ".fbx"])
		for key in files.keys():
			var k: String = key
			if k.begins_with(base + "_") and k.ends_with(".fbx"):
				var rest: String = k.trim_prefix(base + "_").trim_suffix(".fbx")
				if rest.length() >= 4 and rest.length() <= 8 and rest.is_valid_hex_number():
					return dir + String(files[key])
	return ""


func _load_animations() -> void:
	var lib := AnimationLibrary.new()
	for key in anim_names.keys():
		var path := _resolve_anim_path(anim_names[key], anim_dir)
		if path == "" and key == "idle":
			path = _resolve_anim_path(anim_names[key], OLV_DIR)   # respaldo: idle de los Olvidados
		if path == "":
			if key != "bite2":
				push_warning("Enemigo: no encuentro el FBX de la animación '" + key + "' en " + anim_dir + " (busqué: " + ", ".join(anim_names[key]) + ")")
			continue
		var a := _get_animation(path)
		if a == null:
			push_warning("Enemigo: el archivo " + path + " no contiene una animación válida")
			continue
		a.loop_mode = Animation.LOOP_LINEAR if LOOP_ANIMS.has(key) else Animation.LOOP_NONE
		_retarget_tracks(a)
		_strip_root_motion(a)
		lib.add_animation(key, a)
	anim.add_animation_library("game", lib)
	_play("idle", 1.0, true)
	# Desfasa para que varios olvidados no se muevan al unísono.
	if anim.is_playing() and anim.current_animation_length > 0.0:
		anim.seek(randf() * anim.current_animation_length, true)


func _has_anim(n: String) -> bool:
	return anim != null and anim.has_animation("game/" + n)


func _anim_length(n: String) -> float:
	if not _has_anim(n):
		return 0.0
	return anim.get_animation("game/" + n).length


func _play(n: String, spd: float = 1.0, force: bool = false) -> void:
	if anim == null or not _has_anim(n):
		return
	if force or cur_anim != n:
		cur_anim = n
		anim.play("game/" + n, 0.2)
	anim.speed_scale = spd


# Huesos que tocan el suelo: dedos (Toe_End / ToeBase) o, si no hay, los pies.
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


func _lowest_foot_y() -> float:
	var inv: Transform3D = holder.global_transform.affine_inverse()
	var low: float = INF
	for b in foot_bones:
		var p: Vector3 = inv * (skeleton.global_transform * skeleton.get_bone_global_pose(b).origin)
		low = minf(low, p.y)
	return low - foot_extra


# Mantiene las suelas exactamente sobre el piso en idle / caminar / correr.
# Un enemigo lejano no se ve desde ninguna cámara: se oculta y se detiene su animación (la IA sigue funcionando).
func _update_culling() -> void:
	if world == null or world.player == null or visual == null:
		return
	var far: bool = global_position.distance_to(world.player.global_position) > CULL_DISTANCE
	if far == culled:
		return
	culled = far
	visual.visible = not far
	if anim != null:
		anim.active = not far


func _process(delta: float) -> void:
	cull_t -= delta
	if cull_t <= 0.0:
		cull_t = 0.4
		_update_culling()
	if culled:
		return
	if not use_anim or not alive or body == null or skeleton == null or foot_bones.is_empty() or cur_anim == "":
		return
	if LOOP_ANIMS.has(cur_anim):
		if cur_anim != calib_anim:
			calib_anim = cur_anim
			calib_t = 0.0
			calib_min = INF
		if not foot_offsets.has(cur_anim):
			calib_t += delta
			if calib_t >= FOOT_CALIB_START:
				var raw: float = _lowest_foot_y() - (body.position.y - base_y)
				calib_min = minf(calib_min, raw)
			if calib_t >= FOOT_CALIB_END and calib_min != INF:
				var first: bool = foot_offsets.is_empty()
				foot_offsets[cur_anim] = calib_min
				if first:
					body.position.y = base_y - calib_min + FOOT_EXTRA_LIFT
	var key: String = cur_anim
	if not foot_offsets.has(key):
		key = "idle" if foot_offsets.has("idle") else "walk"
	if not foot_offsets.has(key):
		return
	var target: float = base_y - float(foot_offsets[key]) + FOOT_EXTRA_LIFT
	body.position.y = lerpf(body.position.y, target, clampf(10.0 * delta, 0.0, 1.0))


func _collect_mats() -> void:
	for n in visual.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m is BaseMaterial3D:
				mats.append(m)


func _set_flash(on: bool) -> void:
	for m in mats:
		m.emission_enabled = on
		if on:
			m.emission = Color(0.9, 0.1, 0.1)
			m.emission_energy_multiplier = 1.6


func is_targetable() -> bool:
	return alive and state != "down" and state != "ceiling" and state != "dropping"


func _same_room_as_player() -> bool:
	var p = world.player
	return world.room_of(global_position) == world.room_of(p.global_position)


func _sees_player() -> bool:
	var p = world.player
	if p.dead:
		return false
	if not _same_room_as_player():
		return false
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	return d.length() < sight


func _physics_process(delta: float) -> void:
	if not alive:
		return
	cooldown -= delta
	moan_t -= delta
	if hit_flash > 0.0:
		hit_flash -= delta
		if hit_flash <= 0.0:
			_set_flash(false)
	moving = false
	match state:
		"ceiling": _st_ceiling(delta)
		"idle": _st_idle(delta)
		"chase": _st_chase(delta)
		"attack": _st_attack(delta)
		"scream": _st_scream(delta)
		"turn": _st_turn(delta)
		"stagger": _st_stagger(delta)
		"down": _st_down(delta)
	_animate(delta)


func _move_toward(target: Vector3, spd: float, delta: float) -> void:
	var d: Vector3 = target - global_position
	d.y = 0.0
	var dist := d.length()
	if dist > 0.05:
		var dir := d / dist
		var want := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, want, clampf(turn_speed * delta, 0.0, 1.0))
		velocity = -transform.basis.z * spd
		moving = true
		cur_speed = spd
	else:
		velocity = Vector3.ZERO
	move_and_slide()


func _st_ceiling(delta: float) -> void:
	if moan_t <= 0.0:
		moan_t = randf_range(4.0, 7.0)
		Game.sfx3d("whisper", world, global_position + Vector3(0, 2.6, 0), -3.0, randf_range(0.9, 1.1))
	var p = world.player
	if p.dead:
		return
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if d.length() < sight:
		_drop()


func _drop() -> void:
	state = "dropping"
	Game.sfx3d("moan", world, global_position + Vector3(0, 2, 0), 0.0, 1.5)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "rotation:z", 0.0, 0.3)
	tw.tween_property(holder, "position:y", 0.0, 0.3)
	tw.chain().tween_callback(_landed)


func _landed() -> void:
	if not alive:
		return
	shape.set_deferred("disabled", false)
	state = "chase"
	var p = world.player
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if d.length() < 1.6 and not p.dead:
		p.take_damage(dmg, kind)


func _st_idle(delta: float) -> void:
	if _sees_player():
		if use_anim and SCREAM_ON_SIGHT and not screamed and _has_anim("scream"):
			screamed = true
			state = "scream"
			st = 0.0
			velocity = Vector3.ZERO
			_play("scream", 1.0, true)
			Game.sfx3d("moan", world, global_position + Vector3(0, 1.5, 0), 0.0, randf_range(0.7, 0.85))
			return
		state = "chase"
		Game.sfx3d("moan", world, global_position + Vector3(0, 1.5, 0), -2.0, randf_range(0.85, 1.1))
		return
	if moan_t <= 0.0:
		moan_t = randf_range(6.0, 12.0)
		Game.sfx3d("moan", world, global_position + Vector3(0, 1.5, 0), -8.0, randf_range(0.8, 1.0))
	if routine.size() > 1:
		if wait_t > 0.0:
			wait_t -= delta
			return
		var tgt: Vector3 = routine[routine_i]
		var flat := Vector3(tgt.x, 0, tgt.z)
		if global_position.distance_to(flat) < 0.4:
			routine_i = (routine_i + 1) % routine.size()
			wait_t = randf_range(1.0, 3.0)
		else:
			_move_toward(flat, speed * 0.5, delta)


func _st_chase(delta: float) -> void:
	var p = world.player
	if p.dead or not _same_room_as_player():
		state = "idle"
		return
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if d.length() < attack_range and cooldown <= 0.0:
		state = "attack"
		st = 0.0
		velocity = Vector3.ZERO
		_begin_attack()
		return
	if moan_t <= 0.0:
		moan_t = randf_range(4.0, 8.0)
		Game.sfx3d("moan", world, global_position + Vector3(0, 1.5, 0), -3.0, randf_range(0.85, 1.1))
	if d.length() > attack_range * 0.8:
		_move_toward(p.global_position, speed, delta)


func _begin_attack() -> void:
	hit_done = false
	if not use_anim:
		return
	var opts: Array = []
	for n in attack_anims:
		if _has_anim(n):
			opts.append(n)
	if opts.is_empty():
		attack_len = windup
		return
	var pick: String = opts.pick_random()
	attack_len = _anim_length(pick) / ATTACK_ANIM_SPEED
	_play(pick, ATTACK_ANIM_SPEED, true)


# Giro de 180° caminando (Walking_Turn_180). Devuelve false si no hay animación.
func _begin_turn() -> bool:
	if not use_anim or not _has_anim("turn"):
		return false
	state = "turn"
	st = 0.0
	turn_len = maxf(_anim_length("turn"), 0.3)
	_play("turn", 1.0, true)
	return true


func _st_turn(delta: float) -> void:
	st += delta
	var p = world.player
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if d.length() > 0.1:
		var want: float = atan2(-d.x, -d.z)
		var diff: float = wrapf(want - rotation.y, -PI, PI)
		rotation.y += diff * clampf(delta / maxf(turn_len - st, 0.05), 0.0, 1.0)
	velocity = -transform.basis.z * speed * 0.35
	move_and_slide()
	if st >= turn_len:
		state = "chase"


func _st_scream(delta: float) -> void:
	st += delta
	velocity = Vector3.ZERO
	var p = world.player
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if d.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(4.0 * delta, 0.0, 1.0))
	if st >= minf(_anim_length("scream"), SCREAM_MAX):
		state = "chase"


func _st_attack(delta: float) -> void:
	if use_anim and attack_len > 0.0 and _has_anim(cur_anim):
		_st_attack_anim(delta)
		return
	st += delta
	lunge = clampf(st / windup, 0.0, 1.0)
	var p = world.player
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if st < windup * 0.6 and d.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(6.0 * delta, 0.0, 1.0))
	if st >= windup:
		if d.length() < attack_range + 0.4 and not p.dead:
			p.take_damage(dmg, kind)
		cooldown = attack_cd
		lunge = 0.0
		state = "chase"


func _st_attack_anim(delta: float) -> void:
	st += delta
	var hit_t: float = attack_len * ATTACK_HIT_FRAC
	var p = world.player
	var d: Vector3 = p.global_position - global_position
	d.y = 0.0
	if st < hit_t * 0.8 and d.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(6.0 * delta, 0.0, 1.0))
	if st >= hit_t and not hit_done:
		hit_done = true
		if d.length() < attack_range + 0.4 and not p.dead:
			p.take_damage(dmg, kind)
		cooldown = attack_cd
	if st >= attack_len:
		lunge = 0.0
		state = "chase"


func _st_stagger(delta: float) -> void:
	st += delta
	if st > 0.35:
		state = "chase"


func _st_down(_delta: float) -> void:
	pass


func take_hit(amount: float, _dir: Vector3, _src) -> void:
	if not alive:
		return
	hp -= amount
	hit_flash = 0.09
	_set_flash(true)
	Game.sfx3d("hit_enemy", world, global_position + Vector3(0, 1.2, 0))
	world.spark(global_position + Vector3(0, 1.2, 0), Color(0.5, 0.02, 0.02))
	if hp <= 0.0:
		_die()
	elif state != "down":
		_on_hurt()


func _on_hurt() -> void:
	if state == "attack" or state == "idle" or state == "chase":
		state = "stagger"
		st = 0.0
		lunge = 0.0


func _die() -> void:
	alive = false
	remove_from_group("enemies")
	shape.set_deferred("disabled", true)
	Game.flags["dead:" + id] = true
	Game.stats["kills"] = int(Game.stats["kills"]) + 1
	if use_anim:
		var opts: Array = []
		for n in death_anims:
			if _has_anim(n):
				opts.append(n)
		if not opts.is_empty():
			_play(opts.pick_random(), 1.0, true)
			Game.sfx3d("moan", world, global_position + Vector3(0, 1, 0), -2.0, 0.6)
			return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "rotation:x", PI * 0.5, 0.7)
	tw.tween_property(holder, "position:y", 0.12, 0.7)
	Game.sfx3d("moan", world, global_position + Vector3(0, 1, 0), -2.0, 0.6)


func _animate_skeletal() -> void:
	match state:
		"attack", "scream", "turn", "down":
			return
		"ceiling":
			_play("idle", 0.6)      # colgada del techo, se mueve despacio
		"dropping":
			_play("scream", 1.6)    # se deja caer gritando
		"stagger":
			_play("idle")
		_:
			if moving:
				if state == "chase" and cur_speed >= run_threshold and _has_anim("run"):
					_play("run", clampf(cur_speed / run_threshold, 0.8, 1.4))
				else:
					_play("walk", clampf(cur_speed / walk_ref, 0.5, 1.6))
			elif _has_anim("idle"):
				_play("idle")
			else:
				_play("walk", 0.35)


func _animate(delta: float) -> void:
	if use_anim:
		_animate_skeletal()
		return
	if state == "ceiling" or state == "dropping":
		return
	phase += delta * (5.0 if moving else 1.5)
	visual.rotation.z = sin(phase) * (0.06 if moving else 0.025)
	visual.position.y = absf(sin(phase * 2.0)) * (0.04 if moving else 0.0)
	visual.rotation.x = -lunge * 0.45
